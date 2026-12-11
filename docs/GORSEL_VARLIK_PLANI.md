# aiTRoiD_OS — görsel varlık planı (Launcher + Tema + Boot + Simge)

Bu belge, yeni başlatıcı ve temanın ihtiyaç duyduğu **tüm görsel varlıkları** tanımlar.
Mevcut dosyalar `docs/branding/` altındadır; eksikler üretilecek veya fork'lardan alınacaktır.
Makine okunabilir karşılığı: `docs/launcher-assets.json`.

## 0. Tasarım belirteçleri (önce bunlar sabitlenmeli)

| Token | Öneri |
|---|---|
| Birincil renk | Turkuaz / cyan (`#00D3C7` – `#7DFAFA`) |
| İkincil | Koyu lacivert / grafit (`#131A1D`, `#203237`) |
| Vurgu | Hex devre deseni, ince çizgi, hafif glow |
| Yarıçap | Küçük 8px, kart 16px, simge 22–28px (adaptive) |
| Yükseklik | 0/1/2/3 gölge katmanı; cam efekti (blur) opsiyonel |
| Tipografi | System UI / Roboto; Türkçe karakterler + italik yok |
| Hareket | 120–240 ms easy-out; `reduce motion` desteği zorunlu |
| Tema çeşitleri | Koyu (varsayılan), Açık, Yüksek kontrast, Düşük hareket |

## 1. Marka varlıkları

| Varlık | Format | Varyant | Durum |
|---|---|---|---|
| Wordmark (logo) | SVG, PNG, WebP (alpha) | açık zemin, koyu zemin, mono | WebP var; SVG + mono **eksik** |
| Hex devre ikonu | SVG, PNG 512 | tek renk, gradyan | **eksik** (logo içinde var, ayrı dosya yok) |
| Favicon / tab icon | PNG 32, 48, ICO | — | **eksik** |
| Uygulama simgesi (adaptive) | PNG fore/back/mono 108+192 | A/B/C stilleri | **eksik** |
| Resmi splash markası | PNG/WebP 1200x400 | koyu/açık | logo.webp var |
| Brand pattern (desen) | PNG/SVG tile 256 | opak/şeffaf | **eksik** |

## 2. Duvar kağıtları

| Varlık | Format | Çözünürlük | Durum |
|---|---|---|---|
| Koyu masaüstü | WebP/PNG | 1440x900, 1920x1080, 2560x1440 | 1440x900 var |
| Açık masaüstü | WebP/PNG | aynı | 1440x900 var |
| Kilit ekranı | WebP | 1080x1920 + 1440x900 | **eksik** |
| Gün/gece çifti | WebP | aynı | **eksik** (var olan iki ayrı görsel) |
| Canlı duvar kağıdı | MP4/WebM loop, 8–12 sn | 1920x1080 | **eksik** |
| Ambient / AI duvar kağıdı | WebP statik +anim | 1920x1080 | **eksik** |
| GRUB arka planı | PNG | 1920x1080 | aiTRoiD logosuyla üretildi |

## 3. Başlatıcı ekranları ve durumlar

Her ekran için **koyu/açık** ve **boş/dolu** varyantları gerekir.

