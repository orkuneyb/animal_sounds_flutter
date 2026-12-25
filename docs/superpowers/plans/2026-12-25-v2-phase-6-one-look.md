# 2.0, phase 6: one look for every page

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Every page and every window looks like the map, the stage and the album. Nothing of the old look is left.

**Why:** The owner on 25 December: "Evet, üç sayfayı da yeni tasarıma uydur bütün sayfalar yeni tasarım ile olmalı". This replaces the sentence of the design that these pages stay as they are.

**Architecture:** One theme (`natureTheme`) dresses every Material part: windows, messages, buttons, switches, the time picker. A few shared parts in `lib/nature` do the rest: the frame of a page, a tile, a large button, a bar that fills, a question, a message. The pages only arrange them.

**Spec:** `docs/superpowers/specs/2026-12-25-animal-sounds-2-design.md`

## Global constraints

- Only the look changes: rules of the games, saved keys, the purchase, the parent gate, place and number of the ads stay. 16 dp between a banner and anything to tap, 32 dp below the start button of the quiz.
- No page gets a banner that had none.
- The canvas of the painting page does not get smaller on any screen.
- Letters stand out from their ground by at least 4.5:1, everything to tap is at least 48 dp.
- The pages for parents are calm: a sign as the title, plain sheets, readable text. The purchase page has no word and no ornament that pushes.
- No new texts, no new sounds. New pictures only with Gemini, and only if those at hand do not do. The bundle grows by less than 1 MB.
- 8 languages, Arabic from the right, small, long and tablet screens, turned, and next to another app.

## Review focus

1. A window opens on a low screen next to another app: every button can be reached.
2. Arabic: the bar of the quiz, the arrows and the swipe of the favourites run from the right.
3. A long name (German, Russian) on a sign, a tile and a button is not cut.
4. A colour that says right or wrong is never alone: the check and the cross stay.
5. A parent who looks for the way back from a purchase finds it at the usual place.

## Tasks

### 0. What must stay, and the ground for the rest

- `test/look/must_stay_test.dart`: the place of the canvas on four screens, the pages with a banner, the size of the letters of a question. It passes before anything changes.
- `lib/nature/theme.dart`: `ThemeData natureTheme()`, used by the app and by both test harnesses.
- `lib/nature/`: `PaperPage`, `PaperTile`, `BoardButton`, `FillBar`, `askOnPaper`, `showNote`.
- `test/look/new_look_test.dart`: every page of `test/look/pages.dart` stands on a known ground, has the wooden sign, no app bar, letters of at least 4.5:1 and room for a finger. Pages that are not done yet stand in a list that gets shorter with every group. A second test reads the sources: nobody uses the old colours.

### 1. Animal info, favourites, start of the quiz

### 2. Quiz with its result, guess the sound, compare

### 3. Painting, gallery, badges, challenges of the week, animal of the day

### 4. Settings, dashboard for parents, removal of ads, credits

### 5. Windows

Parent gate, rating invitation, promo card, badge won, leaving a painting, voice recorder, questions before something is deleted, the message about a link, the rewarded button, the reminder offer, the About window, the time picker, the picture in full size. Then the old colours and styles are deleted.

Each group: first the test, then the pages; pictures in Turkish, Arabic and Hindi looked at; all tests; one commit; push to `feat/2.0`.

### 6. Closing

- A fresh reviewer reads the branch. All tests, `flutter analyze`, size of the bundle, secret scan.
- Pictures for the store again. Update from 1.7.2 with the last package.
