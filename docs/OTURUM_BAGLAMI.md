# Oturum Bağlamı — Yeni OpenCode Oturumu İçin Devir Belgesi

Bu dosya, eski makinedeki (Acer Aspire E5-573) uzun OpenCode oturumunun
taşınabilir özetidir. **Yeni oturumda yapılacak ilk şey: bu dosyayı ve
`docs/MNN_ENTEGRASYON.md`'yi olduğu gibi oku**, sonra kullanıcıya özetle
nerede kaldığımızı söyle. Bu belgede gizli bilgi (token vb.) yoktur;
sadece konumları yazılıdır.

Son güncelleme: 16 Aralık 2026 (MX kurulumu öncesi). Repo son commit'i:
`441ba08` (Madde 2 ön testi, GAPPS). Ondan önce: `93e26d9` (Madde 1).

GitHub: `https://github.com/TrKeyboarder/aiTRoiD_OS.git`, dal `lineage-24.0`.

---

## 1. Kullanıcı ve çalışma biçimi

- Kullanıcıya **"Musa"** diye hitap ediliyor (büyükbabasının adı; karşılıklı
  şaka olarak yerleşti). Türkçe konuş, sade ve net anlat; teknik jargonu
  gerektiğinde kısaca aç.
- Kullanıcı Qualcomm Developer Program ve AMD AI Developer Program üyesi.
- Sudo parolası bu oturumda ilk zamanlar bilinmiyordu; yeni MX kurulumunda
  kullanıcı kendi parolasını bilecek. Yine de yıkıcı işlemlerde (disk
  biçimlendirme, silme) önce sor.
- Repo'ya yazma yetkisi açık proje kapsamında var; ancak kullanıcı bir işi
  açıkça "araştır, repo'ya dokunma" derse o görevde dokunulmaz.

## 2. Proje: aiTRoiD_OS

Bağımsız bir **Android–Linux hibrit ROM** (LineageOS-PC tabanlı, kendi
markası/bakımı). İki sürüm: `aitroid_gapps` (Google uygulamalı) ve
`aitroid_microg` (microG). İkon/duvar kâğıdı/branding kullanıcı görselleriyle
değiştirildi; başlatıcı kodu `launcher-apk` dalında mevcut.

Ana hedef: cihazda **yerel çalışan AI asistanı** — sistem/Linux loglarını
okuyan, görev öneren, saldırıları fark eden, eylemleri yalnızca
kullanıcı onayıyla (PolicyEngine katmanları) yapan bir sistem katmanı.

## 3. Mimari kararlar (yeniden tartışma)

- **Model:** `Qwen3.5-2B-MNN` instruct (dondurulmuş ağırlıklar) + **RAG**.
  Retraining yok; sistem güncellemesinde RAG verisi yenilenir.
  Eğitilmiş GGUF v1/v3 modelleri yedek/log-şablon modunda tutulur.
  Ayrıntı: `docs/MNN_RAG_KARARI.md`, `ai/MODEL_MANIFEST.template.json`.
- **PolicyEngine katmanları:** Tier 0 salt okuma, Tier 1 zararsız,
  Tier 2 onaylı optimizasyon, Tier 3 biyometrik onaylı kritik işlem.
  Model asla root çalışmaz; ayrıcalıklı işler onaydan geçerek yapılır.
- **Buddy dersi:** Stock telefondaki Buddy (erişilebilirlik + Alpine/proot
  + MCP + Wireless Debugging ile arka plan sanal ekran) bir mimari/UX
  referansıdır, kopyalanacak APK değildir. Bizde aynı yetenekler
  **sistem seviyesinde** kurulacak: ön-etkin erişilebilirlik servisi
  (AiAccess), gerçek PcTerminal konteynerleri, token korumalı MCP broker.
- **Madde sırası:** 1) MCP broker + AiAccess iskeleti ✅, 2) sanal ekran
  arka plan oturumu (ön koşul boot tamam, çekirdek test bekliyor),
  3) konteyner ajan köprüsü.

## 4. Tamamlanan işler (özet)

- MNN 3.6.2 host + statik musl `llm_demo` derlendi; Qwen3.5-2B-MNN VM
  guest'inde koştu (~7,3 tok/s, 3072 MB guest). 2048 MB guest OOM (model RSS ~1,9 GB).
