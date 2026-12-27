# The recorded voice

**Wish.** The owner tried 2.0: the voice of the phone sounds artificial. Everything the app reads aloud is recorded with a voice the owner chose by listening. Turkish comes first; the other seven languages follow once the owner has heard Turkish on the phone.

**Scope.** Names, three facts, where the animal lives, what it eats, how big it is, the quiz with its answers, what to do in the games, praise, short notes, the page of the day and the six rows below "More". In Turkish that is 1515 different texts, 72 minutes, 14.4 MB.

**How it works.** `NameReader` is the only reader of every page, and nothing changed for the pages: it stops, has a limit and tells when it is done. Inside it looks for a recording first (`Voices`). The voice of the phone speaks only where there is no recording or it cannot be played. A recording is found by the exact text on the screen: a text that was changed is not read with its old words. Recordings follow the sound level of the app, which the voice of the phone did not.

**Words to say.** The text on the screen never changes. For the voice, numbers, units and line breaks are written in words, one sentence for each line: "Males: 180-325 kg" becomes "Males weigh one hundred eighty to three hundred twenty-five kilos." How this is made and checked stands in `docs/credits/voice.md`.

**End of the quiz.** "Quiz completed!", how many of the five questions were right, the rate, and from 70 percent "Great job!". The quiz always has five questions, so six sentences of each kind cover every number.

**Short notes on the stage.** The stage shows the shortest fact of an animal. A long one was drawn too small to read: the cat's in Turkish 8.5 dp high on a small phone. The facts of the cat and the dog were shortened in all eight languages, the elephant's in Spanish, Portuguese and Russian, the tiger's in Spanish. `test/stage_note_test.dart` keeps every note at 14 dp or more on the smallest phone.

**Format.** Opus, one channel, 24 kbit/s. 32 kbit/s measured only slightly closer to the original. Turkish takes 14.4 MB at 24, 12.0 at 20 and 9.5 at 16 kbit/s.

## Only the own language

Decided on 27 December 2026: a package split by language. All eight languages take 122 MB at 24 kbit/s. In one package the app would be a download of about 157 MB; so everybody gets only the languages of their phone, and the one that a parent chooses in the app.

**On the phone.** The recordings lie among the assets of Android, one folder `voice#lang_<language>` for each language, with the index in the same folder. Flutter refuses a `#` in its own asset folders. Google Play makes a package of its own out of each and installs those of the phone's languages with the app, so the voice is there at the first start without a network. `Voices.kt` plays a recording where it lies in the package, without a copy; for that the files must not be compressed there, which `noCompress` in `build.gradle` says.

**The language of the app.** At first the app speaks the language of the phone. That was not enough: the phone the owner tried it on is set to English, and there the app read English with the voice of the phone; nobody could hear the Turkish recordings. The settings now offer the eight languages by their own names and "Phone's language", behind the gate (`LanguagePage`, `AppLanguage`). The choice is kept by easy_localization under `locale`, and removed again for the language of the phone. Every open page, the direction of Arabic, the reminders that were planned and the voice follow at once (`InOneLanguage`).

**A language that is missing.** `Voices.kt` asks Google Play for the part of a recorded language that was chosen and is not on the phone (`feature-delivery` 2.1.0). It comes in the background and is read from without a new start; until then the voice of the phone reads. Without a network nothing is shown; the app asks again when it comes back to the screen and at the next start. Would Google Play have to ask because the phone is on mobile data, the part is left for a better moment instead. The library is called only when a folder is missing: called at every start, as its guide has it, the app seemed to open more slowly. That was measured on a very busy computer and not side by side with the way chosen, so it is a hint and no proof.

