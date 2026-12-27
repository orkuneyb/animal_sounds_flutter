# The recorded voice

**Wish.** The owner tried 2.0: the voice of the phone sounds artificial. Everything the app reads aloud is recorded with a voice the owner chose by listening. Turkish comes first; the other seven languages follow once the owner has heard Turkish on the phone.

**Scope.** Names, three facts, where the animal lives, what it eats, how big it is, the quiz with its answers, what to do in the games, praise, short notes, the page of the day and the six rows below "More". In Turkish that is 1503 different texts, 72 minutes, 14.4 MB.

**How it works.** `NameReader` is the only reader of every page, and nothing changed for the pages: it stops, has a limit and tells when it is done. Inside it looks for a recording first (`Voices`). The voice of the phone speaks only where there is no recording or it cannot be played. A recording is found by the exact text on the screen: a text that was changed is not read with its old words. Recordings follow the sound level of the app, which the voice of the phone did not.

**Words to say.** The text on the screen never changes. For the voice, numbers, units and line breaks are written in words, one sentence for each line: "Males: 180-325 kg" becomes "Males weigh one hundred eighty to three hundred twenty-five kilos." How this is made and checked stands in `docs/credits/voice.md`.

**End of the quiz.** Sentences with a score are not read, they stay on the screen. Read are "Quiz completed!" and, from 70 percent, "Great job!". The quiz always has five questions, so six sentences for the score and six for the rate would cover every number; that is an offer, not a decision.

**Format.** Opus, one channel, 24 kbit/s. 32 kbit/s measured only slightly closer to the original. Turkish takes 14.4 MB at 24, 12.0 at 20 and 9.5 at 16 kbit/s.

## Only the own language: not decided

By the letters to say, all eight languages take about 113 MB at 24 kbit/s. The app follows the language of the phone. It has no language switch of its own, and it does not declare its languages to Android (`android:localeConfig`), so Android 13 and later do not offer one for it either (https://developer.android.com/guide/topics/resources/app-languages). Measured with bundletool on 27 December 2026, for an arm64 phone; the app without any voice is 34.1 MB.

| | Download | First start without network | The phone changes its language | What it needs |
|---|---|---|---|---|
| 0. All languages in the app | about 147 MB, at 16 kbit/s about 110 MB | works | works at once | nothing |
| 1. Language splits | about 48.5 MB | works, the voice came with the app | Play fetches the new language; until then the phone's voice reads | folders `voice#lang_<language>` among the Android assets and a small native reader. No library, no permission |
| 2. Asset packs on demand | 34.4 MB, then 14.4 MB in the background | no recorded voice until the first download | the app asks Play for the pack; until then the phone's voice reads | `asset-delivery`, which brings WorkManager and asks for a foreground service, wake lock and start with the phone |

What a trial app showed:

- The Android build moves `assets/voice#lang_tr` into a package of its own. A Turkish phone gets only that one. A folder `voice` without a language goes to phones whose language the app does not speak, so a French phone gets the English voice.
- Flutter itself refuses a folder with `#` in its name, therefore the files must lie on the Android side.
- With the library `feature-delivery` an app can also ask for a language itself; a German voice arrived while the app was running and was still there after a restart. This is needed as soon as the app gets a language switch of its own or declares its languages to Android: then the language of the app can be one the phone does not have, and Google asks such apps to fetch it themselves or to keep all languages in.
- An asset pack arrived in the same way. A build with shrinking switched on crashed at the start because WorkManager lost a class; it would need a rule of its own.
- What could not be tried without Google Play: a real download, a broken connection, a change of the language of the phone.

Limits of Google Play (https://support.google.com/googleplay/android-developer/answer/9859372, read on 27 December 2026): 500 MB for the base module, 4 GB for all modules and install-time packs, 1.5 GB for one asset pack; above 200 MB people on mobile data see a notice. All three ways stay below. What Play does when the phone gets another language: https://developer.android.com/guide/app-bundle/configure-base

Recommended: way 1.