| Ekran / durum | Açıklama | Format | Durum |
|---|---|---|---|
| Açılış (splash) | logo + ilerleme çubuğu | PNG/WebP + Lottie | **eksik** |
| Yükleme (loading) | dönen hex/halka | GIF/Lottie | **eksik** |
| Ana ekran / masaüstü | duvar kağıdı + widget alanı | PNG mockup | **eksik** |
| Uygulama çekmecesi | ızgara, A→Z, arama üstte | PNG | **eksik** |
| Arama paneli | odaklı durum, imleç | PNG | **eksik** |
| Filtre çipleri | Tümü / Android / Linux / Sistem / Sabitlenenler | PNG + 9-patch | **eksik** |
| Sonuç satırı | simge + başlık + hedef + ok | PNG/9-patch | **eksik** |
| Boş durum | "Eşleşen uygulama bulunamadı" | PNG/SVG | **eksik** |
| Sabitlenenler | yıldız/pin rozeti | PNG | **eksik** |
| Uzun basma menüsü | sabitle, kaldır, bilgi | PNG/9-patch | **eksik** |
| Görev çubuğu / dock | kapalı/açık, simge + metin | PNG + 9-patch | **eksik** |
| Bildirim gölgesi | kart, başlık, aksiyon | 9-patch | **eksik** |
| Hızlı ayarlar | kiremitler (Wi-Fi, BT, güç, gece, tablet) | PNG vektör | **eksik** |
| Genel bakış / son uygulamalar | kart + kapat | PNG | **eksik** |
| AI paneli | asistan balonu + öneri kartı | PNG/Lottie | **eksik** |
| Onay diyaloğu | uyarı + Tier rozeti + butonlar | 9-patch | **eksik** |
| Kapanış / çıkış | "kapatılıyor" ekranı | GIF/Lottie | **eksik** |

## 4. Simge sistemi (üç stil × durumlar)

Stiller: **A** düz gradyan + turkuaz çerçeve, **B** metalik koyu + turkuaz, **C** altıgen devre + outline.

| Öğe | Şart |
|---|---|
| Adaptive katmanlar | `foreground`, `background`, `monochrome` (Android 13+ themed icon) |
| Kaynak boyut | 108×108 (foreground/background), 192×192 (xxxhdpi) |
| Yoğunluklar | mdpi 48, hdpi 72, xhdpi 96, xxhdpi 144, xxxhdpi 192 |
| Vektör | SVG → vector drawable (tercih), WebP/raster yedek |
| Durumlar | normal, seçili, basılı, devre dışı, bildirim noktası, rozet |
| Şekiller | daire, yuvarlak kare, altıgen (C stili) |
| İsimlendirme | `ic_<app>_<style>_<state>_<density>.<ext>` |

**Eksik simge sayısı:** A için 13, B için 14, C için tüm uygulama simgeleri
(bkz. `docs/UYGULAMA_LISTESI.md`).

## 5. Animasyonlar / hareketli varlıklar

| Varlık | Format | Süre | Döngü | Durum |
|---|---|---|---|---|
| Açılış animasyonu | GIF + MP4 + Lottie | 2–3 sn | 1 | **eksik** |
| Uygulama açılışı | Lottie | 180 ms | 1 | **eksik** |
| Uygulama kapanışı | Lottie | 160 ms | 1 | **eksik** |
| Filtre geçişi | Lottie | 200 ms | 1 | **eksik** |
| Arama odağı / imleç | Lottie | 120 ms | 1 | **eksik** |
| Dock açılış | Lottie | 220 ms | 1 | **eksik** |
| Bildirim kayması | Lottie | 200 ms | 1 | **eksik** |
| AI "düşünüyor" orb | Lottie/GIF | 1,2 sn | ∞ | **eksik** |
| Log taraması / sızma avı | Lottie | 2 sn | ∞ | **eksik** |
| İzin isteği (Tier rozeti nabzı) | Lottie | 1 sn | ∞ | **eksik** |
| Başarı / onay | Lottie | 600 ms | 1 | **eksik** |
| Hata / red | Lottie | 600 ms | 1 | **eksik** |
| Güncelleme kurulumu | Lottie + ilerleme | — | — | **eksik** |
| Geri alma (rollback) | Lottie | 1,5 sn | 1 | **eksik** |
| Tablet modu geçişi | Lottie | 300 ms | 1 | **eksik** |
| Kapatma / yeniden başlatma | GIF/MP4 | 2 sn | 1 | **eksik** |

