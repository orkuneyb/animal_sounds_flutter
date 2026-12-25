# 2.0, phase 1: WebP pictures and the shared look

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The app ships its 153 pictures as WebP, no code assumes their size, and the wooden signs, log buttons and paws of 2.0 exist as tested widgets.

**Architecture:** The PNG drawings move out of the app to `art/animal_images/` and stay the originals. A script makes the shipped WebP files from them and can be run again when better originals arrive. The look lives in small files under `lib/nature/`, one kind of thing per file.

**Tech Stack:** Flutter 3.47, Dart 3.11, Python with Pillow.

**Spec:** `docs/superpowers/specs/2026-12-25-animal-sounds-2-design.md`

## Global Constraints

- Work on `feat/2.0`; it does not merge into `master` before 2.0 is finished.
- An animal's place in `animal_repository.dart` is its saved id and never changes. No saved key changes.
- WebP quality 90, alpha without loss.
- No new package. New files stay under 500 lines.
- Nothing may assume that a picture is 512 pixels wide: 1024 may come later.
- Buttons are read by screen readers; at least 48 logical pixels to tap.
- Commits have no co-author line. Before every push the secret scan must report 0.

## Review Focus

1. A picture is missing or cannot be decoded: every one of the 153 files is opened by a test, not only looked up by name (task 1).
2. Pictures of 1024 pixels arrive later: a large box must not fall back to 512, and a small box must not decode the whole file (task 1).
3. A child updates from 1.7.2 with paintings saved as `painting_<name>_<time>.png`: these names keep their `.png` (task 1, the existing `progress_painting_names_test.dart` stays untouched and green).
4. A long word on a sign, such as the German "Rothirschkäfer" at text scale 1.3 on a 320 pixel phone: it shrinks and is not cut (task 2).
5. A right-to-left screen: an arrow sign that means "next" points to the left (task 2).

### Task 1: WebP pictures

**Files:**
- Move: `assets/animal_images/*.png` to `art/animal_images/*.png` (`git mv`)
- Create: `scripts/art/webp.py`, `assets/animal_images/*.webp`, `test/pictures_test.dart`
- Modify: `lib/models/animal.dart`, `lib/repositories/quiz_repository.dart`, `lib/pages/tabs/animals_tab.dart`, `lib/widgets/matching_pair.dart`, `lib/widgets/animal_picture.dart`, `test/layout_pictures_test.dart`, the comment in `lib/repositories/animal_repository.dart`
- Modify the folder in: `scripts/art/render.py`, `scripts/assets/install.py`, `scripts/assets/install_art.py`, `scripts/sounds/listen_server.py`, `scripts/sounds/review_server.py`, `scripts/store_assets/compose.py`

**Interfaces:**
- Produces: `static String Animal.pictureOf(String name)` returning `assets/animal_images/<name>.webp`; `Animal.imagePath` uses it. `static const int AnimalPicture.fileWidth` (512 until the originals grow).

- [ ] **Step 1: Baseline.** `flutter test -j 2` on the untouched branch; write down the number of tests.
- [ ] **Step 2: Write the failing tests** in `test/pictures_test.dart`:

```dart
test('the app ships one WebP per animal and nothing else', () {
  final files = Directory('assets/animal_images').listSync().map((f) => f.uri.pathSegments.last).toSet();
  expect(files, {for (final a in AnimalRepository.animals) '${a.name}.webp'});
});
test('every picture opens, is square and as wide as the code says', ...); // instantiateImageCodec, width == height == AnimalPicture.fileWidth
test('every picture has see-through corners and is not empty', ...);      // alpha 0 at the four corners, more than 5 % opaque pixels
test('no code names a picture file by hand', () {
  // Only Animal.pictureOf may build the path.
  final hits = [for (final f in dartFilesIn('lib')) if (f.readAsStringSync().contains('assets/animal_images/')) f.path];
  expect(hits, ['lib/models/animal.dart']);
});
test('every quiz picture is a picture of the app', ...); // allQuestions().imagePath, File exists
```

