# Phase 4 of 2.0: album, Today, games and gear

**Goal:** The four old tabs are gone. Every feature of 1.7.2 has a way from the map, in the look of wood, paper and leaves, and a child who comes from 1.7.2 finds everything where it was left.

**Architecture:** Five pages take the place of the tabs: `AlbumPage`, `TodayPage`, `GamesPage`, `AnimalListPage` (search) and `GearPage`. Shared parts lie in `lib/nature/`. The pages behind them (favourites, paintings, badges, day, week, settings, parents) keep their logic and their files. Providers and saved keys do not change.

**Tech stack:** Flutter 3.47, Provider, easy_localization; no new package, no new drawing.

**Spec:** `docs/superpowers/specs/2026-12-25-animal-sounds-2-design.md`. The sample `album_page.dart` in branch `design/2.0-ornek` shows the approved album.

## Global constraints

- No saved key is renamed, moved or deleted. The index of an animal is its identity.
- One place for an ad per page, kept from the start, 16 px from everything to tap; nothing moves when the ad arrives. Banner on album, Today, games list, favourites, quiz start, animal page and the list of animals. None on badges, which have the button for a hint.
- Our own promo card counts as an ad: while it is open on Today there is no banner. Which of the two it is gets decided once, before the page is seen, and stays until the page is left. When the card is closed, its place stays empty on that visit.
- The rules of the rating invitation and the promo card stay as they are: at most one per launch, days between them, none in a launch with a full-screen ad, the parent gate on "Rate". The names of their events stay, because 1.7.2 is being measured with them.
- A card counts as shown only when a parent can have seen it.
- The parent gate stands wherever it stands in 1.7.2.
- Texts come from the 8 translation files; a new word goes into all 8.
- Targets of at least 48 px; text may grow to 1.3 times; new files under 500 lines.

## Review focus

1. A child of 1.7.2 opened the page of an animal but never heard it: it is a sticker in the album, and the badges still count as before.
2. The card is below the edge of a small screen and the child leaves without scrolling: it was not shown, and comes again.
3. The promo card is closed: no banner appears under the finger.
4. The album is thrown quickly through all 12 homes: no memory is kept for pages far away, and no sticker stays empty.
5. A painting file was deleted outside the app: the album and "My pictures" still open.

## Tasks

### 1. A card is shown when it is seen

- `RatingInvitePlace.animalsTab` becomes `today`. `RatingInviteProvider.pageAppears` and `PromoProvider.pageAppears` only decide which card stands on the page; the new `seen()` of each saves the date, uses up the launch and sends `rating_invite_shown` or `promo_shown`. Calling it again does nothing.
- `lib/widgets/seen_card.dart`: `SeenCard({required ScrollController scroll, required VoidCallback onSeen, required Widget child})` calls `onSeen` once at least half of the child is inside the page.
- Heard sounds no longer ask for a list at its top: that rule kept the card from standing above what a child sees, and now it stands at the end.
- Tests: not seen, page left: nothing saved, comes again; scrolled into view: saved once; in view from the start: saved in the first frame; the dashboard keeps counting at once.

### 2. Today

- `lib/pages/today_page.dart`, `lib/today/*.dart`: sign, the animal of the day on the ground of its home with name, fact and row of prints for the streak (opens `DailyDiscoveryPage`), the week with its challenges on a board (opens `WeeklyChallengePage`), at the end the invitation or the promo card.
- Port `promo_card_test`, `rating_invite_card_test` and `rating_invite_sounds_test` from `MainNavigationPage` to `TodayPage`: every rule they hold stays in a test.

### 3. The album

- `lib/album/sticker.dart` (one picture per animal and state, drawn once and kept), `lib/album/album_layout.dart`, `lib/pages/album_page.dart`. A page per home, 12 index tabs at the side, on top the ways to favourites, pictures and badges. A found animal opens its stage; a missing one opens its home at the stop where it hides.
- Stickers of this page and its neighbours are kept, all others are let go.
- Tests: 153 animals, each once; found and missing from a saved record of 1.7.2; ten sizes, both directions; banner rules; speed with `tool/speed.dart`.

### 4. Games, list of animals, gear

- `lib/pages/games_page.dart`: four boards with a picture each, banner below. `lib/pages/animal_list_page.dart`: a search field that is always open and the 153 animals below it, in groups. `lib/pages/gear_page.dart`: remove ads, for parents, settings, sources of the sounds, about.
- Tests: every door, in Arabic and Turkish; the gate before the parents' page; the way to the purchase with and without ads.

### 5. Take the old pages away

- Delete `main_navigation_page.dart`, the four tabs, `collection_page.dart`, `search_page.dart` and what only they used. Words that no page uses any more go out of all 8 files.
- `test/upgrade_test.dart`: a complete record of 1.7.2 (favourites, discoveries, badges, week, streak, scores, statistics, invitation, promo card, settings, paintings, `remove_ads`) is opened by 2.0; every page shows it, and every key still holds what it held.
- `test/ways_test.dart`: every page of the app can be reached from the map.

### 6. Close the phase

- All tests, pictures in Turkish, Arabic and Hindi, speed of the album with and without a graphics card, size of the bundle, secret scan, push, report.

## Result (25 December 2026)

- 1233 tests pass, no error or warning from `flutter analyze`.
- Every page can be reached from the map (`test/ways_test.dart`), a complete record of 1.7.2 opens with everything in its place (`test/upgrade_test.dart`).
- The bundle has 87.1 MB (87.0 after phase 3, 110 before 2.0).
- Speed on the emulator: the album is as fast as the plain list of animals, 49 to 51 against 47 to 50 frames a second with the graphics card and 27 to 32 against 26 to 28 without it (there the rests between two swipes still counted). The sample of the album had 4 without the card. The computer was busy during the first of the two: pages without any change since phase 3 gave 53 to 56 instead of 60.
- Not measured: a real weak phone.
