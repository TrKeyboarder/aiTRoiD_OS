# Güncelleme ve imza

Kurulu bir aiTRoiD_OS, **System updates** uygulamasıyla tek bir paket dosyası seçilerek güncellenir.
Paket bir ustar arşividir ve şu sırayla üç bölüm içerir: `manifest.json`, `manifest.sig`,
`manifest.json` içinde listelenen dosyalar.

## İmza ve doğrulama

- `manifest.sig`, `manifest.json`'un **RSA-SHA256 (PKCS#1 v1.5)** imzasıdır.
- Doğrulama, her kurulumun ESP'sinde bulunan builder sertifikasıyla yapılır:
  `EFI/LineageOS/ENROLL_THIS_KEY_IN_MOKMANAGER.der`. Başka bir anahtarla imzalanan paket reddedilir.
- Her dosya için `size` ve `sha256` zorunludur; sistem img'si için ayrıca açılmış hâlin
  `image_size` / `image_sha256` değeri bulunur.

## Sürüm alanları

| Alan | Anlamı |
|---|---|
| `type` | `update` (tüm sistem + kernel + initrd) veya `patch` (bir build'e özel overlay) |
| `flavor` | `gapps` veya `microg` — çapraz sürüm güncellemesi `wrong_flavor` ile reddedilir |
| `build` | Yeni sistemin `ro.system.build.date.utc` değeri; patch için hedef build |
| `files` | Dosya adı, rolü, boyutu ve sha256'sı |

Yeni bir update, kurulu patch'leri kaldırır (düzeltmeler yeni tabanda zaten vardır).

## Geri alma

Yeni sistem iki açılış üst üste tamamlanamazsa GRUB önceki sistemi kendiliğinden açar ve uygulama
"tekrar dene / koru" seçeneklerini sunar. aiTRoiD'da bu davranış **üç denemeye** çıkarılacak ve
model dosyası dahil tüm paketi kapsayacaktır (GBOS'tan alınan iyileştirme).

## AI modeli

Model dosyası da aynı imzanın kapsamına girer ve manifest'e şu alanlarla eklenir:

```json
{
  "name": "qwen3.5-0.8b-q4_k_m.gguf",
  "role": "ai_model",
  "size": 556000000,
  "sha256": "...",
  "edition": "microg",
  "tier": "B",
  "context": 2048
}
```

Model `/vendor/aitroid/models/` altına kurulur; `ai/ai.cfg` içindeki `AI_MODEL` değeri manifest ile
doğrulanır. Şablon: [`ai/MODEL_MANIFEST.template.json`](../ai/MODEL_MANIFEST.template.json).

## Protokol

Uygulama ile `pc-installd` arasındaki hat protocol'ü, dosya tanıtıcıları `SCM_RIGHTS` ile iletilerek
aynı `sendmsg` içinde gönderilir. Komutlar: `PACKAGE_INFO`, `APPLY_PACKAGE`, `PATCHES`,
`REMOVE_PATCH`. Hatalar `ERR` satırıyla döner: `not_installed`, `bad_package`, `bad_signature`,
`no_certificate`, `wrong_flavor`, `wrong_base`, `no_room`, `io`.

Ayrıntılı uygulama ayrıntıları upstream kaynak koddadır; bu belge yalnızca aiTRoiD'a özel sözleşmeyi
ve kararları tutar.
