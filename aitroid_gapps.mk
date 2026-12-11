# aiTRoiD_OS — GAPPS sürümü (builder kendi Google uygulamalarını getirir)
# Google APK'ları bu repoya konmaz; WITH_GMS=true ile upstream'in mevcut mekanizması kullanılır.
WITH_GMS := true
$(call inherit-product, device/pc/pc_x86_64/lineage_pc_x86_64.mk)

PRODUCT_NAME := aitroid_gapps
PRODUCT_BRAND := aiTRoiD
PRODUCT_MODEL := aiTRoiD PC
PRODUCT_MANUFACTURER := aiTRoiD

PRODUCT_VENDOR_PROPERTIES += \
    ro.aitroid.edition=gapps \
    ro.aitroid.ai.tier=B

$(call inherit-product-if-exists, device/pc/pc_x86_64/ai/ai.mk)
