# Animal Sounds - Children's Learning App

A feature-rich educational Flutter application designed to help children (ages 2-6) discover and learn about animals through interactive experiences, games, and creative activities.

<p align="center">
  <img src="assets/icon/icon.png" width="150" alt="App Icon">
</p>

## Features

### Core
- **153 Animals** - Every one with a sound and playback controls (about half of the sounds are AI-generated and credited as such, most of the others are recordings)
- **Animal Info Pages** - Descriptions, size, weight, lifespan, habitat, diet, fun facts
- **Text-to-Speech** - All content is narrated in every supported language
- **Planet Map** - A small planet turned by a finger, with the 12 homes of the animals on it
- **Homes** - A walk through each home; animals hide until a child taps them, and stay out once found
- **Stage** - The animal stands in its landscape and moves to its own voice
- **Search** - All animals in one list, by name or by group (Farm, Wild, Birds, Water, Tiny)

### Games & Activities
- **Quiz Mode** - 5-question quizzes with hints, extra lives, and double score (rewarded ads)
- **Guess the Sound** - Endless mini-game with high score tracking
- **Animal Comparison** - Compare two animals side by side (size, weight, lifespan)
- **Finger Painting** - Draw and color with 12 colors, 3 brush sizes, save to gallery
- **Voice Recorder** - "You Try!" - Kids record themselves imitating animal sounds

### Engagement & Progression
- **Daily Animal Discovery** - A new animal to discover every day with streak tracking
- **Sticker Album** - A page for each home; every animal found becomes a sticker
- **20 Achievements** - Badges across 5 categories with confetti celebrations
- **Weekly Challenges** - 3 rotating challenges per week
- **Local Notifications** - Daily reminders and streak alerts

### Monetization
- **Banner Ads** - One per page, with its place kept from the start; none on the stage or in a running game
- **Interstitial Ads** - Only on the way back to the map or out of a finished game, at least 3 minutes apart
- **Rewarded Ads** - Optional ads for quiz hints, extra lives, double score and hints for badges

### Other
- **Parent Dashboard** - Math-gated usage statistics and learning progress
- **8 Languages** - English, Turkish, Russian, Portuguese, Hindi, Spanish, Arabic, German
- **Offline Support** - All features work without internet
- **Natural Look** - Wooden signs, log slices and paw prints instead of tabs and menus

## Screenshots

<p align="center">
  <img src="playconsole-ss/1.jpeg" width="180" alt="Animals Tab">
  <img src="playconsole-ss/2.jpeg" width="180" alt="Animal Sound">
  <img src="playconsole-ss/3.jpeg" width="180" alt="Animal Info">
  <img src="playconsole-ss/4.jpeg" width="180" alt="Quiz">
</p>

<p align="center">
  <img src="playconsole-ss/5.jpeg" width="180" alt="Sound Guess Game">
  <img src="playconsole-ss/6.jpeg" width="180" alt="Explore Tab">
  <img src="playconsole-ss/7.jpeg" width="180" alt="Daily Discovery">
  <img src="playconsole-ss/8.jpeg" width="180" alt="Collection">
</p>

<p align="center">
  <img src="playconsole-ss/9.jpeg" width="180" alt="Games Tab">
  <img src="playconsole-ss/10.jpeg" width="180" alt="Compare">
  <img src="playconsole-ss/11.jpeg" width="180" alt="Coloring">
  <img src="playconsole-ss/12.jpeg" width="180" alt="Profile Tab">
  <img src="playconsole-ss/13.jpeg" width="180" alt="Achievements">
</p>

## Architecture

```
lib/
  main.dart                    # App entry, providers, theme
  models/                      # Data models (Animal, Achievement, Discovery, etc.)
  pages/
    map_page.dart              # The planet with the 12 homes; every way starts here
    animal_home_page.dart      # A walk through one home
    stage_page.dart            # An animal in its landscape, moved by its own voice
    album_page.dart            # The stickers of the animals that were found
    today_page.dart            # Animal of the day and the week
    games_page.dart            # The four games
    animal_list_page.dart      # All animals, with search
    gear_page.dart             # Everything for parents
    animal_info_page.dart      # Detailed animal information
    quiz_page.dart             # Quiz with rewarded ad integration
    sound_guess_game_page.dart # Endless sound guessing game
    compare_page.dart          # Side-by-side animal comparison
    coloring_page.dart         # Finger painting canvas
    daily_discovery_page.dart  # Daily animal with streak
    weekly_challenge_page.dart # Weekly challenges
    parent_dashboard_page.dart # Usage statistics
    gallery_page.dart          # Saved paintings
  map/ home/ stage/ album/     # What the pages of the same name are drawn from
  today/ games/ nature/        # and the wooden parts they share
  providers/                   # State management (Provider + ChangeNotifier)
  repositories/                # Data sources (animals, categories, quiz questions)
  services/                    # Ad service, notification service, audio recorder
  widgets/                     # Reusable UI components
  utils/                       # Colors, styles, helpers
```

## Tech Stack

- **Flutter** 3.35+
- **State Management** - Provider
- **Localization** - easy_localization (8 languages)
- **Audio** - audioplayers, flutter_tts
- **Ads** - google_mobile_ads (banner, interstitial, rewarded)
- **Notifications** - flutter_local_notifications
- **Storage** - shared_preferences, path_provider
- **Design** - Material 3 with Google Fonts (Nunito)

## Installation

The app is available on Google Play:

https://play.google.com/store/apps/details?id=com.devork.animalsounds

## Development Setup

1. Clone the repository:
```bash
git clone https://github.com/orkuneyb/animal_sounds_flutter.git
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

4. Build release APK:
```bash
flutter build apk --release
```

## Supported Languages

| Language | Code | Native Name |
|----------|------|-------------|
| English | en-US | English |
| Turkish | tr-TR | Turkce |
| Russian | ru-RU | Russkiy |
| Portuguese | pt-BR | Portugues |
| Hindi | hi-IN | Hindi |
| Spanish | es-ES | Espanol |
| Arabic | ar-SA | Al-Arabiyya |
| German | de-DE | Deutsch |

## Developer

Developed by DevOrk

## Contact

- Email: orkuneyb@gmail.com
- Website: https://orkuneyuboglu.com

---

<p align="center">
  Made with care for children's education
</p>
