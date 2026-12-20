# aiTRoiD_OS

![aiTRoiD_OS](docs/branding/logo.webp)

**Cihazında yaşayan yerel AI ile Android + Linux masaüstü**

aiTRoiD_OS; Android uygulama uyumluluğu için mevcut Android 17 platform kaynaklarından yararlanan,
x86-64 PC'ler için **kendi mimarisi ve ürün kimliği olan bağımsız bir işletim sistemi projesidir**. Android uygulamaları ve Linux konteynerleri aynı masaüstünde yan yana açılır. Hedefimiz,
eski ve düşük donanımlı laptop'larda (ör. 4 GB RAM, i5-5100U) stabil çalışan; sistemini kendi
koruma, takip ve asistan yetenekleriyle yöneten bir masaüstüdür.

| Koyu masaüstü | Açık masaüstü |
| --- | --- |
| ![Koyu duvar kâğıdı](docs/branding/desktop-dark.webp) | ![Açık duvar kâğıdı](docs/branding/desktop-light.webp) |

| Terminal | Ayarlar | Görüntüleyici | Yazıcılar |
| --- | --- | --- | --- |
| ![Terminal simgesi](docs/branding/terminal.webp) | ![Ayarlar simgesi](docs/branding/settings.webp) | ![Görüntüleyici simgesi](docs/branding/viewer.webp) | ![Yazıcılar simgesi](docs/branding/printer.webp) |

## Öne çıkanlar

- **İki sürüm:** `aitroid_microg` (Google uygulaması yok, açık sürüm) ve `aitroid_gapps` (Google
  uygulamaları — builder kendi dosyalarını getirir; repoya konmaz). Güncelleme paketlerinde
  `flavor` alanı sürümleri birbirinden ayırır.
- **Yerel AI:** Android, kernel ve Linux konteynerlerinin loglarını okur; anomali/sızma desenlerini
  arar; kullanıcıya uyarır ve **onayıyla** tipli yetki çağrıları gerçekleştirir. Tamamen cihazda
  çalışır, bulut doğrulamasına ihtiyaç duymaz.
- **Güvenli güncelleme:** RSA-SHA256 imzalı manifest, dosya hash'leri, edition kontrolü ve üç
  başarısız açılışta otomatik geri alma.
- **Masaüstü:** GRUB ile UEFI/BIOS açılış, kurulu sistem veya canlı USB, Wayland tabanlı Linux
  pencereleri, sürücüler, HAL'ler ve masaüstü uygulamaları tek bir ağaçtan derlenir.
- **Düşük donanım:** model ve bağlam boyutu RAM'e göre kademelenir (aşağıya bakın).

## Yerel AI mimarisi (özet)

```
log kaynakları → maskeleme + kategorileme → JSONL halka tampon
      → RAG + donanım/güç bağlamı → MNN / Qwen3.5-2B-MNN (INT4, eğitimsiz dondurulmuş ağırlık)
      → öneri → deterministik politika motoru → kullanıcı onayı → tipli capability API
```

Model **önerir**, politika motoru **karar verir**; modele ham kabuk/root yetkisi verilmez.
Ayrıntılar: [AI mimarisi](docs/AI_MIMARISI.md), [yetki katmanları](ai/POLICY.md),
[log şeması](ai/LOG_SCHEMA.md).

## Donanım kademeleri

| Kademe | RAM | Model | Bağlam | Vision |
| --- | --- | --- | --- | --- |
| A | ≥ 8 GB | Qwen3.5-2B | 4K | açık |
| B (hedef) | 4 GB | Qwen3.5-2B-MNN INT4 | 2K | isteğe bağlı |
| C | 2 GB | Qwen3-0.6B | 1–2K | kapalı |

## Derleme

