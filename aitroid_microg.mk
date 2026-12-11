# aiTRoiD_OS — microG sürümü (Google uygulaması yok, varsayılan açık sürüm)
WITH_GMS := false
$(call inherit-product, device/pc/pc_x86_64/lineage_pc_x86_64.mk)

PRODUCT_NAME := aitroid_microg
PRODUCT_BRAND := aiTRoiD
PRODUCT_MODEL := aiTRoiD PC
PRODUCT_MANUFACTURER := aiTRoiD

PRODUCT_VENDOR_PROPERTIES += \
    ro.aitroid.edition=microg \
    ro.aitroid.ai.tier=B

$(call inherit-product-if-exists, device/pc/pc_x86_64/ai/ai.mk)
