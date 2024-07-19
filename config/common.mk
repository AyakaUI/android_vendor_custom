# Common PixelOS stuff.

# Bootanimation
ifeq ($(strip $(TARGET_SCREEN_WIDTH)),)
    $(warning "TARGET_SCREEN_WIDTH is undefined, assuming 1080p")
else
    $(call soong_config_set,vendor_custom,bootanimation_res,$(TARGET_SCREEN_WIDTH))
endif

PRODUCT_PACKAGES += \
    bootanimation_pixelos

# Call Recording
TARGET_CALL_RECORDING_SUPPORTED ?= true

ifneq ($(TARGET_CALL_RECORDING_SUPPORTED),false)
PRODUCT_COPY_FILES += \
    vendor/custom/config/permissions/com.google.android.apps.dialer.call_recording_audio.features.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/com.google.android.apps.dialer.call_recording_audio.features.xml
endif

# Charger
WITH_LINEAGE_CHARGER := false
PRODUCT_PACKAGES += \
    custom_charger_animation \
    custom_charger_animation_vendor

# Enable Material Design 3 Expressive
PRODUCT_PRODUCT_PROPERTIES += is_expressive_design_enabled=true

# Face Unlock
TARGET_FACE_UNLOCK_SUPPORTED ?= $(TARGET_SUPPORTS_64_BIT_APPS)
TARGET_PROVIDES_FACE_UNLOCK_HAL ?= false

ifeq ($(TARGET_PROVIDES_FACE_UNLOCK_HAL), false)
ifeq ($(TARGET_FACE_UNLOCK_SUPPORTED),true)
PRODUCT_PACKAGES += \
    ParanoidSense

PRODUCT_SYSTEM_EXT_PROPERTIES += \
    ro.face.sense_service=true

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.biometrics.face.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/android.hardware.biometrics.face.xml
endif
endif

# GMS
include vendor/custom/config/pixel.mk

# EPPE
ifneq ($(TARGET_DISABLE_EPPE),true)
# Require all requested packages to exist
<<<<<<< HEAD
$(call enforce-product-packages-exist-internal,$(wildcard device/*/$(CUSTOM_BUILD)/$(TARGET_PRODUCT).mk),product_manifest.xml rild Calendar android.hidl.memory@1.0-impl.vendor vndk_apex_snapshot_package vendor_supplemental_security_patches.xml)
=======
$(call enforce-product-packages-exist-internal,$(wildcard device/*/$(AYAKA_BUILD)/$(TARGET_PRODUCT).mk),product_manifest.xml rild Calendar android.hidl.memory@1.0-impl.vendor vndk_apex_snapshot_package)
>>>>>>> 51dc9c0 (treewide: adapt for AyakaUI)
endif

# Lineage-specific file
PRODUCT_COPY_FILES += \
    vendor/custom/config/permissions/privapp-permissions-lineagehw.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/permissions/privapp-permissions-lineagehw.xml

# Google Photos Pixel Exclusive XML
PRODUCT_COPY_FILES += \
    vendor/custom/prebuilt/common/etc/sysconfig/pixel_2016_exclusive.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/sysconfig/pixel_2016_exclusive.xml

PRODUCT_PACKAGES += \
    DroidSpaces

# Overlay
PRODUCT_PACKAGE_OVERLAYS += \
    vendor/custom/overlay/common

ifeq ($(TARGET_IS_TABLET),true)
PRODUCT_PACKAGE_OVERLAYS += \
    vendor/custom/overlay/tablet
endif

PRODUCT_PACKAGES += \
    FrameworkOverlayCustom \
    GoogleDialerOverlayCustom \
    SettingsOverlayCustom

# Quick Tap
ifneq ($(TARGET_SUPPORTS_QUICK_TAP),false)
PRODUCT_PACKAGES += \
    ColumbusService
endif

# TouchGesture
PRODUCT_PACKAGES += \
    TouchGestures

# Updater
include vendor/custom/config/ota.mk

# Version
include vendor/custom/config/version.mk
<<<<<<< HEAD
<<<<<<< HEAD

<<<<<<< HEAD
=======

>>>>>>> 856d0d9 (soong: Conditionally spoof ro.product.first_api_level to 32)
SOONG_CONFIG_NAMESPACES += lineageGlobalVars
SOONG_CONFIG_lineageGlobalVars += \
    spoof_first_api_level_32

# Soong bool variables
SOONG_CONFIG_lineageGlobalVars_spoof_first_api_level_32 := $(SPOOF_FIRST_API_LEVEL_32)
<<<<<<< HEAD
=======
-include vendor/certification/config.mk
>>>>>>> 4a7d513 (config: Include vendor/certification)
=======
>>>>>>> cc52014 (Revert "config: Include vendor/certification")
=======
>>>>>>> 856d0d9 (soong: Conditionally spoof ro.product.first_api_level to 32)
