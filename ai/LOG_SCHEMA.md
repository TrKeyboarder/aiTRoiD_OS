# Maskelenmiş olay şeması (JSONL)

`PcLogCollector` tüm kaynakları bu şemaya indirger. Ham log asla modele verilmez.

```json
{
  "boot": "boot-3",
  "src": "logcat|kernel|bootlog|container",
  "ts": "12-10 23:02:51.163",
  "pid": "883",
  "tid": "883",
  "level": "V|D|I|W|E|F",
  "tag": "auditd",
  "cat": "security|package|network|audio|display|power|camera|sensor|storage|crash|app|boot|other",
  "sev": "info|warn|error",
  "redacted": true,
  "text": "avc: denied { search } for comm=... scontext=<REDACTED> ..."
}
```

Kaynaklar:
- **Android:** `liblog`/logcat, `dumpsys`, tombstone, `dropbox`
- **Kernel:** `kmsg`, `pc-bootlog` (`boot-N/kernel.txt`)
- **Linux:** `pc-containerd` konteyner `journal`/`syslog`, `dmesg`, audit
- **Kurulum:** `boot-N/install`, `stage0-dmesg.txt` (GBOS'tan alınan düzen)

Saklama: `/data/aitroid/events.jsonl`, döner halka, üst sınır `LOG_RING_MB` (varsayılan 200).
Maskeleme: MAC, IP, e-posta, UUID, 24+ haneli ID, telefon/seri, `token/password/secret=` değerleri.
Her kaynak için kullanıcı açık izni gerekir; izinler `ro.aitroid.log_sources` ile görünür.
