# aiTRoiD_OS ortak ürün tabanı.
# Upstream cihaz ağacının device.mk / pc_ui katmanları üzerine kurulur; marka ve sürüm
# ayarlarını burada toplarız. Ürün dosyaları doğrudan lineage_pc_x86_64.mk'ye bakmaz.
$(call inherit-product, device/pc/pc_x86_64/lineage_pc_x86_64.mk)

PRODUCT_BRAND := aiTRoiD
PRODUCT_MANUFACTURER := aiTRoiD
PRODUCT_MODEL := aiTRoiD PC
