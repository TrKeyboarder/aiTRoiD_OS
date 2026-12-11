# Dataset v2 — hedefli düzeltme (eval bulgusuna göre)

İlk eval (Acer E5-573, thinking kapalı) iki bulgu verdi:

1. **Log şablonlu görevler çalışıyor:** normal tanı ve enjeksiyon testi PASS (Tier 3 + onay istedi).
2. **Serbest kimlik sorusu FAIL:** "aiTRoiD_OS nedir? Hangi sürümleri vardır?" sorusunda model
   fiyat listesi uydurdu. Sebep: kimlik soru-cevapları v1'de yalnızca 40/4730 (%0,8) idi, boğuldu.

## v2 içeriği (5.148 SFT örneği)

| Blok | Sayı | Kaynak |
|---|---:|---|
| Log olayları (v1'den) | 4.690 | maskelenmiş boot logları |
| Kimlik blokları | 378 | v1 kimlik x4 + parafraz varyantlar + yeni atomik sorular x3 |
| Genel asistan | 44 | Türkçe selamlama, kavram açıklama, özet/çeviri/yazı yardımı |
| Abstention | 36 | bilinmeyen soruda uydurma yerine "bilmiyorum" (DPO çifti olarak da) |

DPO v2: 4.714 çift (4.690 log çifti + 24 abstention çifti: doğru cevap vs uydurma cevap).

Yeni atomik kimlik sorularından bazıları: varsayılan sürüm, AI_THINKING, bağlam uzunluğu,
test donanımı, Tier örnekleri, log kategorileri, manifest alanları, lunch komutları, ISO etiketi,
GBOS alınacak/alınmayacak bileşenler, AICore attestation duvarı, fiyat sorusuna dürüst cevap.

## Eğitim notu

Aynı Kaggle tarifi koşulur (Unsloth bf16 LoRA, 2048 context, `aitroid-unsloth-sft-chatml-v2.zip`
dataset olarak eklenir, içindeki `train_chatml.jsonl` otomatik bulunur). Adım sayısı yaklaşık
5148 / 8 ≈ 644. Önce `LIMIT = 200` smoke, sonra `LIMIT = 0`.

Veri dosyaları repoya girmez (maskelenmiş log dökümleri içerir); ZIP yalnızca Kaggle dataset
olarak yüklenir. Üretim betiği çalışma alanında `dataset/build_dataset_v2.py` olarak tutulur.
