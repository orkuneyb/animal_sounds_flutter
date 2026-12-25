# 2.0, phase 5: before the release

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 2.0 can be handed over: a family that updates from 1.7.2 loses nothing, every screen and language holds, the store has new pictures, and what is left is written down.

**Architecture:** No new feature. The version becomes 2.0.0 (18). An update is tried with real packages on the own emulator. The tool that takes the store pictures learns the new pages.

**Tech stack:** Flutter 3.47, Android emulator `animalsounds_api36`, `scripts/store_assets`.

**Spec:** `docs/superpowers/specs/2026-12-25-animal-sounds-2-design.md`

## Global constraints

- Nothing goes to Google Play: no draft, no upload, no store text. The owner is asked for each of them.
- The branch does not merge into `master`.
- Packages for the trials are signed with the public debug key of Android. The signed packages in `_releases` are not touched.
- 2.0 is not proposed for release before the rating invitation and the promo card of 1.7.2 were measured for a few weeks.
- Pictures for the store show the app as it is. No new picture generator; app pictures come from the test harness.

## Review focus

1. A reminder that 1.7.2 planned is tapped after the update: the app opens on the map.
2. The app is closed by the system while a child is on the stage, and opened again: it starts on the map, nothing is lost.
3. The update arrives while `remove_ads` was bought: no banner in the first frame of the map.
4. A phone without a network: no page waits for an ad, and the place of the banner stays free.
5. The phone turns off animations: the map still turns to every home.

## Tasks

### 1. Version and update

- `pubspec.yaml`: `2.0.0+18`. Every test that reads the version follows.
- Build 1.7.2 from `origin/master` in a temporary worktree and 2.0 from this branch, both with the debug key. On the emulator: install 1.7.2, hear three animals, mark a favourite, finish a painting, play a quiz, open the day; keep `shared_prefs`; update with `adb install -r`; compare every key and look at album, Today, favourites, paintings and badges.
- Pass: no key of 1.7.2 is missing or changed except those that count on, and no error in the log.

### 2. A whole round on the emulator

- 2.0 from the first start: parent notice, map, a home, stage, back (full-screen test ad after ten stages), games, album, gear. With and without a network, in Turkish and Arabic, phone upright and tablet both ways.
- Pass: no error in the log, no ad on the stage or in a running game, one ad on each other page.

### 3. Screens and languages

- `test/every_screen_test.dart`: every page of `ways_test.dart` on 360x640, 640x360 and 800x1280 in all 8 languages, with a bar of the system: no overflow, no exception. Pages that already have such a test are left out.

### 4. Pictures for the store

- `scripts/store_assets/capture_test.dart` takes the new pages; `copy.json` gets words for them in 8 languages; `compose.py` makes phone and tablet pictures and the feature graphic. The result stays in `build/store_assets` until the owner says yes.

### 5. Handing over

- Release notes in 8 languages as a draft in `docs/release-notes/2.0.0.md`, the open questions and the way back to 1.7.2.
- A fresh reviewer reads the whole branch; what is found gets fixed.
- All tests, `flutter analyze`, size of the bundle, secret scan, push, report.

### 6. Ads (added by the portfolio session on 25 December)

- The rewarded unit of this app, asked for only by the quiz and the badges.
- Breaks on the way back from the stage to the album and to the list.
- `google_mobile_ads` 9.3.0 with `AgeRestrictedTreatment.child`, in a commit of its own.
- Pictures of the pages with their banner in Turkish, German and Arabic.

## Result

All six tasks are done. What was tried, found, fixed and left open stands in `docs/release-notes/2.0.0-hazirlik.md`. Nothing went to Google Play, and the branch did not merge into `master`.
