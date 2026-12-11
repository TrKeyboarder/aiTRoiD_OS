# Karar: MNN çıkarımı + eğitimsiz model + RAG

## Gözlem

Huawei Nova Y91 (Android, CPU) üzerinde aynı modelin MNN formatı GGUF'a
göre yaklaşık **2× hızlı** ölçüldü. Literatür de benzer farkı raporluyor
(ör. Qwen2.5-3B: MNN ~10 tok/s vs llama.cpp Q4_0 ~5,3 tok/s).

## Karar

1. **Eğitim ana yoldan çıkarılır.** Off-the-shelf instruct model (aday:
   Qwen3-1.7B) ağırlıkları dondurulur; ince ayar yalnızca gerekirse adapter
   olarak eklenir. v1/v3 eğitilmiş GGUF'lar yedek olarak kalır.
2. **Sistem bilgisi RAG ile gelir.** Docs + log şablonları dizinlenir
   (ilk sürüm BM25/anahtar kelime; embedding modeli gerekirse küçük bir
   çok dilli model MNN ile koşulur). Güncelleme = imzalı RAG paketi
   (manifest hash listesi aynı düzene girer); model yeniden eğitilmez.
3. **Çıktı disiplini prompt + doğrulama ile sağlanır.** Log görevlerinde
   şablon promptu + PolicyEngine doğrulaması (kanıt satırı log tamponunda
   birebir aranır, yapı denetlenir, gerekirse yeniden üretme istenir).
   Böylece eğitimden gelen format daralması (serbest sorulara şablon
   kaçırma) oluşmaz; genel yetenek tabanda korunur.

## x86 uyarısı (ölçülene kadar varsayım yok)

MNN, Android x86/x86_64 ve Linux x86_64'ü kaynak derlemeyle destekler;
hazır Android binary'leri yalnızca ARM. Telefonlardaki 2× fark ARM NEON
karnellerinden geliyor olabilir; Acer (x86) üzerinde aynı kazanç garanti
değil. Bu yüzden ilk adım bu makinede karşılaştırmalı ölçüm:

- MNN Linux x86_64 build + Qwen3-1.7B INT4 (.mnn) → tok/s, RSS
- GGUF Q4_K_M aynı model, llama.cpp → tok/s, RSS

Kazanç x86'da da doğrulanırsa AiEngineService MNN Java/JNI API ile entegre
edilir (ROM içinde kaynaktan derlenir); doğrulanmazsa GGUF hattı kalır.
Her durumda engine soyutlaması (GGUF/MNN değişimi servisi bozmaz) korunur.
