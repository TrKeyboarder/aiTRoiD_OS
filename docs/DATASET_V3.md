# Dataset v3 — sistem bilgisi katmanı

v1/v2 veri seti log-gardiyanı şablonuna yatkındı: 5.148 örneğin 4.690'ı
"Tarı / Kanıt / Risk / Öneri / Onay" kalıbındaydı. Oysa aiTRoiD_OS hibrit bir
sistemdir; modelin ayrıca **sistemin kendisini** — uygulamaları, konteyner ve
PcWayland akışını, HAL'leri, kurulum/güncelleme düzenini — bilmesi gerekir.

## v3 içeriği (5.408 SFT örneği)

| Blok | Sayı |
|---|---:|
| v2'nin tamamı (loglar + kimlik + genel + abstention) | 5.148 |
| Sistem bilgisi (52 benzersiz soru × 5 tekrar) | 260 |
| **Toplam** | **5.408** |

Sistem bilgisi blokları:

- **Pc uygulamaları** (19): Files, Terminal, Wayland, Print, Disks, Network,
  Diagnostics, TaskManager, Viewer, TextEditor, Clipboard, KeyMapper, Root,
  Remote, Installer, AdBlock, Login, Clocks, aiTRoiD Connect
- **Mimari** (15): pc-init, kurulum düzeni, HSUM, pc-containerd, PcWayland
  pencereleri, X11 paketi, Power HAL, sensörler, ses, modem/GNSS, kamera,
  Codec2, Secure Boot, veri şifreleme
- **Hibrit iş akışları** (18): dağıtım kurma, Linux uygulaması bulma, USB
  paylaşımı, ağ paylaşımı, yazıcı ekleme, ses testi, güç profili, root açma
  uyarısı, güncelleme, önceki sisteme dönüş, telefon bağlama, konteyner
  depolama, tablet modu, gece ışığı, fan, hotspot, Linux'ta ses/kamera sorunları

DPO v3: 4.723 çift (riskli işlemlerde "önce uyar + onay iste" tercihleri eklendi).

## Eğitim

Aynı Kaggle tarifi: `aitroid-unsloth-sft-chatml-v3.zip` dataset olarak eklenir,
içindeki `train_chatml.jsonl` otomatik bulunur. `LIMIT = 0` ile koşulur
(~676 adım). Veri repoya girmez; üretim betiği çalışma alanında
`dataset/build_dataset_v3.py` olarak tutulur.
