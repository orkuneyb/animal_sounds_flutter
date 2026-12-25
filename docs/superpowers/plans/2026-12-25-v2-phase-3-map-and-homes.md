# Phase 3 of 2.0: the planet, the homes and the ad break

**Goal:** The app opens on the planet. A child turns it, walks into one of the 12 homes, finds its animals and comes back; on the way back, now and then, a full-screen ad.

**Architecture:** `lib/map/` holds the planet and the walk, `lib/home/` one home, `lib/services/ad_breaks.dart` the rules of the full-screen ad. As on the stage, layouts and models know no widgets, painters draw, pages put them together. The map replaces `MainNavigationPage` as the first page; until phase 4 its buttons open the old tabs as pages of their own, so no feature is out of reach.

**Tech stack:** Flutter 3.47, Provider, `Canvas.drawVertices`, `Canvas.drawAtlas`; Gemini and Pillow for the hiding places.

**Spec:** `docs/superpowers/specs/2026-12-25-animal-sounds-2-design.md`. The sample in branch `design/2.0-ornek` (`map_planet.dart`, `home_page.dart`) shows the approved look; its code is rebuilt behind tests.

## Global constraints

- `AnimalHome` keeps its values and every animal keeps its home: weekly challenges read them. The order of the walk is a list of its own.
- An animal is found once its sound was heard **or** its page was opened (`soundListened || infoVisited || discoveredAt != null`). Badges keep their stricter rule.
- One banner per page, its place kept from the start, 16 px from everything to tap, never above content, nothing moves when it arrives. On the map it stands in front of the sky.
- The full-screen ad comes only on the way from a home to the map and when an end screen of a game is left, after 10 animals or 2 finished games, at least 3 minutes after the last full-screen ad of any kind. Never at the start, on leaving the app, on the stage or during a game. The numbers stand in one place.
- An ad is asked for only when one may soon be due.
- `MediaQuery.disableAnimationsOf`: nothing moves on its own, the planet jumps instead of turning.
- Targets of at least 48 px; new files under 500 lines; drawings only from Gemini.

## Review focus

1. The child leaves a home and taps the map at once while the ad opens: no second home opens below it.
2. The ad is due but not loaded: the way back is not held up, the counts stay, the next break tries again.
3. The planet is thrown several times round in either direction: the name on the sign, the home that opens and the drawing agree.
4. The phone's clock was turned back: ads do not stop for ever, nor come one after the other.
5. An animal is found on the stage by a step to a neighbour of another stop: it stands in the open when that stop is reached.
6. 320x480 with a banner and a navigation bar of 48 px, the longest name, large text: nothing overlaps.

## Tasks

### 1. The rules of the ad break

- Create `lib/services/ad_breaks.dart`, `test/ad_breaks_test.dart`; change `AdService`, `main.dart`, `test/layout_harness.dart`, `StagePage`, `quiz_page.dart`, `sound_guess_game_page.dart`.
- `class AdBreaks { static const animalsNeeded = 10, gamesNeeded = 2, animalsAhead = 3, gamesAhead = 1; static const leastWait = Duration(minutes: 3); void animalShown(); void gameFinished(); void take({VoidCallback? then}); }`. Saved under `ad_breaks` as `{animals, games}`. `then` runs once, after the ad or at once.
- `AdService`: `DateTime? lastFullScreenAd` for both kinds replaces the field `fullScreenAdShown` (which becomes a getter); a closed interstitial no longer asks for the next one.
- `StagePage` counts every animal it shows once per showing, not per tap. A quiz and a sound game count when they end; both ways out of the end screen (again, back) call `take`.
- The wait also starts with the app: 10 animals saved yesterday bring no ad in the first 3 minutes of today. "Again" starts the new round and its sound only in `then`.
- Tests: no ad after 9 animals, one after 10, counts start again after it; 2 games, asked for when the first ends; 2 minutes 59 and 3 minutes after the start, after an interstitial and after a rewarded ad; a clock turned back; not loaded: `then` runs, counts stay; nothing is asked for before 7 animals; ads removed: nothing asked for, nothing counted against the child later; counts survive a new start.

### 2. The walk

- Create `lib/map/walk.dart`, `test/walk_test.dart`; `DiscoveryProvider.isFound(int)` and `foundOf(Iterable<Animal>)`.
- `const walk = [house, farm, city, meadow, lake, forest, jungle, savanna, desert, sea, mountain, ice]`; `class Stop { Scene scene; List<Animal> animals; }`; `List<Stop> stopsOf(AnimalHome)`: at most 6 animals, stops of a home as even as possible, the sea first above and then under water.
- Tests: all 12 homes once; each of the 153 animals on exactly one stop of its own home; 1 to 6 per stop; sizes within a scene differ by at most 1; a record of 1.7.2 with only `infoVisited` counts as found.

### 3. The planet as a drawing, and its speed

