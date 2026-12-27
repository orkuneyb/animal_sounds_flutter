# The recorded voice

**Wish.** The owner tried 2.0: the voice of the phone sounds artificial. Everything the app reads aloud is recorded with a voice the owner chose by listening. Turkish comes first; the other seven languages follow once the owner has heard Turkish on the phone.

**Scope.** Names, three facts, where the animal lives, what it eats, how big it is, the quiz with its answers, what to do in the games, praise, short notes, the page of the day and the six rows below "More". In Turkish that is 1515 different texts, 72 minutes, 14.4 MB.

**How it works.** `NameReader` is the only reader of every page, and nothing changed for the pages: it stops, has a limit and tells when it is done. Inside it looks for a recording first (`Voices`). The voice of the phone speaks only where there is no recording or it cannot be played. A recording is found by the exact text on the screen: a text that was changed is not read with its old words. Recordings follow the sound level of the app, which the voice of the phone did not.

**Words to say.** The text on the screen never changes. For the voice, numbers, units and line breaks are written in words, one sentence for each line: "Males: 180-325 kg" becomes "Males weigh one hundred eighty to three hundred twenty-five kilos." How this is made and checked stands in `docs/credits/voice.md`.

**End of the quiz.** "Quiz completed!", how many of the five questions were right, the rate, and from 70 percent "Great job!". The quiz always has five questions, so six sentences of each kind cover every number.

**Short notes on the stage.** The stage shows the shortest fact of an animal. A long one was drawn too small to read: the cat's in Turkish 8.5 dp high on a small phone. The facts of the cat and the dog were shortened in all eight languages, the elephant's in Spanish, Portuguese and Russian, the tiger's in Spanish. `test/stage_note_test.dart` keeps every note at 14 dp or more on the smallest phone.

**Format.** Opus, one channel, 24 kbit/s. 32 kbit/s measured only slightly closer to the original. Turkish takes 14.4 MB at 24, 12.0 at 20 and 9.5 at 16 kbit/s.

## Only the own language

Decided on 27 December 2026. By the letters to say, all eight languages take about 113 MB at 24 kbit/s. In one package the app would be a download of about 147 MB; so everybody gets only the languages of their phone.

**On the phone.** The recordings lie among the assets of Android, one folder `voice#lang_<language>` for each language, with the index in the same folder. Flutter refuses a `#` in its own asset folders. Google Play makes a package of its own out of each and installs those of the phone's languages with the app, so the voice is there at the first start without a network. `Voices.kt` hands the files over.

**A language that is missing.** The app has no language switch of its own: it follows the phone. When the language it speaks was recorded but is not on the phone, `Voices` asks Google Play for it in the background (`feature-delivery`). Nobody sees that, no window opens. Until it is there, without a network or without Google Play, the voice of the phone reads as before; the next start asks again. If the phone is on mobile data and Google Play would have to ask, the download is left to Google Play for a quiet moment.

**An APK** installed by hand holds all languages.

**Measured** with bundletool, the download for an arm64 phone:

| Phone | Download |
|---|---|
| Turkish | 48.7 to 48.9 MB, of which 14.7 MB voice |
| any other language | 34.4 to 34.6 MB, until its voice is recorded |

**Tried** on the emulator (Android 16, Turkish only) with the parts bundletool made and its local test of the library:

- the Turkish part installed with the app: recordings at once, nothing asked for;
- the part missing and nowhere to get it: the phone's voice reads, no window, no error;
- the part missing and to be had: it arrives while the app runs, and the next animal speaks with the recorded voice; it is there after a restart;
- an update with the part, an update of a phone whose voice came later (its first start included), a new installation;
- an APK installed by hand, also over the one of the same night that still had the voice among Flutter's assets, and on Android 8.

From a tap to the voice it takes 73 to 132 ms on the emulator, 176 the first time a recording is read: the player wants a file, so each one is unpacked once into the cache. Before the split it took 31 to 63 ms.

Two things came to light. The web view of an ad makes Android list the assets anew, without what came later; `Voices.kt` therefore links the voice again when a file is not found. And with several languages on the phone Android keeps an app in one it has resources for, so the texts change to the new language only when Google Play has brought its part. That is how Android treats every app that is split by language.

**When English is recorded**, its files go into `voice#lang_en` and once more into a folder `voice` without a language. bundletool gives that one to phones whose language the app does not speak; in a trial app a French phone got it. `Voices.kt` must then look there, too.

### To try on Google Play

Nothing of this can be tried without Google Play: a real download, a broken connection, a phone that changes its language. In the internal test track, with a phone that has the app from there:

1. Phone in Turkish: install, switch the network off, open the app for the first time. The dog says its name with the recorded voice.
2. Phone in German (German is not recorded yet): the phone's voice reads, nothing looks broken. Storage of the app is about 14 MB smaller than in step 1.
3. Change the phone from German to Turkish with the network on, open the app. At first the phone's voice may read; within some minutes, at the latest after the next start, the recorded one.
4. The same with the network off: the phone's voice reads. Network on, start the app again: as in step 3.
5. Update to a higher version with the phone in Turkish: recorded voice without a new download by hand.
6. Uninstall, install again: as in step 1.

### Licence

`com.google.android.play:feature-delivery` 2.1.0 comes under the Play Core Software Development Kit Terms of Service (https://developer.android.com/guide/playcore/license). No other library of Google Play Core is named in our own build files; the owner should have read the terms before the release. It brings `core-common` 2.0.3 under the same terms and asks for no permission.

Sources: https://developer.android.com/guide/app-bundle/configure-base, https://developer.android.com/guide/playcore/feature-delivery/on-demand, https://support.google.com/googleplay/android-developer/answer/9859372
