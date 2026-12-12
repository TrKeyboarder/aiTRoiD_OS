# Lokal AI temeli: yapılandırma ve model manifest şablonu.
# Model dosyası (GGUF) imzalı güncelleme paketiyle gelir; kaynak ağaca konmaz.

PRODUCT_COPY_FILES += \
    device/pc/pc_x86_64/ai/ai.cfg:$(TARGET_COPY_OUT_VENDOR)/etc/ai.cfg \
    device/pc/pc_x86_64/ai/MODEL_MANIFEST.template.json:$(TARGET_COPY_OUT_VENDOR)/etc/ai-model-manifest.json

# Kurulum anında yalnızca imzalı model paketi değil, ayrıcalık listesi de gelir.
PRODUCT_COPY_FILES += \
    device/pc/pc_x86_64/ai/privapp-permissions-aitroid.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/privapp-permissions-aitroid.xml

# Gelecek (ilk tam ROM derlemesinde): AiEngine native servisi (ai/engine/) ve
# PcLogCollector; external/MNN Soong kuralları hazır olduğunda bağlanacak.
# PRODUCT_PACKAGES += aitroid-ai-engine
