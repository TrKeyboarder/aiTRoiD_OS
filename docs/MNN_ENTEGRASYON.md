# MNN entegrasyonu — durum raporu

## Seçilen model

**Qwen3.5-2B-MNN (instruct)** — `taobao-mnn/Qwen3.5-2B-MNN` /
ModelScope `MNN/Qwen3.5-2B-MNN`. Gerekçe:

- İki MNN adayından (instruct vs Claude-opus-distilled) yalnızca instruct
  `enable_thinking=false` ile doğrudan cevap veriyor; distilled düşünme
  izini sızdırıyor ve şablon görevlerinde bütçeyi yiyor.
- İki model de aynı hızda (~7,1-7,9 tok/s bu donanımda).
- Ağırlıklar dondurulmuş HQQ 4-bit; sistem bilgisi RAG'dan gelecek,
  yeniden eğitim ana yol değil (bkz. `docs/MNN_RAG_KARARI.md`).

Manifest: `ai/MODEL_MANIFEST.template.json` (v0.2.0, dosya hash'leriyle).
Eski GGUF v1 modeli yedek olarak manifest içinde kayıtlı.

## Motor

- Kaynak: MNN **3.6.2**, `MNN_BUILD_LLM=ON`, `MNN_LLM_BUILD_DEMO=ON`.
- Host derlemesi (bu makine, zig cc/c++ 0.14.1 + cmake 3.31.6 + ninja):
  `llm_demo` + `libMNN.so`/`libllm.so`, kurulum `mnn/install/`,
  çalıştırıcı `mnn-llm <model_dizini>/config.json <prompt.txt> [tok] [nothinking]`.
- Statik musl sürümü de derlendi (Android kernel üzerinde koşabilen bağımsız
  binary, 93 MB) — VM testinde kullanıldı.

## Repo tarafı (bu commit)

| Dosya | İçerik |
|---|---|
| `local_manifest.xml` | `external/MNN` (3.6.2) projesi eklendi |
| `ai/engine/AiEngine.cpp` | MNN-LLM sarmalayıcı servis (stdin satır → cevap; tek-atımlık prompt dosyası modu) |
| `ai/engine/Android.bp` | `aitroid-ai-engine` cc_binary **iskeleti** (henüz ürüne bağlı değil) |
| `ai/engine/aitroid-ai.rc` | init servis tanımı (disabled, on-demand) |
| `sepolicy/vendor/aitroid_ai.te` | en az yetkili domain: model paketi okuma, kendi data dizini, logd |
| `sepolicy/vendor/file_contexts` | binary/model/data/socket etiketleri |
| `ai/privapp-permissions-aitroid.xml` | READ_LOGS, PACKAGE_USAGE_STATS, QUERY_ALL_PACKAGES, POST_NOTIFICATIONS, FOREGROUND_SERVICE |
| `ai/ai.cfg` | `ENGINE=mnn`, `MODEL_FORMAT=mnn-int4`, `AI_THREADS=4`, `AI_THINKING=0` |
| `ai/ai.mk` | ayrıcalık XML'i vendor permissions'a kopyalanır |

**Doğrulanmamış kısım:** `external/MNN`'de upstream Android.bp yok (CMake-only).
libMNN + libllm'in Soong ile x86_64 Android derlemesi ilk tam ROM
derlemesinde yapılacak; bu yüzden `aitroid-ai-engine` henüz
`PRODUCT_PACKAGES`'a bağlı değil ve ROM derlemesini kırmıyor.
Bu makinede tam AOSP senkron + derleme (3,7 GiB RAM) yapılamaz.

## VM testi (sanal cihaz)

ISO: microG imajı yeniden paketlendi (system.img +1,6 GB büyütüldü;
statik binary + model + selftest init servisi enjekte edildi).

- **Engine guest içinde çalıştı:** initrd test scripti üzerinden statik
  binary, Android kernel üzerinde inference üretti (3072 MB guest):
  decode **7,33 tok/s**, cevap + temiz kapanış.
- **2 GB guest'te OOM:** model süreç anon RSS ~1,9 GB (host'ta da ölçüldü:
  1892 MB). `MNN_LOW_MEMORY` + `MNN_SUPPORT_TRANSFORMER_FUSE` açık
  derlemede de aynı. Sonuç: 2B model 4 GB cihazda Android sistemiyle
  birlikte sınırda; Tier B için ya bağlam/KV ayarı ya da 0.8B-MNN varyantı
  değerlendirilecek.
