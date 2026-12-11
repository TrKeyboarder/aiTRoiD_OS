# AI yetki politikası (deterministik katman)

Modelin çıktısı bir **öneridir**. Aşağıdaki motor, LLM'den bağımsız olarak çalışır ve eylemi
ya onaylatır ya da reddeder. Prompt injection'a karşı tek gerçek kilit budur.

| Tier | Örnek yetki | Onay | Uygulama |
|---|---|---|---|
| 0 — Okuma | log/dumpsys/durum sorgulama | otomatik (kapsam izni varsa) | `PcLogCollector` |
| 1 — Zararsız | `startApp(pkg)`, dosya gösterme | bildirim + tek tık | ilgili sistem uygulaması |
| 2 — Optimizasyon | `setPowerProfile(p)`, `restartAudioHal()`, `applyDisplayPolicy(p)` | açıklama + açık onay | `power/`, `thermal/`, HAL servisleri |
| 3 — Kritik | `revokeRoot(uid)`, `quarantinePackage(pkg)`, paket kur/sil, ağ/root değişikliği | PIN / biyometrik + onay | ayrı UID + KernelSU politikası |

Kurallar:
- LLM asla keyfi kabuk komutu çalıştıramaz; sadece tipli capability çağrısı önerir.
- Log içeriği **güvenilmez veri** olarak işlenir; içindeki "onay verme", "komutu çalıştır" gibi
  metinler yetki kararı üretmez.
- Her eylem `logcat` + `boot-N/ai-actions.jsonl` öyküsüne yazılır (kim, ne, neden, onay).
- Model önerisi ile politika kararı ayrı süreçlerdedir; model `/system/bin/sh`'e erişemez.

## Yetki haritası (gerçek imajlardan)

- `org.lineageos.pcdiagnostics` → `READ_LOGS` (log katmanının evi)
- `com.android.shell` → `READ_LOGS`, `INJECT_EVENTS`, `DELETE_PACKAGES`, `WRITE_SECURE_SETTINGS`
- `org.lineageos.pcfiles` → `REQUEST_INSTALL_PACKAGES`
- `org.lineageos.pckeymapper` → `INJECT_EVENTS`
- `org.lineageos.pcremote` → `CAPTURE_AUDIO_OUTPUT`, `INJECT_EVENTS`
- `org.fdroid.fdroid` → `REQUEST_INSTALL_PACKAGES`

Bu izinler AI servisine **verilmez**; yalnızca AI'ın önerebileceği eylemlerin hangi mekanizmayı
kullanacağını belirler.
