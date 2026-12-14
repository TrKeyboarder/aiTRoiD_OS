# AiAccess — ön-etkin erişilebilirlik köprüsü

Buddy-benzeri asistanın ekran okuma/temas yeteneklerinin sistem seviyesindeki karşılığı.
Stock telefonda kullanıcı Ayarlar'da erişilebilirliği tek tek açmak zorunda; bu ROM'da
servis **ilk açılışta hazır etkin** gelir (kullanıcı isterse Ayarlar > Erişilebilirlik'ten kapatır).

## Ön-etkinleştirme (provisioning)

İlk açılış provisioning'i (PcLogin ilk kurulum akışı ya da SettingsProvider varsayılanları)
şu güvenli ayarları yazar:

```text
enabled_accessibility_services = org.lineageos.aitroidai/.AiAccessService
accessibility_enabled = 1
```

Not: `settings put secure ...` yazımı ilk kullanıcı (user 0) için provisioning servisi
tarafından, `WRITE_SECURE_SETTINGS` yetkisiyle yapılır.

## Güvenlik

- Servis `BIND_ACCESSIBILITY_SERVICE` izniyle korunur; yalnızca platform imzalı bu uygulama sunar.
- Ekran metni komut değil içerik sayılır; eylemler AiEngine MCP broker'ından ve
  PolicyEngine (ai/POLICY.md) üzerinden geçer. Servis tek başına hiçbir UI eylemini kendi başına yapmaz.
- Kullanıcı servisi kapattığında asistan ekran araçlarını kaybeder; log/RAG görevleri çalışmaya devam eder.

## Durum

İskelet kod bu dizindedir (bu geceki VM testinde Android tarafı değil, aynı protokolü
konuşan native broker doğrulandı; bkz. `ai/broker/mcp_broker.cpp` ve docs/MNN_ENTEGRASYON.md).
Uygulamanın ilk gerçek derleme doğrulaması tam ROM derlemesinde yapılacak.