- `ai/broker/mcp_broker.cpp`: token'lı (401), sadece 127.0.0.1 MCP broker —
  host ve VM guest'te doğrulandı (`tools/list`, `get_device_info`,
  `read_logs`, `policy_check`; Tier 3 → `requires_biometric`).
- `ai/access/`: AiAccessService iskeleti (Java+manifest+provisioning notu).
  **Henüz derlenmedi** (SDK yoktu).
- GAPPS ISO ile masaüstü boot açıldı: eksik QEMU GL modülleri tamamlandı,
  `virtio-vga-gl` + egl-headless/SDGL ile `sys.boot_completed=1` kanıtlandı
  (ayrıntılar `docs/MNN_ENTEGRASYON.md`, Madde 2 bölümü).
- GAPPS vs microG boyut farkı çözüldü: GAPPS `system.img` EROFS/LZ4
  (5,14 GB → 2,65 GB), microG ham ext4 (4,89 GB); içerik eksiği yok.
  GAPPS repack yolu: debugfs yok, `mkfs.erofs` ile yeniden derleme.
- Host tarafında eval bulguları: eğitilmiş GGUF'lar şablon dışı sorularda
  sapıtıyor — bu yüzden frozen model + RAG kararı alındı (`docs/EVAL_V1_V3.md`).

## 5. Sıradaki adımlar (öncelik sırasıyla)

1. **AiAccess APK derleme** (Android SDK/build-tools indir) + ilk-boot
   provisioning (`enabled_accessibility_services`) + GAPPS EROFS'a gömme,
   sonra sanal ekran arka plan oturumu testi (Madde 2 çekirdeği).
2. **Soong kuralları:** `external/MNN` için `libMNN`/`libllm`, sonra
   `aitroid-ai-engine`'i `PRODUCT_PACKAGES`'a bağla.
3. **RAG:** BM25 ilk sürüm indeksleme + AiEngineManager yönlendirme
   (log şablon modu, kanıt doğrulama, onay kartı akışı).
4. **Bellek:** Tier B için bağlam/KV kısma; gerekirse Qwen3.5-0.8B-MNN.
5. **Tam ROM derlemesi:** bu makine (3,7 GiB) yetmez; 16 GB+ makine veya
   32 GB bulut builder kirala, BP/sepolicy hatalarını döngüyle düzelt.

## 6. Ortam haritası (eski makine — temiz kurulumda taşınmaz)

Yeni MX kurulumunda aşağıdaki yollar **yoktur**; gerekirse belgelenmiş
yöntemle yeniden kurulurlar. Repo (`aitroid-git`) GitHub'dan çekilir.

