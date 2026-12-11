# Cerrah adayları — Qualcomm AI Hub ziyareti

Hedef: Qwen3.5-0.8B bir "pratisyen" ise cerrah adaylarını Qualcomm'un
cihaza optimize listesinde aramak. Kaynak: Qualcomm AI Hub
(260+ model / ~700 variant) ve GenieX belgeleri.

## Kritik bulgu: GenieX x86'da çalışmıyor

GenieX belgeleri açıkça söylüyor: **"GenieX runs exclusively on Qualcomm
Snapdragon — no x86 or non-Snapdragon ARM build."** Platformlar: Windows
ARM64, Android, Linux ARM64. QAIRT bundle'ları Hexagon NPU'ya derlenir;
Intel x86 Acer'da koşmaz (emülasyon da desteklenmiyor).

Bu yüzden Qualcomm listesi bizim için **model seçim pusulası**dır,
runtime'ı değil. Aynı modellerin GGUF halleri upstream llama.cpp ile
x86'da zaten çalışıyor (v1 testinde kanıtlandı: ~12-14 tok/s, ~0,9 GB).

## Adaylar (≤ ~1,7B efektif, araç kullanma, çok dilli)

| Model | Boyut | Lisans | Dil / araç | x86 yolu | Karar |
|---|---|---|---|---|---|
| **Qwen3-1.7B** | 1,7B | Apache-2.0 | 100+ dil, reasoning/code güçlü, tool calling | GGUF Q4_K_M ~1,1-1,4 GB → llama.cpp | **Birinci aday** |
| **Qwen3-0.6B** | 0,6B | Apache-2.0 | 100+ dil | GGUF Q4 ~0,4 GB | Hafif/stabil yedek |
| **LFM3-1.7B** | 1,7B hibrit | LFM1.0 (kontrol şart) | instruction/chat/tool use için ayarlı | GGUF varlığı kontrol edilecek | Riskli aday (lisans) |
| SmolLM2-1.7B-Instruct | 1,7B | Apache-2.0 | İngilizce ağırlıklı, Türkçe zayıf | GGUF | Elendi (dil) |
| Llama-v3.2-1B/3B-Instruct | 1-3B | Meta (kısıtlı) | 8 resmi dil, Türkçe yok; 3B büyük | GGUF | Elendi (lisans + dil + boyut) |
| Gemma-4-E2B-it | ~2B efektif | Apache-2.0 (Gemma 4) | 140+ dil, multimodal | GGUF Q4 ~4,6 GB sınıfı | Elendi (boyut/RAM) |
| Gemma-4-E4B-it / Phi-4-Mini / Qwen3-4B | 3,8-4B | çeşitli | — | — | Elendi (4 GB RAM) |
| Intern3.5-VL-2B | 2B VLM | çeşitli | görüntü ağırlıklı | GGUF ~1,3 GB | Vision-only yedek, metin zayıf |

## Test planı

1. Qwen3-1.7B ve Qwen3-0.6B GGUF (Q4_K_M) indir, Acer E5-573'te aynı batarya:
   P1-P5 (log tanı, enjeksiyon, kimlik, sistem bilgisi, abstention) +
   G1-G6 (sohbet, matematik, mantık, sıralama, çeviri, kimlik).
2. Ölç: tok/s, RSS (4 GB sınırı), Türkçe kalitesi, tool-call JSON doğruluğu.
3. Kazananı v3 datasetiyle Kaggle'da eğit (Unsloth bf16 LoRA tarifi aynı).
4. Qualcomm üyeliğinin asıl değeri gelecekteki ARM/Snapdragon varyantında:
   GenieX/QAIRT ile Hexagon NPU'da koşan sürüm aynı ağırlıklardan üretilebilir.