**What the library means for the forms.** Google says for the languages part that a list of the languages installed is collected, and for the library that device metadata and the version of the app are, encrypted, not given to third parties and deleted after a fixed time; how to answer the form of Google Play is the developer's own decision (https://developer.android.com/guide/playcore/feature-delivery, "Data Safety"). What "device metadata" holds is not said there. The rules for children's apps forbid libraries that are not approved for services directed to children, and libraries whose terms forbid that use (https://support.google.com/googleplay/android-developer/answer/9893335). The terms of the library (https://developer.android.com/guide/playcore/license) and of Google's APIs (https://developers.google.com/terms), read on 27 December 2026, do not speak of children; an explicit approval was not found either. Before the release the owner reads the terms and decides about the form.

**An APK** installed by hand holds Turkish and English only; in the other languages the phone's voice reads there. `voicesInApk` in `build.gradle` says so. A bundle for Google Play always holds all of them.

**Measured** with bundletool on 28 December 2026, for an arm64 phone with one language, 480 dpi, Android 13:

| Phone in | Part with the voice | Download | Recordings |
|---|---|---|---|
| Portuguese | 14.1 MB | 49.1 MB | 1515 |
| Turkish | 14.7 MB | 49.8 MB | 1515 |
| Spanish | 14.8 MB | 49.8 MB | 1518 |
| English | 14.8 MB | 49.8 MB | 1516 |
| German | 15.0 MB | 50.0 MB | 1526 |
| Russian | 16.2 MB | 51.2 MB | 1528 |
| Hindi | 16.2 MB | 51.3 MB | 1516 |
| Arabic | 18.7 MB | 53.7 MB | 1529 |
| French, or any language the app does not speak | none | 35.5 MB | none, the phone's voice reads English |

Every voice lies in the part of its own language, uncompressed, and none in the parts that every phone gets. The bundle itself has 214 MB; nobody downloads it.

**Tried in all languages** on 28 December 2026, on the emulator (Android 16) without a network, with the parts bundletool picks for a phone in Arabic, Hindi, Russian, German, Spanish and Portuguese: the app opens in that language, and after the sound of an animal the recording reads its name; the phone's voice was never asked. Whether it is said well only a speaker can hear.

**Tried** on the emulator (Android 16, Turkish only) with the parts bundletool made: the part installed with the app; the part missing (the phone's voice reads, no window, no error); the part added later and the app started again; on an English phone Turkish chosen in the app, with the part missing, then coming while the app is open (recorded voice without a new start), and at the next start; an update from the version that copied to the cache. An APK installed by hand was tried on Android 16 and on Android 8. There the log of Android 8 shows no players; that a second one ended 0.76 s after the sound of the dog, as long as its name takes, and that the phone's voice was not asked, is the evidence. On Android 7.0 the list of what is heard shows the recordings to their end. Not tried: a real phone, Google Play.

**From a tap to the voice.** The player of the animal sounds (`audioplayers`) takes a file or bytes, not a place inside a package. Four ways were measured on the emulator, in turn, on a computer that was busy with other work; only figures from the same run can be compared. Milliseconds in the middle, from the finger to the start of the sound:

| Where the player gets the recording | First play, run 1 | First play, run 2 | Second play, run 2 |
|---|---|---|---|
| Among Flutter's assets, copied to a file by the plugin | 112 (36 taps) | 141 (36) | 143 (18) |
| Copied to the cache by `Voices.kt` | 74 (30) | 140 (36) | 132 (18) |
| Handed to the plugin as bytes | 119 (36) | | |
| **Played by `Voices.kt` out of the package** | | **119 (36)** | **114 (18)** |

So the last one is used. It was the quickest in each of the three rounds of run 2, but the runs differ more from each other than the ways do: the certain gain is that up to 14 MB of cache are gone. A real phone was not measured. The player has the same sound level as before and stops when the page is left, when the app leaves the screen, and when an animal is heard. If a device cannot play the file, the voice of the phone reads the text.

**A call.** Every sound of the app stops as soon as the phone rings, and none goes on by itself after the call: the recordings, the voice of the phone, and the animals, whose name is then not read either. What is asked for while it rings stays silent. The plugin of the animals would pause and go on, so it asks for no focus any more; the app holds the focus itself (`SoundFocus.kt`, `sound_focus.dart`) for whatever plays. The same holds when another app takes the sound.

`test/sound_player_test.dart`, `test/name_reader_test.dart` and `test/animals_page_test.dart` hold the part that Dart decides. The Android part was tried with calls to the emulator while the app stayed in front, answered ones and others: on Android 16 and on Android 7.0, the oldest the app supports, with all three kinds of sound; on Android 8 with an animal. On Android 7.0, where `SoundFocus.kt` has a way of its own, the list of what the sound system plays was read about 70 times a second: silent about a tenth of a second after the call takes the focus, nothing afterwards. There the home button was tried with all three, too, and the back button with a recording. From the tap to the animal's sound nothing changed (18 taps each: 71.5 and 71 ms in the middle). Not tried: another app that plays, a real call.

**With several languages on the phone** Android keeps an app in one it has resources for, so the texts change to the new language only when Google Play has brought its part. That is how Android treats every app that is split by language.

**A phone in a language the app does not speak** shows the app in English. Its package has no English recordings; they are to be fetched like those of a chosen language, and until then the phone's voice reads. This was not tried, neither on the emulator nor on Google Play. (A second copy in a folder without a language would come along at once, but make every APK 14 MB larger.)

**A phone without a voice** for a language that is not recorded or not there yet stays silent and shows nothing. Tried on Android 16 without a network: Google's engine has no Russian there, tells so at once, and the button is as before within a second. If the engine does not know the language at all, nothing is read, instead of the text with the voice of another language.

### To try on Google Play

Nothing of this can be tried without Google Play: a real download, a broken connection, a phone that changes its language. In the internal test track, with a phone that has the app from there:

1. Phone in Turkish: install, switch the network off, open the app for the first time. The dog says its name with the recorded voice.
2. Phone in French only, which the app does not speak: install, network off, open the app. It is in English, the phone's voice reads, nothing looks broken. The app is about 15 MB smaller than in step 1.
3. Change the phone from French to Turkish with the network on and wait some minutes, then close the app and open it again. The recorded voice reads. Note how long Google Play took.
4. The same with the network off: the phone's voice reads. Network on, wait, start the app again: as in step 3.
5. Add Turkish as the second language of a German phone: the app stays German.
6. Update to a higher version with the phone in Turkish: recorded voice at the first start.
7. Uninstall, install again: as in step 1.
8. Phone in English only, network on: choose Arabic in the settings of the app, then Hindi. Note how long it takes until the recorded voice reads without a new start.
9. The same with the network off: the phone's voice reads, nothing looks broken. Network on, leave the app and come back: the recorded voice follows.
10. After an ad was seen, the voice that was fetched still reads (the web view of an ad makes Android list the assets anew).
11. After an update the language that was fetched is still there.
12. On mobile data only: no window comes up.
13. The phone of step 2 with the network on: note whether and when the recorded English voice reads.

Sources: https://developer.android.com/guide/app-bundle/configure-base, https://developer.android.com/guide/topics/resources/app-languages, https://support.google.com/googleplay/android-developer/answer/9859372
