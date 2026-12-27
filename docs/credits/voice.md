# The voice that reads aloud

Since 2.0 the names, the facts, the six rows below "More", the quiz and the short notes are read by a recorded voice instead of the voice of the phone. The recordings are made by a machine: text to speech of OpenSpeaker (ElevenLabs voices). No person was recorded, and nothing in the app or the store may say so.

| Language | Voice id at ElevenLabs | Recorded in December 2026 on the | Recordings | Minutes | MB |
|---|---|---|---|---|---|
| Turkish | `Hr3W7yWIljG9YBJn39oK` | 26 and 27 | 1515 | 72 | 14.4 |
| English | `oClOrzqamOXmtcB8iqTj` | 27 | 1516 | 77 | 14.5 |
| German | `yWJ7hVkexxVG70fCINyw` | 27 | 1526 | 76 | 14.7 |
| Spanish | `Rc3MVkemMVOpFnIPZZUW` | 27 | 1518 | 74 | 14.5 |
| Portuguese | `hMc2b4AO5gqdy7LbEnrV` | 27 and 28 | 1515 | 72 | 13.8 |
| Russian | `Vubu6fZDKniKINiVlQNh` | 27 and 28 | 1528 | 83 | 15.9 |
| Hindi | `qmnEVKrkUxj0PLZ2phmC` | 27 and 28 | 1516 | 83 | 16.0 |
| Arabic | `R5kMoWNNTn84ezIJA53m` | 27 and 28 | 1529 | 97 | 18.4 |

Together 12163 recordings, 122 MB and 632,812 credits; with the samples and one reading that waits for the owner 634,094.

The voices are named by their id and not by their name: the catalogue has a second Turkish voice of the same name.

`tool/voice/recorded/<language>.json` says for every recording which texts it reads, the words that were given to the voice, the reading it was cut from and its length, and for every reading its task and its price in credits. The long raw readings are not in this repository.

## What a person has heard

On 27 December 2026 the owner compared the other readings of the 14 Turkish recordings that seemed doubtful, and took another one for the name of the swan and for the description of the donkey, whose call is now said as "aa ii, aa ii". The other twelve stay. In `takes.json` these 14 are marked as picked, so that `retakes.py` leaves them alone.

**Nobody who speaks English, German, Spanish, Portuguese, Russian, Hindi or Arabic as their own language has heard these recordings.** The owner chose the voices by one short film. Whisper wrote every recording down and the texts were compared: the words are there, and the numbers are the right ones. Whether a stress, an animal sound or a rare name is right, it cannot tell.

## Texts of the seven other languages

On 27 December 2026 all texts of these languages were read for faults of language, one language at a time, and corrected; so were the words to say for numbers, quotes, brackets and short forms. Both was done by machine: no speaker of the languages has seen them. The bare numbers were compared with the ones Windows spells, see `tool/voice/test_numbers.py`. What they do to the noun they count, and the Arabic numbers before feminine nouns, are not in Windows: there every number sentence of Russian and Arabic was only read again.

The page that compares two animals reads its numbers out of these texts. A measure must stay in digits on the screen; `test/animal_data_parser_test.dart` watches over it.

What can only be heard: Russian words whose stress decides the meaning (some carry a mark), animal sounds in all languages, rare Arabic names.

Names that Whisper wrote down differently in every reading, for a speaker to hear first. Many are only spelled by ear, such as "Lux" for Luchs or "Sizni" for Cisne:

| Language | Names |
|---|---|
| Spanish | Cisne, Grulla, Tarsero |
| German | Kuh, Emu, Biber, Luchs, Buchfink |
| Portuguese | Cisne, Quati |
| Russian | Ёж |
| Hindi | कुत्ता, बतख, मेंढक, ऊँट, कौआ, लकलक, कठफोड़वा, इगुआना, मैगपाई, चैफ़िंच, कैटिडिड; and the English names क्लाउनफ़िश, लिंक्स, आइबेक्स, सॉन्ग थ्रश, स्टैग बीटल |
| Arabic | فظ, نيص, نمر الثلوج |

Numbers that are right by the comparison, but by a small lead: Hindi "साठ प्रतिशत" at the end of the quiz and "साढ़े तीन किलो" of the sand cat, Arabic "ألفي بيضة" of the bee.

## How a language is recorded

1. `tool/voice/lines.py` collects every text the app reads, from the code and the translations. The text on the screen stays as it is; texts that cannot be read as they stand get words of their own:
   - `tool/voice/spoken/<language>.json`, one entry for a text: facts with numbers, short forms;
   - `tool/voice/measures/<language>.json`, one sentence for each kind of measure line. "Males: 180-325 kg" is read as "Males weigh one hundred eighty to three hundred twenty-five kilos". The file also says which mark stands before a fraction and which one parts the thousands: that follows from the language, never from the text.
   - `number_words.py` says the numbers. `python -m unittest discover tool/voice` compares them with the ones Windows spells and runs `check_said.py`, which looks at digits, dashes, fractions, thousands, units and line breaks one by one.
2. `batches.py` writes the readings, up to 2800 letters each, with `short` the names and facts before the rows below "More". Every animal is called and then tells its facts, so that no name is read from a list.
3. The readings are made at OpenSpeaker and saved outside the repository.
4. `cut.py` cuts them at their rests, trims both ends and brings all clips to one level. A name begins at once, without the breath the voice sometimes takes before it.
   A voice can say what is not in the text: the Portuguese one said a sentence about bread three times instead of the line, once five times in a row. Such a line is found in step 5 and read again.
5. `check.py` listens to every clip with Whisper on this computer and reads the numbers back, in every language; `melody.py` measures the tone of the names.
   Where Whisper wrote down another number, `which.py` asks it which of the two texts the recording fits better, and proves with `control` that it can tell.
6. `retakes.py` reads weak names again and keeps the best take. `timbre.py` tells which of them stand out among the others: read in one row with short questions they came out higher and slower, between whole sentences they did not.
7. `export.py` writes the Opus files (one channel, 24 kbit/s) and the index into the assets of Android, `android/app/src/main/assets/voice#lang_<language>`.

A text that is changed afterwards is not found any more and is read by the phone until it is recorded again; `test/voices_test.dart` fails until then.
