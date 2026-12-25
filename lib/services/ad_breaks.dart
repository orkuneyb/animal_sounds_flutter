import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_service.dart';

/// Decides when a full-screen ad comes. All of its numbers stand here.
///
/// The pages count what a child has seen and played, and offer a break where
/// nothing is interrupted: on the way from a home back to the map, from an
/// animal back to the album or the list, and when the end screen of a game is
/// left. Most of these breaks pass without an ad.
///
/// There is never one at the start of the app, on leaving it, on the stage of
/// an animal or in the middle of a game.
class AdBreaks {
  AdBreaks({DateTime Function() clock = DateTime.now})
      : _now = clock,
        _started = clock() {
    _load();
  }

  /// One ad after so many animals shown or games finished.
  static const int animalsNeeded = 10;
  static const int gamesNeeded = 2;

  /// The least time between two full-screen ads of any kind, and between the
  /// start of the app and the first one.
  static const Duration leastWait = Duration(minutes: 3);

  /// An ad is asked for when only so many are missing, so that it is there in
  /// time and few requests are wasted.
  static const int animalsAhead = 3;
  static const int gamesAhead = 1;

  /// Nor is it asked for before only so much of the wait is left: many visits
  /// end earlier, and the ad would be thrown away with them.
  static const Duration waitAhead = Duration(minutes: 1);

  static const String _key = 'ad_breaks';

  final DateTime Function() _now;
  final DateTime _started;

  /// Null until the saved counts were read.
  SharedPreferences? _prefs;
  int _animals = 0;
  int _games = 0;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final saved =
          jsonDecode(prefs.getString(_key) ?? '{}') as Map<String, dynamic>;
      final animals = saved['animals'] as int? ?? 0;
      final games = saved['games'] as int? ?? 0;
      _animals += animals;
      _games += games;
    } catch (error) {
      debugPrint('The counts of the ad breaks could not be read: $error');
    }
    _prefs = prefs;
  }

  /// Another animal stands on the stage. Its further calls do not count.
  void animalShown() => _count(animals: 1);

  void gameFinished() => _count(games: 1);

  void _count({int animals = 0, int games = 0}) {
    if (AdService().adsDisabled) return;
    _set(_animals + animals, _games + games);
    final soon = _animals >= animalsNeeded - animalsAhead ||
        _games >= gamesNeeded - gamesAhead;
    if (soon) _ask();
  }

  void _set(int animals, int games) {
    _animals = animals;
    _games = games;
    _prefs?.setString(_key, jsonEncode({'animals': animals, 'games': games}));
  }

  void _ask() {
    if (!_past(leastWait - waitAhead)) return;
    AdService().createInterstitialAd().catchError((Object error) {
      debugPrint('No full-screen ad was asked for: $error');
    });
  }

  bool get _due => _animals >= animalsNeeded || _games >= gamesNeeded;

  /// Whether the last ad, or the start, is [wait] ago. A clock turned back
  /// lies before it; that must not stop the ads for ever.
  bool _past(Duration wait) {
    final last = AdService().lastFullScreenAd ?? _started;
    return _now().difference(last).abs() >= wait;
  }

  /// When the ad now opening was called.
  DateTime? _called;

  /// True for the moment between the call of an ad and its picture: the page
  /// is still there, but a tap on it would open something below the ad. Never
  /// true for long, even if the ad does not report back.
  bool get adOpens {
    final called = _called;
    return called != null &&
        _now().difference(called).abs() < const Duration(seconds: 4);
  }

  /// A page offers a break. [then] runs once: when the ad is closed, or at
  /// once if none comes. Whatever makes a sound belongs into it. While an ad
  /// opens, a further call is a second tap and does nothing.
  void take({VoidCallback? then}) {
    if (adOpens) return;
    final ads = AdService();
    if (_due && _past(leastWait) && ads.isInterstitialAdReady) {
      _called = _now();
      ads.showInterstitialAd(
        onAdShown: () => _set(0, 0),
        onAdClosed: () {
          _called = null;
          then?.call();
        },
      );
      return;
    }
    if (_due) _ask();
    then?.call();
  }
}
