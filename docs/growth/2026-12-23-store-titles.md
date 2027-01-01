# Store titles: old, new and how they are measured

Prepared on 23 December 2026. **Decided by the owner on 1 January 2027: the new titles go out together with 2.0, in all eight languages.** Until then the store keeps the old ones. The name under the icon on the phone does not change.
The new titles stand in `scripts/store_assets/listing.json`, in the field `title`.

The old titles were read on Google Play on 23 December 2026 (the text that went to review with 1.7.0). The suggestions were read the same day in the search box of Google Play, in that language and country.

| Language | Old title | New title | Length | Search suggestion it rests on |
|---|---|---|---|---|
| en-US | Animal Sounds | Animal Sounds for Kids: Learn | 29 | animal sounds for kids (USA) |
| tr-TR | Hayvan Sesleri | Hayvan Sesleri: Çocuk Oyunu | 27 | hayvan sesleri oyunu (Turkey) |
| ru-RU | Звуки Животных | Звуки животных для малышей | 26 | звуки животных для малышей (Russia) |
| pt-BR | Sons de Animais | Sons de Animais para Crianças | 29 | sons de animais para crianças (Brazil) |
| hi-IN | जानवरों की आवाज़ें | जानवरों की आवाज़ें: क्विज़ | 26 | जानवरों की आवाज़ें क्विज़ (India) |
| es-ES | Sonidos de Animales | Sonidos de Animales para Niños | 30 | sonidos de animales para niños (Mexico) |
| ar | أصوات الحيوانات | أصوات الحيوانات للأطفال | 23 | اصوات الحيوانات للاطفال (Saudi Arabia) |
| de-DE | Tiergeräusche | Tiergeräusche für Kinder | 24 | tiergeräusche für kinder (Germany) |

The limit is 30 characters, and `test/store_listing_test.dart` keeps it. The lengths are counted as Unicode code points; how Google Play counts Hindi and Arabic is certain only when a draft is validated.

## Measuring

- Start (noted on 23 December 2026): place 15 for the search "animal sounds", not among the first results for "animal sounds for kids".
- Four weeks after the titles are out the same two searches and the visits of the store page in the Play Console are read again. A better place is not guaranteed.
