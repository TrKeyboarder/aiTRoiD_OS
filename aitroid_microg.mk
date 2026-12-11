# aiTRoiD_OS — microG sürümü (Google uygulaması yok, varsayılan açık sürüm)
WITH_GMS := false
$(call inherit-product, device/pc/pc_x86_64/aitroid_base.mk)

PRODUCT_NAME := aitroid_microg

PRODUCT_VENDOR_PROPERTIES += \
    ro.aitroid.edition=microg \
    ro.aitroid.ai.tier=B

$(call inherit-product-if-exists, device/pc/pc_x86_64/ai/ai.mk)
