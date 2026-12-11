# GBOS'tan aiTRoiD_OS'a taşınacaklar (revize plan)

Kaynak: `linuxkid473/gbos-x86` (build 17068098) ve yerel olarak çıkarılıp doğrulanan Google `lapis` görüntüsü.
Temel kural: **Google ikilileri, `usb/patched/*`, `libkm_compat.so`, sahte attestation ve rEFInd alınmaz.**
Bizim tabanımız kaynaktan derlenen LineageOS 24.0'dır; GBOS ise kapalı Google görüntüsünü yamayan bir hattır.
Bu yüzden kod değil, **teknik ve mimari bileşenler** taşınır.

## Taşıma tablosu

| # | Bileşen | GBOS kaynağı | aiTRoiD hedefi | Durum | Lisans / not |
|---|---|---|---|---|---|
| 1 | İmzalı güncelleme + geri alma | `usb/sysupdate.sh`, `updater-app/`, `docs/system-update.md` | `docs/UPDATES.md` (zaten RSA-SHA256 manifest + flavor + 2 denemeli GRUB rollback var) | **Genişletme** | 3 denemeli rollback, delta bundle, edition ayrımı eklenecek |
| 2 | Boot-time donanım tespiti + cfg | `tools/detect_hardware.sh`, `usb/gbos.cfg` | `rootdir/` + `ai/ai.cfg` | Planlandı | Apache-2.0 taraf; "tek image, çok cihaz" |
| 3 | Açık Thermal HAL | `thermal/` | `thermal/` (yeni) | Planlandı | Alpha; `power/` HAL ile birleşir |
| 4 | Kernel ISA emülasyonu | `kernel/isa_emu_patch/`, `isa-emu/` | `kernel/` patch serisi + `patches/apply.sh` | Planlandı | GPL; #UD handler, 13.373 KAT; i5-5100U AVX2 yeterli, sadece yeni ISA'lı hazır ikili gerekirse açılır |
| 5 | ashmem shim | `kernel/ashmem_shim/` | `kernel/` patch | Opsiyonel | Eski uygulama uyumu |
| 6 | KernelSU | `kernel/kernelsu/apply.sh` | `kernel/` + `packages/apps/PcRoot` | Opsiyonel | Uygulama başına root; AI yetkileri ayrı UID ile sınırlanır |
| 7 | Parmak izi HAL | `fingerprint/` | `fingerprint/` (yeni) | Opsiyonel | Goodix AIDL; Tier 3 onay için biyometrik |
| 8 | Sensör / tablet modu | `sensors/trogdor/`, `usb/tablet_mode.sh` | mevcut `sensors/` ile birleştirme | Opsiyonel | RRO + `intel_hid` tablet switch |
| 9 | Yayın/test disiplini | `HANDOFF.md`, `porting.md`, `tools/test_*.sh`, `tools/release.sh` | `docs/HANDOFF.md`, `docs/PORTING.md`, `tools/test_*.sh` | Süreç | Her donanım bulgusu kanıtla kaydedilir |
| 10 | AI protokol referansı | `HANDOFF.md` (AICore/gPointer) | `docs/AI_MIMARISI.md` | Referans | Binder zinciri, feature 713, prompt/chip formatı; Google kodu kopyalanmaz |
| 11 | Günlük tanılama | `usb/aidiag.sh`, `boot-N/` | `ai/LOG_SCHEMA.md`, `rootdir/` | Planlandı | Maskelenmiş olay akışı |

## Alınmayanlar

- `lapis/parts`, Google recovery/OTA, `usb/patched/*`, `usb/libkm_compat.so`
- Trusty/GSC VINTF gizleme ve yazılım attestation (aiTRoiD'da bu servisler yok; sahte sertifikasyon hedef değil)
- rEFInd (bizde GRUB var)
- Googlebook AI servislerini taklit eden APK'lar — GBOS denemesi (`localai/`) 2026-10-19'da sahip kararıyla silindi; ayrıntı `docs/AI_MIMARISI.md`

## Sıra önerisi

1. Manifest bağımsızlaştırma (cihaz ağacı artık `aiTRoiD_OS`; diğer fork'lar kademeli)
2. İmzalı güncellemeyi edition + model hash ile genişletme
3. `detect_hardware.sh` + `ai.cfg` kademeleri (A/B/C)
4. Thermal HAL + sensör çözümleri
5. ISA emülasyonu / KernelSU (gerekirse)
6. Lokal AI servisi (tamamen bizim kodumuz)
