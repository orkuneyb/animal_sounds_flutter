# Mağaza başlıkları: eski, yeni ve ölçüm

Hazırlandı: 23 Aralık 2026. Durum: Play'e gönderilmedi, sahibinin onayını bekliyor.
Yeni başlıklar `scripts/store_assets/listing.json` içindeki `title` alanındadır.

Eski başlıklar 23 Aralık 2026'da Play'den okundu (1.7.0 ile incelemeye giden metin).
Öneriler aynı gün Play'in arama kutusundan, o dilde ve o ülkede okundu.

| Dil | Eski başlık | Yeni başlık | Uzunluk | Dayandığı Play arama önerisi |
|---|---|---|---|---|
| en-US | Animal Sounds | Animal Sounds for Kids: Learn | 29 | animal sounds for kids (ABD) |
| tr-TR | Hayvan Sesleri | Hayvan Sesleri: Çocuk Oyunu | 27 | hayvan sesleri oyunu (Türkiye) |
| ru-RU | Звуки Животных | Звуки животных для малышей | 26 | звуки животных для малышей (Rusya) |
| pt-BR | Sons de Animais | Sons de Animais para Crianças | 29 | sons de animais para crianças (Brezilya) |
| hi-IN | जानवरों की आवाज़ें | जानवरों की आवाज़ें: क्विज़ | 26 | जानवरों की आवाज़ें क्विज़ (Hindistan) |
| es-ES | Sonidos de Animales | Sonidos de Animales para Niños | 30 | sonidos de animales para niños (Meksika) |
| ar | أصوات الحيوانات | أصوات الحيوانات للأطفال | 23 | اصوات الحيوانات للاطفال (Suudi Arabistan) |
| de-DE | Tiergeräusche | Tiergeräusche für Kinder | 24 | tiergeräusche für kinder (Almanya) |

Sınır 30 karakterdir. Uzunluklar Unicode kod noktası olarak sayıldı; Play'in Hintçe ve
Arapçayı nasıl saydığı, taslak doğrulanınca kesinleşir.

## Ölçüm

- Başlangıç (analiz oturumunun 23 Aralık 2026 kaydı): "animal sounds" aramasında 15. sıra,
  "animal sounds for kids" aramasında ilk sonuçlarda yok.
- Başlıklar yayına çıktıktan 4 hafta sonra aynı iki arama ve Play Console'daki mağaza sayfası
  ziyaretleri yeniden okunur. Sıralama artışı garanti değildir.