- **Masaüstü boot testi yapılamadı:** Bu QEMU kurulumunda virtio-vga-gl/SDL
  modülleri yüklenemiyor (çıkarılmış paket, modül yolu); std/bochs VGA ile
  SurfaceFlinger döngüye giriyor. Kontrol: **orijinal (değiştirilmemiş) ISO
  da aynı davranışı veriyor** — sorun imajımızda değil, VM grafik
  yapılandırmasında. Düzgün QEMU + virtio-vga-gl ile masaüstü testi,
  AOSP derleme sonrası yapılacaklar listesinde.

## Sıradaki adımlar

1. İlk tam ROM derlemesinde `external/MNN` Soong kurallarını yaz/incele,
   `aitroid-ai-engine`'i `PRODUCT_PACKAGES`'a bağla, sepolicy'yi derleme
   hatalarına göre daralt.
2. 4 GB bellek ayarı: bağlamı 2048'e sabitle, KV/dequant davranışını guest
   RAM 2048'de yeniden ölç; gerekirse Tier B modeli 0.8B-MNN'e çek.
3. AiEngineManager (framework tarafı) + RAG dizinleme (BM25 ilk sürüm).
4. Gerçek QEMU/virtio-gpu ortamında masaüstü boot + selftest'in
   boot_completed üzerinden de çalıştığını doğrula.

## Madde 1 güncellemesi: MCP broker + AiAccess (aynı gece)

- `ai/broker/mcp_broker.cpp`: token korumalı, yalnızca 127.0.0.1'de dinleyen
  MCP broker prototipi (`tools/list`, `get_device_info`, `read_logs`,
  `policy_check`, `open_app`). Host'ta doğrulandı: tokensız istek 401,
  Tier 3 kararı `requires_biometric`, yasak yol reddi, kuyruk okuma.
- Aynı broker statik (musl) derlenip VM guest'inde koşuldu: liste, cihaz
  bilgisi ve Tier 3 kararı serial konsoldan birebir alındı. Guest notu:
  `get_device_info` cpu/mem alanları guest /proc ayrıştırıcısında boş
  döndü (biçim farkı) — Android tarafında düzeltilecek küçük iş.
- `ai/access/`: AiAccessService Java iskeleti + manifest + erişilebilirlik
  tanımı + ön-etkinleştirme provisioning notu. Henüz derlenmedi (SDK yok);
  ilk ROM derlemesinde doğrulanacak.

## Madde 2 ön testi (GAPPS ISO, aynı gece) — masaüstü boot açıldı

Önceki "masaüstü boot yapılamadı" maddesi GAPPS ISO ile çözüldü:
eksik olan imaj değil, QEMU tarafıydı. `qemu-system-modules-opengl`
+ `libva2`/`libva-drm2` paketleri indirildi, modüller tek dizinde
birleştirildi; boot artık `virtio-vga-gl` + `egl-headless`/SDL-GL ile:
kernel logunda `sys.boot_completed=1` (176. sn), bootanim normal
bitti, SurfaceFlinger çökme döngüsü yok. Kontrol (GL'siz
`virtio-gpu-pci`) aynı çökme döngüsünü verdi: sorun grafik cihazında.

- **GAPPS vs microG boyut farkı:** GAPPS `system.img` EROFS (LZ4,
  özgün boyut 5,14 GB → diskte 2,65 GB, oran %51,6, 22.046 dosya);
  microG `system.img` ham ext4 (4,89 GB, ~67 MB boş). Uygulama
  sayıları aynı (app 18/18, priv-app 36/36); fark içerik kaybı
  değil sıkıştırma. **Sonuç:** GAPPS repack'inde debugfs yolu yok,
  `mkfs.erofs` ile yeniden derleme gerekir.
- **adb kanalı:** `androidboot.pc.adb=1` ile TCP 5555 açılıyor
  (init.pc.rc'deki GRUB "adb over network" girişi); onay sonrası
  shell çalıştı (Android 17, tek ekran displayId=0, 1280x800).
  QEMU `screendump` GL scanout'ta "no surface" veriyor; görsel
  doğrulama `adb screencap` ile alındı (kurulum sihirbazı).
- **Sanal ekran shell'den açılamıyor (beklenen):**
  `cmd display create-virtual-display` yok ("Unknown command");
  `am start --display 1` shell uid'sinden SecurityException.
  Madde 2'nin mekanizması bu yüzden AiAccess'in sistem seviyesinde
  olması şart — gerçek sanal ekran testi, AiAccess APK'sı derlenip
  EROFS'a gömüldükten sonra yapılacak.
