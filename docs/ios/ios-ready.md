# Animal Sounds on iOS: where it stands

1 January 2027. **Not built.** No line of this was compiled by Xcode or run on an iPhone; what is said here was proven by the analyzer and the tests on a Windows computer, or read in the sources of the plugins. Branch `feat/ios-ready`, cut from `feat/2.0-kolay`. It is not merged before somebody can build it.

## What the app does on iOS now

Each line has a test in `test/ios_ready_test.dart` that runs on Android and iOS; on Android nothing changed.

| Part | On iOS | Comes back by |
|---|---|---|
| Ads | None is asked for. Gifts (hint, another chance, double score) are free, as for a parent who bought the ad removal | Units in `AdUnits.ios` (`lib/services/ad_units.dart`) |
| Ad removal and "Restore purchases" | Not offered: there is nothing to remove | The same place |
| Rate, share, card for Animal Match | Not offered: there is no App Store page | The number in `ExternalLinks._appStoreIds` (`lib/services/external_links.dart`) |
| Invitation to rate, promo card on "Today" | Never shown, as before | `rating_invite_provider.dart` and `promo_provider.dart` name Android; to be decided then |
| Microphone on the stage | Not offered: the recorder is written in Kotlin | `AudioRecorderService.isSupported` |
| "System volume" in the settings | Not offered: iOS has no such panel | – |
| Reminders | The start asks for no permission; switching a reminder on does, and the answer counts. At most 2 wait, iOS allows 64. They are not exact alarms on either system | – |

All 28 pages fit on an iPhone SE, an iPhone with a notch, an iPad mini held sideways and a 13 inch iPad, in German and Arabic, and each page outside the board of the start page shows a way back below the notch (`test/ios_screens_test.dart`).

## Our four platform channels

| Channel | On Android | On iOS today | What iOS would need |
|---|---|---|---|
| `…/focus` (`SoundFocus.kt`) | Takes the right to be heard; a call or another app ends the sound | Missing. Every sound may play. Dart ends its own sounds when a page is left | `AVAudioSession` with its interruption notification, or the audio context of audioplayers alone. To be tried: what happens when a call ends |
| `…/links` (`MainActivity.kt`) | Opens a web or store address | Missing. The privacy policy cannot be opened; the page says so and shows the address. **This must be solved before a release**, the policy has to be reachable in the app | `UIApplication.open`, a few lines of Swift, or the package url_launcher |
| `…/voices` (`Voices.kt`) | Plays the recorded voice from the assets of Android and fetches other languages from Google Play | Missing. The phone's own voice reads | The recordings lie in `android/app/src/main/assets` and are in no iOS build. All eight languages take about 120 MB. Either all in the app, or on-demand resources, and a player in Swift |
| `…/recorder` (`MainActivity.kt`) | Records the child's voice into a temporary file | Missing and therefore hidden | `AVAudioRecorder` and the text `NSMicrophoneUsageDescription` in eight languages |

## Purchases, once there are ads

- The app uses only the shared interface of `in_app_purchase`; the class for the store needs no change.
- Its start asks the store for past purchases. With StoreKit 2, which the plugin uses, this reads `Transaction.currentEntitlements` and shows no password window (read in in_app_purchase_storekit 0.4.17).
- A refund is taken back after two starts without the purchase, as on Android.
- The product `remove_ads` has to be made in App Store Connect. Prices come from the store.

## Texts that name Google Play

None of them can be seen on iOS as long as the parts above are hidden. With ads or a store page they need a form without Google, in eight languages:

`one_time_note`, `restore_nothing_found` (Google account), `store_unavailable`, `purchase_pending`, `rating_invite_title`, `more_apps_note`.

The privacy page speaks only of Android and needs a part for iOS.

## The `ios` folder, as it is

Nothing was changed in it.

- Bundle id: the example `com.example.animalSoundsFlutter`. Permanent once registered, so it is a decision.
- Smallest iOS: 11.0 in the project and in `AppFrameworkInfo.plist`. Firebase and the upload rules from April 2027 want 15.0.
- Name under the icon: "Animal Sounds Flutter", in no other language. `CFBundleLocalizations` is missing, so the App Store would list English only, and the system windows would speak English.
- Missing in `Info.plist`: `NSMicrophoneUsageDescription` (with the recorder), `GADApplicationIdentifier` and the SKAdNetwork list (with ads; to be checked whether the ad library closes the app at its start without the identifier even when no ad is asked for), `ITSAppUsesNonExemptEncryption`.
- `AppDelegate.swift` is the old form with `@UIApplicationMain` and without scenes. Apps built with the iOS 27 SDK need the scene life cycle.
- No `Podfile`, no privacy manifest, no `GoogleService-Info.plist`. Without the last one Firebase does not start; the app catches that and runs without measuring and crash reports.
- Icon: the present one, 1024 pixels without transparency. The start screen is Flutter's empty one; the app draws its own on Android only (`flutter_native_splash` has `ios: false`).
- iPhone and iPad are both switched on. An iPhone may be turned in `Info.plist`, the app itself keeps phones upright.

## Packages

All that the app uses support iOS, with these smallest versions in the releases we have now: Firebase (core, analytics, crashlytics) 15.0; google_mobile_ads 13.0; in_app_purchase_storekit 13.0; audioplayers, package_info_plus, path_provider, share_plus, shared_preferences 12.0; app_settings, flutter_local_notifications 11.0; flutter_tts 8.0. No newer release is needed for iOS 15. app_settings opens the settings of the app on iOS, but no panel.

To be tried on a device: flutter_tts is asked for a language without a country ("de"), the share window of an iPad gets its place from the row that was tapped, sounds play although the switch at the side is on silent.

## Decisions that are still open

What each choice would mean for this app:

- **Ads on iOS.** Apple's rules for apps made mainly for children rule out third-party ads, with a narrow exception for reviewed, contextual ones. Without ads nothing more is to be done here, but the app then earns nothing on iOS: a price, a purchase for more content, or nothing are the ways left. With ads the app needs units, an identifier in `Info.plist`, the privacy labels and a proof that the exception holds.
- **Measuring.** Firebase Analytics falls under the same rule. Without it the switch is one place, `_initFirebase` in `lib/main.dart`; Crashlytics is a separate question.
- **Bundle id and name** in the App Store.
- **Recorded voice:** all languages in the app, parts that are fetched, or the phone's voice at first.
