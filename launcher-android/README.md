# aiTRoiD Launcher

Bağımsız Android HOME uygulaması. Android 11 ve üzeri. LineageOS 24 x86-64 hedefinde donanım testi bekliyor.

- Kurduktan sonra uygulamayı aç ve **Varsayılan başlatıcı olarak seç** düğmesine bas.
- Arama, Android uygulamalarını ve sabit sistem girişlerini gösterir. PcWayland Linux kısayolları HOME rolü verildiğinde ve PcWayland bunları yayınladığında görünür.
- Kısayolu sabitlemek veya kaldırmak için uzun bas. Sabitlenenler uygulama tercihinde tutulur.
- USB ve ses girişleri PcTerminal ve PcDiagnostics uygulamalarını açar. İlgili alt sayfalar uygulamanın içinden seçilir.
- Eski başlatıcıya dönmek için Android'in Varsayılan uygulamalar ayarından Ana ekran uygulamasını değiştir.

## Test APK’sini derleme

Android SDK Platform 35, Build Tools 35.0.0, JDK ve zip gerekir. Bulunduğun sistemde JDK yerine JRE ve Eclipse ECJ kullanıyorsan ECJ jar dosyasının mutlak yolunu `AITROID_ECJ_JAR` ile ver.

```bash
ANDROID_HOME=/path/to/android-sdk bash launcher-android/build.sh
```

Varsayılan çıktı `launcher-android/build/aiTRoiD_Launcher.apk`. Betik yerel bir test anahtarı oluşturur. Bir önceki test APK’sinin üzerine kurulum için aynı anahtarı kullan. Yayın anahtarını bu betiğin test anahtarından ayrı yönet.

## İlk LineageOS kontrolü

1. APK’yi kur ve ana ekran uygulaması olarak seç.
2. Android uygulaması aç. Bir girdiyi sabitle ve yeniden başlatıp kontrol et.
3. PcTerminal’den bir Linux ortamı ve grafik uygulaması kur. Linux filtresinden uygulamayı bulup aç.
4. USB ve Ses girişlerinin doğru uygulamaları açtığını doğrula.
5. Ayarlar’dan önceki Launcher’a geri dönmeyi doğrula.
