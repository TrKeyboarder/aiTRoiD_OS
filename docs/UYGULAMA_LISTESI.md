# aiTRoiD_OS — tam uygulama envanteri (Android + Linux + Sistem)

Kaynak: `İndirilenler/lineage-pc-{gapps,microg}-20261210-0952.iso` sistem imajlarından çıkarılan
APK'lar (microG 123, GAPPS 106; birleşik **135 benzersiz paket**). "Görünür" sütunu, uygulamanın
başlatıcıda kullanıcıya gösterilip gösterilmediğini; A/B/C sütunları mevcut simge stillerini gösterir.

**Simge stilleri:** A = düz gradyan + turkuaz çerçeve (`terminal.webp`), B = metalik koyu + turkuaz
(`settings/viewer/printer.webp`), C = altıgen devre + outline (`logo.webp`, henüz uygulama simgesi yok).

## 1. Android — kullanıcıya görünen uygulamalar

| Görünen ad (önerilen) | Paket | Sürüm | A | B | C | Not |
|---|---|---|:-:|:-:|:-:|---|
| Başlatıcı | `com.android.launcher3` | pc | — | — | ❌ | launcher-apk denemesi yerine sistem servisi |
| Ayarlar | `com.android.settings` | 17 | — | ✅ | ❌ | "aiTRoiD Ayarları" olarak yeniden adlandırılacak |
| Gelişmiş ayarlar | `org.lineageos.lineageparts` | 24 | — | — | ❌ | "aiTRoiD Ayarları" bölümü |
| Kurulum sihirbazı | `org.lineageos.setupwizard` | pc | — | — | ❌ | karşılama ekranı |
| Varsayılan uygulamalar | `org.lineageos.pcpreferredapps` | pc | — | — | ❌ | varsayılan uygulama eşleşmeleri |
| Telefon | `org.lineageos.camelot` | 24 | — | — | ❌ | microG sürümü |
| Kişiler | `com.android.providers.contacts` | 17 | — | — | ❌ | altyapı + seçici |
| Mesajlar | `com.android.mms.service` | 17 | — | — | ❌ | |
| Takvim | `org.lineageos.etar` | 24 | — | — | ❌ | microG; GAPPS'te `com.google.android.calendar` |
| Saat | `com.android.deskclock` | 17 | — | — | ❌ | GAPPS'te Google DeskClock |
| Hesap Makinesi | `com.android.calculator2` | 17 | — | — | ❌ | GAPPS'te Google Calculator |
| Kamera | `org.lineageos.aperture` | 24 | — | — | ❌ | microG; GAPPS'te Google Camera |
| Galeri | `org.lineageos.glimpse` | 24 | — | — | ❌ | microG; GAPPS'te Google Photos |
| Müzik | `org.lineageos.twelve` | 24 | — | — | ❌ | |
| Duvar kağıtları | `org.lineageos.backgrounds` | 24 | — | — | ❌ | kendi duvar kağıtlarımızla değiştirilecek |
| Ses efektleri | `org.lineageos.audiofx` | 24 | — | — | ❌ | |
| Profiller | `org.lineageos.profiles` | 24 | — | — | ❌ | |
| Tarayıcı | `org.chromium.chrome` / `com.android.chrome` | — | — | — | ❌ | microG / GAPPS |
| F-Droid | `org.fdroid.fdroid` | — | — | — | ❌ | sadece microG |
| Play Store | `com.android.vending` | — | — | — | ❌ | sadece GAPPS |
| Google servisleri | `com.google.android.gms`, `com.google.android.gsf` | — | — | — | ❌ | sadece GAPPS |
| TalkBack / TTS | `com.google.android.marvin.talkback`, `com.google.android.tts` | — | — | — | ❌ | sadece GAPPS |
| Google masaüstü araçları | `com.google.android.desktop.camera/texteditor/backpack.client` | — | — | — | ❌ | sadece GAPPS |
| Yedekleme | `com.stevesoltys.seedvault` | — | — | — | ❌ | |
| Kişi yedekleme | `org.calyxos.backup.contacts` | — | — | — | ❌ | |
| Cihaz yapılandırma | `org.protonaosp.deviceconfig` | — | — | — | ❌ | |

## 2. Linux — konteyner / PcWayland üzerinden gelen uygulamalar

Bunlar APK değil; `pc-containerd` içindeki dağıtımlardan `PcWayland` dinamik kısayol olarak yayınlar.
Başlatıcı "Linux" filtresi bunları otomatik listeler; simgeler konteynerden gelir veya temada sağlanır.

