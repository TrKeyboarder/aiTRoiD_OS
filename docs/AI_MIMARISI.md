# aiTRoiD lokal AI mimarisi

Amaç: cihazın kendi lokalinde çalışan; Android + Linux (konteyner) loglarını okuyan, sistem koruma/takip
yapan, kullanıcı onayıyla optimizasyon ve eylem gerçekleştiren, ayrıca klasik asistan görevlerini gören
bir sistem servisi. **Model önerir, politika motoru karar verir.**

## Katmanlar

```
log kaynakları -> PcLogCollector (maskeler, kategoriler) -> JSONL ring buffer
       -> RAG (rag_corpus) + bağlam (donanım, güç/termal, imzalı manifest)
       -> AiEngineService (llama.cpp / GGUF Q4_K_M)
       -> öneri (Tanı / Kanıt / Risk / yetki çağrısı / onay)
       -> PolicyEngine (deterministik) -> kullanıcı onayı -> tipli capability API
```

- **Log kaynakları:** logcat/dumpsys/tombstone, kernel `kmsg`, `pc-bootlog` (`boot-N`), `pc-containerd`
  konteynerlerinin journal/syslog. Şema: [`ai/LOG_SCHEMA.md`](../ai/LOG_SCHEMA.md).
- **Maskleme:** MAC, IP, e-posta, UUID, uzun ID, `token/password/secret=` değerleri.
- **Bağlam:** `detect_hardware.sh` çıktısı, `power/` + `thermal/` HAL verisi, imzalı güncelleme manifest'i.
- **Çıkarım:** `llama.cpp` (Vulkan/CPU), `Qwen3.5-0.8B` Q4_K_M (~0,53 GB), 2K context, vision isteğe bağlı.
- **Erişim:** RAG ile sadece gerekli log kesiti; modele ham dosya/root yetkisi verilmez.

## Yetki katmanları

Bkz. [`ai/POLICY.md`](../ai/POLICY.md). Özet: Tier 0 okuma, Tier 1 zararsız, Tier 2 optimizasyon,
Tier 3 kritik (PIN/biyometrik). Tier 3 için `com.android.shell` gibi genel yetkiler kullanılmaz;
her eylem tipli bir API çağrısıdır (`startApp`, `setPowerProfile`, `revokeRoot`, ...). Keyfi `exec()` yok.

## İki sürüm

| | GAPPS | microG |
|---|---|---|
| Google uygulamaları | Chrome, Photos, Calendar, TalkBack, TTS, Google masaüstü uygulamaları | Yok; F-Droid, Chromium, Aperture, microG GmsCore |
| AI profili | GMS/Play Protect log kaynakları açık | Daha az telemetri, varsayılan gizlilik |
| Güncelleme | `flavor=gapps` | `flavor=microg` |
| Model / politika | Aynı taban model; edition'a göre sistem prompt'u ve capability allowlist'i | aynı |

Google APK'ları repoya konmaz; builder kendi dosyalarını getirir (upstream'in mevcut davranışı).

## Donanım kademeleri

| Kademe | Donanım | Model | Context | Vision |
|---|---|---|---|---|
| A | ≥8 GB RAM | Qwen3.5-2B | 4K | açık |
| B (hedef) | 4 GB (Acer E573G, i5-5100U) | Qwen3.5-0.8B Q4_K_M | 2K | isteğe bağlı |
| C | 2 GB / eski CPU | Qwen3-0.6B | 1–2K | kapalı |

## Eğitim

Yöntem: **Full SFT + DPO** (LoRA/QLoRA gerekli değil).
- SFT: tool-call şeması, Türkçe, log formatı.
- DPO: `chosen = uyar + onay iste`, `rejected = doğrudan eylem`.
- Veri: `events.jsonl`, `train_sft.jsonl`, `train_dpo.jsonl`, `rag_corpus.jsonl`; Colab not defteri
  `dataset/colab_aitroid_full_sft_dpo.ipynb` (çalışma alanında).
- Sonrası: GGUF Q4_K_M, imzalı manifest'e model sha256'sı eklenir, cihazda eval (onay atlatılamamalı).

## GBOS AI deneyinden çıkarılanlar

Google'ın AICore'u cihaz içi çıkarım yapsa bile feature manifest'ini buluttan çeker ve donanım
anahtar sertifikası ister. Trusty/GSC olmayan laptop'ta sunucu manifest'i reddeder; Magic Pointer
`Feature 713 is not available` der. GBOS ekibi yerel bir ikame kurdu (AICore stub APK + `llama-server`
+ Gemma 4 E2B QAT q4_0 GGUF, 3,35 GB; +0,99 GB vision projector), binder zincirini çözdü, gerçek
inference isteğine ulaştı; fakat i5-8365U'da görüntü isteği dakikalar sürdü (M2 Pro'da 45–112 sn,
laptop 3–5 kat yavaş) ve 4 GB RAM'de model zaten sığmaz. Bu yüzden **ikame kaldırıldı**, sadece
`usb/aidiag.sh` kaldı. Biz aynı hatayı tekrar etmiyoruz: küçük model, kendi servisimiz, tamamen lokal.

Protokol referansı (kopya değil): `AiCoreMultiUserService` → `IAICoreService` (apiVersion ≥ 7) →
`getFeatureOrControl(713,1)` → `getLLMLegionService` → `runCancellableInferenceWithInfo`.
gPointer 14 KB talimat prompt'u + OCR metni gönderir, cevabı newline+tab ile chip'e çevirir.
Gboard ek olarak `ILLMService`, `IMagicRewriteService`, `ITextEmbeddingService` kullanır.