Not: GIF yer mümkün olduğunda **Lottie JSON** tercih et (küçük, çözünürlük bağımsız, renk token'larıyla tema uyumlu).

## 6. Boot / GRUB / menü

| Varlık | Format | Durum |
|---|---|---|
| GRUB arka planı (1920x1080) | PNG | aiTRoiD logosuyla var |
| Menü giriş simgeleri (aitroid/os/windows/settings) | PNG 32/48 | `lineage` adı korundu, içerik aiTRoiD |
| Seçim/highlight dilimleri | PNG 9-patch | var (renk token'ları güncellenecek) |
| pf2 fontlar | PF2 | var |
| MOK kayıt ekranı görseli | PNG | **eksik** |
| Boot ilerleme çubuğu / spinner | GIF/Lottie/PNG | **eksik** |
| Disk şifreleme istemi | PNG | **eksik** |
| Panic ekranı | PNG + metin | aiTRoiD olarak güncellendi |
| Düşük pil / thermal uyarısı | PNG | **eksik** |

## 7. AI görsel dili

| Varlık | Format | Durum |
|---|---|---|
| Asistan orb (kimlik) | SVG + Lottie | **eksik** |
| Ses dalga formu (voice) | Lottie | **eksik** |
| Kalkan / koruma rozeti | SVG | **eksik** |
| Log akışı görselleştirmesi | Lottie/PNG | **eksik** |
| Anomali uyarı kartı | PNG | **eksik** |
| Tier 0–3 rozetleri | SVG/PNG | **eksik** |
| Model durumu (çevrimiçi/çevrimdışı) | PNG | **eksik** |
| Yetki çağrısı ikonları capability bazında | SVG seti | **eksik** |

## 8. Tema paketi

- `colors.xml` / `styles.xml` / `themes.xml` karşılıkları (koyu, açık, yüksek kontrast)
- `ic_launcher_foreground/background/monochrome` (A/B/C)
- Duvar kağıdı çiftleri + canlı duvar kağıdı
- Font dosyaları (Roboto/System UI + Türkçe glyph)
- 9-patch panel/kart/divider seti
- Glow/shadow desenleri
- Densite klasörleri: `drawable-mdpi … xxxhdpi`, `values-night`, `values-tr`

## 9. Belgelendirme görselleri

| Varlık | Format | Durum |
|---|---|---|
| README hero | WebP 1200x600 | var (logo + duvar kağıtları) |
| Özellik kartları (3–6 adet) | WebP | **eksik** |
| Karşılaştırma (eski/yeni) | WebP | **eksik** |
| Cihaz mockup'ı | PNG | **eksik** |
| Demo video | MP4/WebM, 1080p, 30–60 sn | **eksik** |
| Demo GIF | GIF, 800px, 8–12 sn | **eksik** |
| Ekran görüntüleri (koyu/açık) | WebP | kaldırıldı, yeniden çekilecek |

## 10. Format / teknik kontrol listesi

- [ ] WebP (alpha, lossless/logo; lossy/foto), PNG (alpha), SVG (vektör), AVIF (yedek)
- [ ] GIF / APNG / Lottie JSON / MP4 / WebM (animasyon)
- [ ] 9-patch (`.9.png`) — panel, kart, toast, bildirim
- [ ] Adaptive icon katmanları + monochrome
- [ ] Koyu/açık/yüksek kontrast/reduce-motion varyantları
- [ ] tr/en yerelleştirilmiş metin içeren görseller
- [ ] Renk token'larıyla eşleşen glow/ton
- [ ] Tüm dosyalar için kaynak (SVG/AI) + türev (PNG/WebP) çifti
- [ ] Boyut/dosya adı convention: `aitroid_<group>_<name>_<variant>_<density>.<ext>`
- [ ] Lisans/atıf: üretilen görseller.aiTRoiD; türevler kaynak belirtilir

## 11. Öncelik sırası

1. Adaptive uygulama simgesi (A/B/C) + monochrome
2. Launcher ekranları (splash, home, drawer, search, dock, AI panel)
3. Animasyonlar (açılış, AI düşünüyor, onay, hata)
4. Kilit ekranı + gece duvar kağıdı
5. Boot/MOK/şifreleme görselleri
6. Demo video + README kartları
