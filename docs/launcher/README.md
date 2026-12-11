# aiTRoiD Launcher (başarısız deneme — arşiv)

> Bu dizin, `launcher-apk` dalındaki bağımsız HOME uygulamasının tasarım notlarıdır. Proje kararıyla
> AI bir launcher olarak değil, sistem servisi olarak entegre edilecektir. Bkz.
> [`docs/AI_MIMARISI.md`](../AI_MIMARISI.md). Aşağıdaki metin referans için korunmuştur.

İlk tasarım, mevcut Launcher3 PC dalının Linux uygulamalarını keşfetme, sabitleme ve çalışma alanı davranışları üzerine kurulur. Özgün yüzeyler Başlat paneli, görev çubuğu ve masaüstü bağlam menüsüdür.

## Önizleme

Bu dizindeki `index.html` dosyasını yerel bir tarayıcıda aç. Üstteki arama alanına **USB** yaz ve **Enter** tuşuyla sonucu seç. Filtre düğmeleri Android uygulamalarını, Linux girişlerini ve sistem işlemlerini gösterir. **Esc** menüyü kapatır. Önizlemenin çevrimdışı açılması için `docs/branding` dizinini de indir.

## ROM bağlantıları

| Başlat sonucu | Hedef |
| --- | --- |
| USB aygıtını Linux’a bağla | PcTerminal USB aygıtları sayfası |
| Linux çalışma alanını aç | PcTerminal konteyner seçimi veya ilk dağıtım kurulumu |
| Ses çıkışını test et | PcDiagnostics Ses bölümü |

ROM sürümünde Launcher3 araması uygulama sonuçlarına bu üç eylemi ekler. Her hedef için kullanıcı oturumunda çalışabilen bir uygulama giriş noktası doğrulanır. PcWayland uygulamalarının mevcut dinamik kısayolları Linux filtresini besler.

İlk cihaz testi, Meta → USB → Enter akışının gerçek USB paylaşım ekranını açmasıdır. İkinci test, Linux uygulamalarının aranıp açılabilmesi ve görev çubuğuna sabitlenebilmesidir. Qwen entegrasyonu geldiğinde aynı giriş, görev durumunu ve doğrulanmış sonucu gösterecektir.