| Kategori | Uygulamalar (başlangıç seti) | Simge durumu |
|---|---|---|
| Terminal / geliştirme | bash, zsh, fish, tmux, Vim, Neovim, Emacs, VS Code, Git, Docker, Podman, Python/Jupyter, Node.js | ❌ (A/B/C) |
| Dosya / ofis | Nautilus/Files, Thunar, LibreOffice Writer/Calc/Impress, OnlyOffice, Evince/Okular | ❌ |
| İnternet | Firefox, Chromium, Thunderbird, curl/wget, SSH, Nextcloud | ❌ |
| Grafik / medya | GIMP, Inkscape, Krita, Blender, VLC, mpv, ffmpeg, ImageMagick | ❌ |
| Oyun / iletişim | Steam, Lutris, Discord, Telegram Desktop, Spotify | ❌ |
| Sistem araçları | GNOME Settings, System Monitor, GNOME Disks, GParted, Wireshark | ❌ |

## 3. Sistem — pc.* uygulamaları ve eylemler

| Görünen ad (önerilen) | Paket / kimlik | A | B | C | Eylem |
|---|---|:-:|:-:|:-:|---|
| Dosyalar | `org.lineageos.pcfiles` | — | — | ❌ | `startApp` |
| Terminal / Linux çalışma alanı | `org.lineageos.pcterminal` | ✅ | ❌ | ❌ | `startApp`, USB paylaşımı |
| Linux uygulamaları | `org.lineageos.pcwayland` | — | — | ❌ | dinamik kısayollar |
| Tanılama | `org.lineageos.pcdiagnostics` | — | — | ❌ | `READ_LOGS`, ses testi |
| Görev yöneticisi | `org.lineageos.pctaskmanager` | — | — | ❌ | süreç sonlandırma |
| Ağ yöneticisi | `org.lineageos.pcnetwork` | — | — | ❌ | UID bazlı ağ kontrolü |
| Diskler | `org.lineageos.pcdisks` | — | — | ❌ | bölme/format |
| Yazıcılar ve tarayıcılar | `org.lineageos.pcprint` | — | ✅ | ❌ | yazdırma/tarama |
| Görüntüleyici | `org.lineageos.pcviewer` | — | ✅ | ❌ | varsayılan açıcı |
| Metin düzenleyici | `org.lineageos.pctexteditor` | — | — | ❌ | |
| Pano geçmişi | `org.lineageos.pcclipboard` | — | — | ❌ | |
| Tuş eşleyici | `org.lineageos.pckeymapper` | — | — | ❌ | `INJECT_EVENTS` — Tier 3 |
| Root erişimi | `org.lineageos.pcroot` | — | — | ❌ | `su` — Tier 3 |
| Uzak masaüstü (RDP sunucu) | `org.lineageos.pcremote` | — | — | ❌ | `CAPTURE_AUDIO_OUTPUT` — Tier 3 |
| Telefon bağlantısı | `org.lineageos.capivaconnect` → **aiTRoiD Connect** | — | — | ❌ | KDE Connect |
| Sistem güncellemeleri | `org.lineageos.pcinstaller` | — | — | ❌ | imzalı paket, geri alma |
| Reklam engelleyici | `org.lineageos.pcadblock` | — | — | ❌ | hosts overlay |
| Kilit ekranı / giriş | `org.lineageos.pclogin` | — | — | ❌ | biyometrik — Tier 3 |
| WWAN modem | `org.lineageos.pcmodem` | — | — | ❌ | MBIM/GNSS |
| Cihaz profilleri | `org.lineageos.settingsconfig` | — | — | ❌ | Play Store profili |

### Sistem eylemleri (uygulama değil, capability)

| Eylem | Tier | Simge gerekli |
|---|---|---|
| USB aygıtını Linux'a bağla | 2 | ✅ (terminal) |
| Ses çıkışını test et | 1 | ✅ (settings) |
| Linux çalışma alanını aç | 1 | ✅ (terminal) |
| Güç profili değiştir | 2 | ❌ |
| Termal / fan eğrisi | 2 | ❌ |
| Tablet modu / otomatik döndürme | 2 | ❌ |
| Gece ışığı | 1 | ❌ |
| Ekran kilidi | 3 | ❌ |
| Sızma taraması / log analizi | 0–2 | ❌ (AI) |
| Optimizasyon önerisi + onay | 2 | ❌ (AI) |
| Güncellemeyi uygula / geri al | 3 | ❌ |
| Kapat / yeniden başlat | 3 | ❌ |
| Önceki sistemi aç | 3 | ❌ |

## 4. Altyapı (başlatıcıda gösterilmez)

`com.android.webview`, `com.android.providers.*`, `com.android.shell`, `com.android.systemui`,
`com.android.packageinstaller`, `com.android.documentsui`, `com.android.keychain`,
`com.android.vpndialogs`, `com.android.backupconfirm`, `com.android.dynsystem`,
`com.android.companiondevicemanager`, `com.android.DeviceAsWebcam`, `com.android.printspooler`,
`android.ext.shared`, `org.fdroid.fdroid.privileged`, `com.google.android.trichromelibrary`,
`com.android.appsearch.aiseal.config`, `com.android.modulemetadata`, `com.android.sharedstoragebackup`.

Toplam: **135 benzersiz paket** + dinamik Linux kısayolları + 13 sistem eylemi.
