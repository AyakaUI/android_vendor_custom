#!/bin/bash
set -eo pipefail

# ========================================================
# AyakaUI OTA Generator
# ========================================================

# Global Variables
ROM_NAME="AyakaUI"
BUILD_VERSION="17.2"
OTA_REPO_URL="https://github.com/AyakaUI/official_devices.git"
OTA_REPO_BRANCH="seventeen"
OTA_REPO_DIR="$HOME/tmp/ayaka_ota"
JSON_ONLY=false

# --------------------------------------------------------
# Helper Functions & Logging
# --------------------------------------------------------
log_info() {
    echo -e "ℹ️  $1"
}

log_success() {
    echo -e "✅ $1"
}

log_error() {
    echo -e "❌ $1" >&2
}

log_step() {
    echo -e "\n========================================="
    echo -e "$1"
    echo -e "========================================="
}

# --------------------------------------------------------
# Core Operations
# --------------------------------------------------------
setup_environment() {
    ROM_ROOT=$(cd "$(dirname "$0")/../../../../" && pwd)
    cd "$ROM_ROOT"

    if [[ -f .env ]]; then
        set -a
        source .env
        set +a
    fi
}

parse_arguments() {
    local raw_device=""
    
    for arg in "$@"; do
        case "$arg" in
            --json)
                JSON_ONLY=true
                ;;
            *)
                if [[ -z "$raw_device" ]]; then
                    raw_device="$arg"
                fi
                ;;
        esac
    done

    raw_device="${raw_device:-$TARGET_PRODUCT}"
    DEVICE="${raw_device#*_}"

    if [[ -z "$DEVICE" ]]; then
        log_error "Device target is not defined."
        exit 1
    fi
    OUT_DIR="out/target/product/$DEVICE"
}

find_ota_zip() {
    log_info "Searching for OTA zip file in ${OUT_DIR}..."

    # Check for OFFICIAL zip first
    ZIP=$(ls ${OUT_DIR}/${ROM_NAME}*OFFICIAL*.zip 2>/dev/null | sort -r | head -n1 || true)

    # Fallback to any ZIP matching pattern
    if [[ -z "$ZIP" ]]; then
        ZIP=$(ls ${OUT_DIR}/${ROM_NAME}*.zip 2>/dev/null | sort -r | head -n1 || true)
    fi

    if [[ -z "$ZIP" || ! -f "$ZIP" ]]; then
        log_error "OTA zip not found in ${OUT_DIR}"
        exit 1
    fi

    FILENAME=$(basename "$ZIP")
    log_info "Found Build ZIP: ${FILENAME}"

    # Check if UNOFFICIAL build
    if [[ "$FILENAME" == *"UNOFFICIAL"* && "$JSON_ONLY" = false ]]; then
        log_step "Skipping OTA Generation\n\nReason: UNOFFICIAL build detected"
        exit 0
    fi
}

check_credentials() {
    if [[ -z "$GITLAB_TOKEN" || -z "$PROJECTID_GITLAB" ]]; then
        log_error "Missing required GitLab variables (GITLAB_TOKEN, PROJECTID_GITLAB)"
        exit 1
    fi
}

upload_artifact() {
    local lab_bin="$ROM_ROOT/vendor/custom/build/soong/bin/lab"

    if [[ ! -x "$lab_bin" ]]; then
        log_error "Lab binary not found or not executable at: $lab_bin"
        exit 1
    fi

    log_info "Uploading build via Lab binary..."

    local lab_output
    lab_output=$("$lab_bin" "$DEVICE")


    GITLAB_URL=$(echo "$lab_output" | grep "OTA_URL_RESULT:" | cut -d' ' -f2)


    if [[ -z "$GITLAB_URL" ]]; then
        log_error "Upload failed or URL not returned in output"
        exit 1
    fi


    convert_download_url "$FILENAME"


    log_info "GitLab URL: $GITLAB_URL"
    log_info "Download URL: $URL"
}

