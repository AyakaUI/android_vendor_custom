CUSTOM_PLATFORM_VERSION := 17.2

CUSTOM_VERSION := $(AYAKA_BUILD)-$(CUSTOM_PLATFORM_VERSION)
CUSTOM_VERSION_PROP := seventeen

# AyakaUI Platform Version
# {CUSTOM_BUILD_DATE} is expanded at build.prop generation time from BUILD_DATETIME_FILE
# so product config stays stable across builds and avoids Soong/Kati regeneration.
PRODUCT_PRODUCT_PROPERTIES += \
    ro.custom.build.date={CUSTOM_BUILD_DATE} \
    ro.ayaka.device=$(AYAKA_BUILD) \
    ro.ayaka.maintainer=$(AYAKA_MAINTAINER) \
    ro.custom.version=Ayaka_$(CUSTOM_VERSION)-{CUSTOM_BUILD_DATE}

TARGET_PRODUCT_SHORT := $(subst ayaka_,,$(AYAKA_BUILD))

ifeq ($(WITH_GMS),true)
    $(call inherit-product, vendor/pixel/gms/products/gms.mk)
    AYAKA_BUILD_TYPE ?= GAPPS
else
    AYAKA_BUILD_TYPE ?= VANILLA
endif

# Updater
ifeq ($(IS_OFFICIAL),true)
    BUILD_TYPE ?= OFFICIAL
    PRODUCT_PRODUCT_PROPERTIES += \
        net.ayaka.build_type=ci \
        net.ayaka.version=$(CUSTOM_VERSION_PROP)
else
    BUILD_TYPE ?= UNOFFICIAL
endif

AYAKA_VERSION := $(TARGET_PRODUCT_SHORT)-$(AYAKA_BUILD_TYPE)-$(CUSTOM_PLATFORM_VERSION)

PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
  ro.ayaka.version=$(AYAKA_VERSION)-{CUSTOM_BUILD_DATE}