- [ ] **Step 3: Run** `flutter test test/pictures_test.dart`; expected: all fail because the files are PNG and named by hand.
- [ ] **Step 4: Move the originals, write `scripts/art/webp.py`** (`python scripts/art/webp.py [name ...]`: reads `art/animal_images`, writes quality 90, method 6, removes WebP files without an original, prints the total before and after), run it, route every path through `Animal.pictureOf`.
- [ ] **Step 5: Run** the new test, `layout_pictures_test.dart`, `quiz_content_test.dart`, `animal_data_test.dart`; expected: pass.
- [ ] **Step 6: Check the edges.** Compare the alpha of every WebP with its original in the script itself; it must be equal, otherwise the script ends with an error.
- [ ] **Step 7: Commit** `feat: Ship the animal pictures as WebP`.

### Task 2: Signs, logs and paws

**Files:**
- Create: `lib/nature/tones.dart`, `lib/nature/plank.dart`, `lib/nature/log_button.dart`, `lib/nature/paw.dart`, `lib/nature/home_look.dart`
- Test: `test/nature_look_test.dart`

**Interfaces:**
- Produces:
  - `class Tones` with the colours `bark, plank, plankLight, plankDark, carved, paw, pawDark, leaf, leafDark, berry`; `TextStyle carved(double size, {Color color, bool relief})` built on `GoogleFonts.nunito`, weight 900.
  - `enum PlankEnd { none, start, end }`; `class Plank extends StatelessWidget { Plank({required Widget child, int seed = 1, PlankEnd point = PlankEnd.none, bool nails = true, EdgeInsetsGeometry padding}) }`; `class PlankSign extends StatelessWidget { PlankSign(String text, {required double size, int seed}) }`, one line that shrinks to fit.
  - `class LogButton extends StatelessWidget { LogButton({required double size, required IconData icon, required String label, required VoidCallback onTap, Color color}) }`, built on `Pressable`.
  - `Path pawPath(Rect r)`; `class PawPainter extends CustomPainter { PawPainter(Color color, {Color? edge}) }`.
  - `class HomeLook { Color ground, shade, sky, haze; List<String> guests; static HomeLook of(AnimalHome home); }`.

- [ ] **Step 1: Write the failing tests:** `every home has a look and its guests live there`; `a long word shrinks on a sign instead of being cut` (8 languages, longest animal name, width 320, text scale 1.3, no exception, rendered width at most the sign); `a sign with an end points to the reading direction` (painter's `pointsRight` is true for `PlankEnd.end` in ltr, false in rtl); `a log button is a labelled button of at least 48 pixels` (size 40 still gives a 48 pixel target); `letters on a sign stand out` (contrast of `carved` on `plank` at least 4.0); `a paw stays inside its box` (`pawPath(r).getBounds()` within `r` grown by 4 %).
- [ ] **Step 2: Run** `flutter test test/nature_look_test.dart`; expected: does not compile, the files are missing.
- [ ] **Step 3: Implement** the five files, shapes and colours as in the approved samples.
- [ ] **Step 4: Run** the test; expected: pass. Then `flutter analyze`; expected: no issues.
- [ ] **Step 5: Commit** `feat: Add the wooden signs, log buttons and paws of 2.0`.

### Task 3: Close the phase

- [ ] **Step 1:** `flutter test -j 2`; expected: the baseline number plus the new tests, all pass.
- [ ] **Step 2:** Build the release bundle in the foreground and write down its size next to 110.2 MB of 1.7.2. It is a debug-signed trial and is never uploaded.
- [ ] **Step 3:** Pictures of home, collection, quiz and the new signs in Turkish, Arabic and Hindi from the test harness (system fonts of the computer stand in for Android's Arabic and Hindi letters). Look at each one.
- [ ] **Step 4:** Secret scan, push `feat/2.0`, report to the portfolio session.