extract_metadata() {
    log_info "Extracting OTA metadata..."
    local metadata
    metadata=$(unzip -p "$ZIP" META-INF/com/android/metadata)

    POST_TIMESTAMP=$(echo "$metadata" | grep "^post-timestamp=" | cut -d= -f2 || true)
    OS_PATCH_LEVEL=$(echo "$metadata" | grep "^post-security-patch-level=" | cut -d= -f2 || true)
    OS_SDK_LEVEL=$(echo "$metadata" | grep "^post-sdk-level=" | cut -d= -f2 || true)
    OTA_PROPERTY_FILES=$(echo "$metadata" | grep "^ota-property-files=" | cut -d= -f2 | xargs || true)

    if [[ -z "$POST_TIMESTAMP" ]]; then
        POST_TIMESTAMP=$(date +%s)
    fi

    SHA256=$(sha256sum "$ZIP" | cut -d' ' -f1)
    SIZE=$(stat -c%s "$ZIP")

    log_info "SHA256: $SHA256"
    log_info "Size: $SIZE bytes"
}

check_additional_images() {
    if [[ -z "$URL" ]]; then
        return
    fi

    log_info "Checking for additional images..."
    local build_dir
    build_dir=$(dirname "$URL")

    IMAGES_JSON=""
    for image in boot.img vendor_boot.img dtbo.img; do
        local image_url="${build_dir}/${image}"

        if curl -fsI "$image_url" >/dev/null 2>&1; then
            log_info "Found additional image: ${image}"
            if [[ -z "$IMAGES_JSON" ]]; then
                IMAGES_JSON="      {\n        \"name\": \"$image\",\n        \"url\": \"$image_url\"\n      }"
            else
                IMAGES_JSON="${IMAGES_JSON},\n      {\n        \"name\": \"$image\",\n        \"url\": \"$image_url\"\n      }"
            fi
        fi
    done
}

build_json_payload() {
    local target_file="$1"
    mkdir -p "$(dirname "$target_file")"

    cat <<EOF > "$target_file"
[
  {
    "datetime": $POST_TIMESTAMP,
    "files": [
      {
        "filename": "$FILENAME",
        "os_patch_level": "$OS_PATCH_LEVEL",
        "os_sdk_level": $OS_SDK_LEVEL,
        "ota_property_files": "$OTA_PROPERTY_FILES",
        "sha256": "$SHA256",
        "size": $SIZE,
        "url": "${URL:-"https://example.com/dummy.zip"}"
      }
    ],
    "type": "ci",
    "version": "$BUILD_VERSION"$(if [[ -n "$IMAGES_JSON" ]]; then echo ","; fi)
EOF


    if [[ -n "$IMAGES_JSON" ]]; then

        cat <<EOF >> "$target_file"
    "additional_images": [
$(echo -e "$IMAGES_JSON")
    ]
EOF

    fi


    cat <<EOF >> "$target_file"

  }
]
EOF
}

convert_download_url() {
    local filename="$1"
    URL="https://ayakaui-download-proxy.ayakaui.workers.dev/d/${OTA_REPO_BRANCH}/${DEVICE}/${filename}"
}

create_local_json() {
    local output_json="${ROM_ROOT}/${DEVICE}.json"
    log_info "Generating local JSON file at ${output_json}..."
    
    build_json_payload "$output_json"
    
    log_success "Local JSON created successfully:"
    cat "$output_json"
}

generate_json_and_push() {
    log_info "Cloning OTA repository..."
    rm -rf "$OTA_REPO_DIR"
    git clone "$OTA_REPO_URL" "$OTA_REPO_DIR" --depth 1

    local json_file="$OTA_REPO_DIR/API/updater/${DEVICE}.json"
    build_json_payload "$json_file"

    log_info "Generated JSON Output:"
    cat "$json_file"

    cd "$OTA_REPO_DIR"
    git add "API/updater/${DEVICE}.json"
    git commit -m "OTA: Update ${DEVICE} $(date +%Y%m%d)"
    git push origin "$OTA_REPO_BRANCH"
}

# --------------------------------------------------------
# Main Execution
# --------------------------------------------------------
main() {
    setup_environment
    parse_arguments "$@"
    find_ota_zip
    extract_metadata

    if [[ "$JSON_ONLY" = true ]]; then
        create_local_json
        log_step "✅ JSON file created locally for $DEVICE"
        exit 0
    fi

    check_credentials
    upload_artifact
    check_additional_images
    generate_json_and_push

    log_step "✅ OTA Updated Successfully\n\nDevice: $DEVICE\nFile:   $FILENAME"
}

main "$@"