| Eski yol | İçerik |
|---|---|
| `~/opencode-work/aitroid-git` | Repo kopyası (GitHub'da güncel) |
| `~/opencode-work/mnn/` | MNN derleme çıktısı, kurulu paket, model kopyaları |
| `~/opencode-work/mnn-models/Qwen3.5-2B-MNN` | Model ağırlıkları (gerekirse yeniden indir) |
| `~/opencode-work/tools/qemu-root` + `qemu-modules` | Çıkarılmış QEMU; **aşağıdaki paket reçetesiyle yeniden kurulur** |
| `~/opencode-work/tools/{e2fs,erofs,sqfs,zig-*}` | debugfs, erofs-utils, squashfs, zig derleyicileri |
| `~/opencode-work/iso-build/` | Deneme ISO'ları (`aitroid-mnn6.iso`), seri loglar, direct kernel/initrd |
| `~/opencode-work/boot_test.py`, `boot_gl_adb.py`, `boot_madde2.py`, `repack_initrd.py` | VM test sürücüleri (mantıkları aşağıda) |

`~/İndirilenler` içinde korunacaklar (yeni kurulumda yeniden indirilebilir):

- `lineage-pc-gapps-20261205-1908.iso` (2,66 GB system.img, EROFS)
- `lineage-pc-microg-20261210-0952.iso` (4,89 GB system.img, ext4)
- `MX-25.3_Xfce_x64.iso` (2,93 GB; SHA-256 `25b5ce20…ed9fbf9`)
- `MX-RT-Kernel-Donanim-Yapilandirma.md` (RAWS için RT kernel reçetesi)
- `Smart-WTV-MediaCenterDroid-X86.iso` (32-bit LineageOS 14.1; eski ThinkPad için uygun)

## 7. VM test reçetesi (GAPPS masaüstü boot — yeniden kurulum için)

Eksik olan paketler bunlardı (MX/Debian'da `sudo apt install` ile gelirler):

```sh
sudo apt install qemu-system-x86 qemu-system-gui qemu-system-modules-opengl \
                 libva2 libva-drm2 libpulse0
```

Çalışan boot biçimi (direct kernel boot, GRUB'suz):

- Cihaz: `virtio-vga-gl,xres=1280,yres=800`, `-display egl-headless`
  (görsel kanıt için `-display sdl,gl=on` + `adb screencap`;
  QEMU `screendump` GL scanout'ta "no surface" veriyor)
- Parametreler: `androidboot.hardware=pc androidboot.selinux=permissive
  firmware_class.path=/vendor/firmware console=ttyS0,115200 console=tty0
  pc.src=lineage pc.live=1 pc.id=live androidboot.pc.adb=1`
- `sys.boot_completed=1` seri logda ~176. saniyede görülür; adb onayı
  (`127.0.0.1:5555` hostfwd) ekrandan tıklanır.
- GL'siz `virtio-gpu-pci` SurfaceFlinger'ı düşürür — kullanma.

## 8. Kimlik bilgileri (içerik yok, sadece konum)

- GitHub token: `~/.config/opencode/github_token` (mode 600) — **bu dosyaya/asla sohbete yazma**.
- Git HTTPS kimlik yardımcısı betiği: `~/opencode-work/git-credential-opencode.sh`
  (MX kurulumunda sistemde `git` zaten var; betik yeniden oluşturulabilir).
- SSH anahtarı: `~/.ssh/opencode_aitroid_ed25519`
  (parmak izi `SHA256:HOxP83sK7gsk4ALg+M1MAMjFEBsI3GCu4t6qvijtq6I`).
- OpenCode oturum durumu: `~/.local/share/opencode/opencode.db`
  (+ `~/.config/opencode/`). Temiz kurulumda geri yüklenirse sohbet geçmişi
  ve ayarlar taşınır; taşınmazsa bu belge yeterli bağlamı sağlar.
- Yedek arşiv: `~/İndirilenler/opencode-oturum-yedek.tar.gz`
  (config + share; **içinde github_token vardır, kimseyle paylaşma**).

## 9. Temiz kurulum kurtarma adımları

1. MX 25.3 Xfce kur (belge: `MX-RT-Kernel-Donanim-Yapilandirma.md` — önce
   snapshot, sonra RT kernel adımları).
2. OpenCode'u kur (masaüstü veya CLI kurulum betiği), ilk açılıştan sonra
   kapatıp arşivi aç: `tar -xzf ~/İndirilenler/opencode-oturum-yedek.tar.gz -C ~/`
   (varsa üzerine yazma uyarısına dikkat; önce yedeğin içeriğini listele).
3. Repoyu çek: `git clone https://github.com/TrKeyboarder/aiTRoiD_OS.git`
   ve bu belgeyi oku, kullanıcıya "kaldığımız yerden devam" özeti ver.
4. Gerekli araçları belgelerdeki reçeteyle kur (QEMU GL modülleri, e2fsprogs,
   erofs-utils, squashfs-tools, zig/mnn gerektiğinde).

## 10. Hatırlanması gereken kullanıcı tercihleri

- Hafif, hızlı, performans odaklı sistem; görsel şölen istemiyor.
- Debian/Ubuntu komut düzeninden şaşmama (Arch/Fedora öğrenme süreci yok).
- LibreOffice gibi gerekli olmayan uygulamaları istemiyor; başlangıçta
  seçebileceği uygulama kurulumunu seviyor (MX Package Installer tarzı).
- Ana projesi RealTime Arranger WorkStation: kernel'de ilk öncelik
  **low/zero latency (PREEMPT_RT)**, performans ikincil.
- Wayland: hafif pencere yöneticisi (labwc/Sway) yeterli; masaüstü şöleni yok.