```sh
# Android 17 uyumlu platform kaynaklarını indirir; bu, aiTRoiD_OS'un proje kökeni değil teknik kaynak tabanıdır.
# Bu komut yalnızca Android platform kaynak tabanını getirir; aiTRoiD_OS bu projenin çatalı değildir.
repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs
mkdir -p .repo/local_manifests
curl -o .repo/local_manifests/aitroid.xml \
  https://raw.githubusercontent.com/TrKeyboarder/aiTRoiD_OS/lineage-24.0/local_manifest.xml
repo sync
device/pc/pc_x86_64/patches/apply.sh

# Kaynak ağacını ve derleme makinesini kontrol et
python3 device/pc/pc_x86_64/tools/aitroid-build doctor

# Sadece kernel; artımlı çıktı korunur
python3 device/pc/pc_x86_64/tools/aitroid-build kernel

# Tek bir Soong modülü
python3 device/pc/pc_x86_64/tools/aitroid-build module pc-bootlog

# Tam Android ürünü (varsayılan microG; --flavor gapps seçilebilir)
python3 device/pc/pc_x86_64/tools/aitroid-build system --flavor microg

# Var olan kernel + system.img ile ISO paketle
python3 device/pc/pc_x86_64/tools/aitroid-build iso out/aitroid-test.iso

# Tam sürüm: kernel → Android → ISO
python3 device/pc/pc_x86_64/tools/aitroid-build release out/aitroid.iso --flavor microg
```

Derleme yöneticisi CPU/RAM durumuna göre muhafazakâr paralellik seçer; `--jobs N` ile
manuel sınır verilebilir. Kernel tarafında `KERNEL_JOBS=N` de kullanılabilir.
`--profile full` (varsayılan) tüm donanım desteklerini korur; `--profile generic` Surface,
Galaxy Book 12 OLED, IPU6 kamera ve harici özel sürücüleri derleme dışı bırakır.
Yeni bir generic kaynak ağacı için ilk `repo init` komutuna
`--groups=default,-surface,-galaxybook,-ipu6-camera,-broadcom-wl` eklenmelidir.
Mevcut checkout'ta bu seçim önceden indirilmiş kaynakları silmez.
Komutlar mevcut `out/` ve kernel çıktılarını silmez; günlük geliştirmede `make clean`
veya `rm -rf out` çalıştırılmaz. Ayrıntılar: [Derleme mimarisi](docs/BUILD.md).

`local_manifest.xml`, aiTRoiD_OS'un kendi PC cihaz ağacını ve seçilmiş platform bileşenlerini Android kaynak ağacına bağlar. Harici projeler teknik bağımlılıklardır; aiTRoiD_OS'un ürün kimliğini veya proje soyunu belirlemez.

## Güncelleme

Kurulu sistem, **System updates** uygulamasından tek bir paket dosyasıyla güncellenir. Paket biçimi
ve imza doğrulaması [kendi belgemizde](docs/UPDATES.md) anlatılır. AI model dosyası da aynı
imanın kapsamındadır.

## Belgeler

- [Yerel AI mimarisi](docs/AI_MIMARISI.md)
- [GBOS'tan alınanlar ve sıra planı](docs/GBOS_ENTEGRASYON.md)
- [Güncelleme ve imza](docs/UPDATES.md)
- [AI yetki politikası](ai/POLICY.md) · [Log şeması](ai/LOG_SCHEMA.md) · [AI yapılandırması](ai/ai.cfg)

## Köken ve lisans

aiTRoiD_OS bağımsız bir işletim sistemi projesidir. Android uygulama uyumluluğu, donanım desteği ve derleme altyapısı için mevcut açık kaynak Android bileşenlerinden ve seçilmiş PC platform projelerinden yararlanır. Bu teknik kaynakların kullanılması projeyi LineageOS, Android-x86 veya başka bir projenin çatalı yapmaz. Bağımlı projeler ve lisansları `local_manifest.xml` içinde izlenir. aiTRoiD_OS'un mimari kararları, entegrasyonları ve ürün yol haritası bu projeye aittir. Kaynak kodu Apache-2.0 (ayrıca belirtilen bileşenler kendi lisanslarına tabidir).
