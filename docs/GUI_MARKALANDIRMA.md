# GUI ve marka temizliği

Bu repoda kullanıcıya görünen upstream izleri temizlendi: README, ekran görüntüleri, bootlog
maskotu (kapybara), GRUB teması arka planı, açılış hatası ekranı, kurulum klasörü adı, ISO birim
etiketi, Secure Boot yardım metinleri ve kernel sürüm kimliği artık **aiTRoiD_OS**.

## Bu repoda değiştirilenler

| Öğe | Önce | Sonra |
|---|---|---|
| `bootlog/logo.png`, `bootlog/prepare/art.png` | CapivaOS kapybara maskotu | aiTRoiD logosu (`docs/branding/logo.webp`'den üretildi) |
| `initrd/pc_init.c` | `lineage`, `lineage-pc-logs`, `LineageOS/userdata.img` | `aitroid`, `aitroid-logs`, `aiTRoiD_OS/userdata.img` |
| `iso/build_iso.py` | birim etiketi `LINEAGE_PC` | `AITROID_PC` |
| `secureboot/secureboot.py` | "LineageOS for PCs: Secure Boot", upstream repo bağlantısı | aiTRoiD_OS, kendi repo bağlantısı |
| `kernel/pc.config` | `CONFIG_LOCALVERSION="-lineage-pc"` | `"-aitroid-pc"` |
| `kernel/patches/0007-*` | "LineageOS for PCs" panic ekranı | "aiTRoiD_OS" panic ekranı, dosya adı da değişti |
| Ürün dosyaları | doğrudan `lineage_pc_x86_64.mk` | `aitroid_base.mk` üzerinden |

## Korunan teknik referanslar (kopya değil, bağımlılık)

- `local_manifest.xml` içindeki `mateusseiboth` fork'ları henüz derived oldukları için gereklidir;
  kendi fork'larımıza geçtikçe `aitroid` remote'una alınır.
- `org.lineageos.*` paket adları, `lineage-24.0` dal adı, `EFI/LineageOS` ESP dizini ve
  `Copyright (C) The LineageOS Project` başlıkları **teknik/atıf kaydıdır**; değiştirilirse derleme
  ve bağımlılıklar bozulur, lisans atfı da yanlış olur.

## Hâlâ harici depolarda bulunan GUI markaları

Bunlar bu repoda değil, manifest ile çekilen uygulama/framework fork'larındadır. Tam markalaşma için
ilgili fork'ları alıp metin/simge kaynaklarını değiştirmek gerekir:

| Paket / bileşen | Görünen ad | Yapılacak |
|---|---|---|
| `org.lineageos.capivaconnect` | **CapivaConnect** | kendi fork'unu al → "aiTRoiD Connect" + yeni simge |
| `packages/apps/Settings` (pc dalı) | **LineageOS** ayarlar başlıkları | fork overlay / string kaynakları |
| `org.lineageos.lineageparts` | **Lineage Parts** | "aiTRoiD Ayarları" + simge |
| `packages/apps/Launcher3` (pc dalı) | launcher markası | fork → aiTRoiD arama/uygulama çekmecesi |
| `org.lineageos.pcinstaller` | System updates / installer | "aiTRoiD Güncelleyici" + simge |
| `org.lineageos.setupwizard` | karşılama ekranı | aiTRoiD karşılama + logo |
| `org.lineageos.pcdiagnostics` | Diagnostics | "aiTRoiD Tanılama" + simge |
| `org.lineageos.pcfiles`, `pcterminal`, `pcnetwork`, `pcdisks`, `pcprint`, `pcroot`, `pcremote`, `pckeymapper`, `pctaskmanager`, `pcviewer`, `pctexteditor`, `pcclocks`, `pclogin`, `pcwayland`, `pcclipboard`, `pcadblock` | Pc* uygulamaları | simge setiyle eşleştir, görünen adları "aiTRoiD ..." yap |

Bu tablo, simge eksiklerini de kapsar: her uygulamanın **üç stil** için ayrı simgesi olmalı
(bkz. sonraki envanter).
