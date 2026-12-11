# Colab eğitimi

1. Notebook'u şu bağlantıyla aç: https://colab.research.google.com/github/TrKeyboarder/aiTRoiD_OS/blob/lineage-24.0/tools/colab/aitroid_full_sft_dpo.ipynb
2. **Runtime → Change runtime type → T4 GPU** seç.
3. İlk hücreler kurulumu yapar. Veri yükleme hücresinde şu iki dosyayı yükle:
   - `/home/trkeyboarder/opencode-work/dataset/train_sft.jsonl`
   - `/home/trkeyboarder/opencode-work/dataset/train_dpo.jsonl`
   (Dosyaları kendi makinenden seçerek yükle; repoya konmaz, mahrem log kayıtları maskelenmiş olsa da yayımlanmaz.)
4. İlk denemede `LIMIT = 200` yapıp tüm hücreleri çalıştır; sonra `LIMIT = 0` ile tam eğitimi başlat.
5. Sonuç: `aitroid-q4_k_m.gguf` → `/vendor/aitroid/models/` + imzalı manifest'e sha256.

Yöntem: Full SFT + DPO (LoRA yok). Model: Qwen3.5-0.8B. Motor: llama.cpp.

Veri ZIP'i: `/home/trkeyboarder/opencode-work/aitroid-colab-dataset.zip` (~16 MB).
Notebook bunu görürse otomatik açar; görmezse iki ayrı dosyayı ister.
