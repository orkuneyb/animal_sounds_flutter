# Phase 2 of 2.0: the stage

**Goal:** One page on which every one of the 153 animals stands in its landscape, moves and calls. It replaces `AnimalSoundPage`.

**Architecture:** `lib/stage/` holds the parts, `lib/pages/stage_page.dart` puts them together. Numbers per animal (its box in the picture, the loudness of its sound) are made by a script and checked by a test. A model without widgets advances the movement, a layout without widgets places everything, painters draw. The page keeps every count, label and button of the old page.

**Tech stack:** Flutter 3.47, Provider, `SoundPlayer`, `canvas.drawVertices`; ffmpeg and Pillow for the script.

**Spec:** `docs/superpowers/specs/2026-12-25-animal-sounds-2-design.md`. The sample in branch `design/2.0-ornek` (`samples/v2/lib/stage_page.dart`) shows the approved look; its code is rebuilt behind tests.

## Global constraints

- No ad call of any kind on this page, no full-screen ad before a sound.
- Same saved keys and the same meaning of every count: discovery, `soundsListened`, `first_sound`, `sound_explorer`, `sound_master`, `repeat_listener`, `sound_marathon`, the weekly `listen` event.
- The labels `movement_sound` and `sound_coming_soon` stay visible.
- `MediaQuery.disableAnimationsOf`: the animal stands still, one ring of light shows the loudness.
- Everything to tap is at least 48 px wide and high and clear of the system bars.
- New files under 500 lines. Backdrops only from Gemini.

## Review focus

1. A child taps the paw ten times a second: every tap is answered, a listen is counted once per call and not once per tap.
2. The app goes to the background in the middle of a call: silence, and no jump of the movement when it comes back.
3. Fast steps through the neighbours: the last animal is the one that is heard and seen.
4. 320 px wide phone, large text, the longest name and fact in every language: nothing overflows or covers the paw.
5. A picture that does not open: the page stays usable.

## Tasks

### 1. Numbers per animal

- Create `scripts/art/stage_facts.py`, `lib/stage/stage_facts.g.dart`, `lib/stage/stage_facts.dart`, `test/stage_facts_test.dart`.
- `class StageBox { left, top, right, bottom; width, height, middle }` in fractions of the picture; `StageBox boxOf(Animal)`; `CallLevels levelsOf(Animal)` with `double at(double seconds)` and `double seconds`, 30 values a second from 0 to 1.
- `enum StageMove { stands, perches, hangs, drifts, floats }`, `StageMove moveOf(Animal)`: perches have a branch or trunk in the picture, `gibbon` hangs, `dolphin`, `whale` and `swan` drift on the water, the flying and swimming ones float.
- Tests: an entry for every animal and no other; every box equals what the shipped picture shows (1 %); every level string belongs to the shipped sound (the script writes the size of the file it heard, the test compares); the loudest value of every call is 1.

### 2. The model

- `lib/stage/stage_model.dart`, `test/stage_model_test.dart`. `StageModel({bool calm})`: `hop()`, `call(CallLevels)`, `hush()`, `tick(double seconds)`, getters `time, level, lift, land, wind, rings, bits`.
- Tests: the level follows the call and falls to 0 after it; `hush` ends it; calm has a level and nothing else; a pause of a minute counts as 1/20 s; bits never exceed 60.

### 3. The layout

- `lib/stage/stage_layout.dart`, `test/stage_layout_test.dart`. `StageLayout(Size, EdgeInsets padding, StageBox, TextDirection)` gives `back, heart, name, fact (null when there is no room), tools (3), paw, previous, next, animal, feet`.
- Tests for ten sizes from 320x480 to 1280x800, both directions, all 153 boxes: inside the safe area, no two controls touch, targets of at least 48 px, the animal is clear of the name, the fact and the paw and at least 30 % of the height.

### 4. Look and painters

- `lib/stage/scene.dart` (`Scene.of(Animal)`: backdrop file, blades, colours of dust and leaves; 13 scenes, the sea has a shore and a deep one), `lib/stage/animal_painter.dart`, `lib/stage/scene_painters.dart`, `lib/stage/stage_picture.dart`.
- Tests: a scene and a file for every animal; every animal is painted within the screen in all moves (picture test over all 153, still and calling).

### 5. The page

- `lib/pages/stage_page.dart` replaces `lib/pages/animal_sound_page.dart`; `SPManager.getSoundPlayCount` and its setter go, the saved key is left alone.
- The tests of the old page move over. New ones: the first four lines of the review focus; no ad is asked for or shown, also with 14 saved visits; reduced motion.

### 6. Backdrops

- 12 landscapes from Gemini next to the savanna: `art/scenes/<name>.webp` (full size), `assets/scenes/<name>.webp` (2016x1134, quality 86), made by `scripts/art/scenes.py`.

### 7. Close the phase

- All tests, pictures of the stage in Turkish, Arabic and Hindi, a look at all 153 animals, size of the bundle, secret scan, push, report.