- Create `lib/map/map_layout.dart`, `lib/map/planet_model.dart`, `lib/map/planet_painter.dart` with tests, and `assets/lands/<home>.webp` (the 12 small Gemini scenes of the sample). Then measure on the own emulator, release build, with and without a graphics card, while nothing else renders on this computer. Target without one: the plain list (23 to 26 frames a second). If it stays clearly below, stop and write.
- Measured on 2026-12-25 with `tool/speed.dart` (three rounds, release build): with a graphics card the list, the map and the stage all run at 60 frames a second. Without one the list runs at 42 to 44, the map at 30 to 35, the stage at 33 to 35 (before the tidy-up below: 27 to 40 and 21 to 26). The list itself is faster than when the target was written, so the map is above the number of the target and below the list of the same run. It is no reason to stop. A real weak phone has not been tried yet; that belongs to phase 5.
- What helped: no pixel is painted twice (the sky ends at the ground, the colours behind a landscape go once its picture is there), the grass is one mesh instead of a path per blade, the clouds are stamps, and pictures shown larger than they are use the cheap filter.
- `MapLayout(Size, EdgeInsets, {bool banner})`: `search, settings, banner, land (where drawings stand), centre, radius, sign, shelf (3)`. `PlanetModel`: `turn`, `home`, `drag`, `letGo`, `turnTo`, `homeAt(Offset)`, which knows nothing near the banner. In portrait a phone is too narrow for the banner between the two corner buttons, so it takes the row below them.
- The ground does not change while only the animals hop: it is one mesh with a colour per corner, made once; prints are one atlas call; only homes near the top are loaded and drawn. Clouds are one stamp.
- Tests: ten sizes, both directions, with and without a banner; the banner grown by 16 px misses both corner buttons, the sign, the shelf and every point for which `homeAt` names a home; sign, tap and drawing agree after many turns either way.

### 4. The map page

- Create `lib/map/shelf.dart`, `lib/pages/map_page.dart` with tests.
- A tap on the top home or its sign opens it, a tap on a neighbour turns to it. Screen readers get the sign as a button and "increase" and "decrease" for the next and the last home.
- `/homePage` shows `MapPage`; search opens the list of all animals, the shelf the old tabs, the gear the old profile page.
- Tests: every door; the ad break on the way back from a home, by the wooden button and by the back gesture alike, and nowhere else; back on the map leaves the app without an ad; the old tests of the banner's place.

### 5. The hiding places

- Gemini, flat magenta behind: green bush, ferns, reeds, snow mound, boulder, desert rocks, coral, wave; bush and dry grass from the sample. `art/props/*.webp` (the sheets), `scripts/art/cutouts.py` (also cuts the lands), `assets/props/<name>.webp`.
- `Scene.hides`: the file of its hiding place. Test: every scene has one, with clear corners.

### 6. A home

- Create `lib/home/home_layout.dart`, `lib/home/home_model.dart`, `lib/home/home_painters.dart`, `lib/pages/animal_home_page.dart`, with tests for each.
- `HomeLayout(Size, EdgeInsets, TextDirection)`: `back, sign, count, dots, List<Rect> places(int animals)`; `HomeModel({bool calm})`: `time`, `tick`, `show(int id, {bool found})`, `double out(int id)` (0 hidden, 1 in the open).
- `AnimalHomePage(home, {start})`: `PageView` of stops, the landscape glides along, a tap opens `StagePage(animal, animals: the home's)`, `PageBanner` in a strip below.
- Tests: ten sizes and both directions; names of found animals are shown, others have a paw; a tap opens the right animal in every stop; the found animal comes out on return; dots and count; banner rules through `banner_place_test.dart`.

### 7. Close the phase

- All tests, pictures of the map and three homes in Turkish, Arabic and Hindi, all 153 animals hidden and found, speed in the app itself on the emulator with and without a graphics card, size of the bundle, secret scan, push, report. The report names our reading of "leaving the end screen" (again counts too), the ad units that would separate the pages in AdMob, and that until phase 4 the rating invitation and the promo card stand only on the old tabs.
- Measured on 2026-12-25 with `tool/speed.dart` (release build, emulator with 2 cores and 2 GB, three rounds each). With a graphics card every page runs at 59 to 60 frames a second; one value was 54. Without one: list 40 to 45, map 30 to 40, a home whose animals hide 35 to 38, walking through a home 30 to 34, a home whose animals were found 36 to 38, stage 32 to 36. No page is as fast as the list there, none is far below it. A real weak phone has not been tried; that belongs to phase 5.
- Until then the emulator without a graphics card died with a segmentation fault as soon as a finger walked through a home, every time and with both software renderers it offers. Leaving out one drawn part after the other showed the cause: the soft shadow below each animal, a radial gradient, while it passed the edge of the screen. The fault is the emulator's; with a graphics card the pages never failed. Still, the shadow and the dust are now drawn once and copied (`lib/nature/soft_spot.dart`), which also costs less, and `soft_spot_test.dart` keeps gradients out of everything that moves in a home or on the stage. After that all three rounds ran to their end.
