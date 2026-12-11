# Lokal AI temeli: yapılandırma ve model manifest şablonu.
# Model dosyası (GGUF) imzalı güncelleme paketiyle gelir; kaynak ağaca konmaz.

PRODUCT_COPY_FILES += \
    device/pc/pc_x86_64/ai/ai.cfg:$(TARGET_COPY_OUT_VENDOR)/etc/ai.cfg \
    device/pc/pc_x86_64/ai/MODEL_MANIFEST.template.json:$(TARGET_COPY_OUT_VENDOR)/etc/ai-model-manifest.json

# Gelecek: AiEngineService / PcLogCollector AIDL servisleri buraya eklenir.
# PRODUCT_PACKAGES += AiEngineService PcLogCollector
