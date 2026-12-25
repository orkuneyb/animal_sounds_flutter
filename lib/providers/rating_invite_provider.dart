import 'dart:convert';

import 'package:animal_sounds_flutter/models/promo_record.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What is saved about the invitation to rate the app, and the rules that
/// follow from it. Every rule gets the time from outside.
@immutable
class RatingInviteRecord {
  const RatingInviteRecord({
    this.daysOpened = 0,
    this.lastDayOpened,
    this.timesShown = 0,
    this.lastShown,
    this.waitDays = 0,
    this.closed = false,
  });

  /// The record of a phone that had the app before the invitation existed.
  ///
  /// Five openings stand for the days that were not counted then. Google's own
  /// review card counts as one showing, with a longer wait after it.
  factory RatingInviteRecord.fromOlderVersion({
    required int appOpens,
    DateTime? googleCardAskedAt,
  }) {
    return RatingInviteRecord(
      daysOpened: appOpens >= 5 ? daysNeeded : 0,
      timesShown: googleCardAskedAt == null ? 0 : 1,
      lastShown: googleCardAskedAt,
      waitDays: googleCardAskedAt == null ? 0 : _waitAfterGoogleCard,
    );
  }

  factory RatingInviteRecord.fromJson(Map<String, dynamic> json) {
    return RatingInviteRecord(
      daysOpened: json['daysOpened'] as int? ?? 0,
      lastDayOpened: DateTime.tryParse(json['lastDayOpened'] as String? ?? ''),
      timesShown: json['timesShown'] as int? ?? 0,
      lastShown: DateTime.tryParse(json['lastShown'] as String? ?? ''),
      waitDays: json['waitDays'] as int? ?? 0,
      closed: json['closed'] as bool? ?? false,
    );
  }

  /// The saved record, or null before the first one was saved.
  static RatingInviteRecord? saved(SharedPreferences prefs) {
    final json = prefs.getString(_key);
    return json == null
        ? null
        : RatingInviteRecord.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  static const String _key = 'rating_invite';

  /// On how many different days the app must have been opened.
  static const int daysNeeded = 3;

  /// Days to wait after the first, second and third showing, and after every
  /// later one.
  static const List<int> _waits = [14, 30, 60, 90];

  static const int _waitAfterGoogleCard = 30;

  /// Different days on which the app was open; counted up to [daysNeeded].
  final int daysOpened;

  /// The newest day counted, as midnight UTC of its date.
  final DateTime? lastDayOpened;

  final int timesShown;

  /// When the invitation was last on the screen.
  final DateTime? lastShown;

  /// How many days after [lastShown] the next one may come.
  final int waitDays;

  /// True once the store was opened: no invitation comes any more.
  final bool closed;

  /// Counts the day of [now], if it is later than the days counted so far.
  RatingInviteRecord openedOn(DateTime now) {
    final day = DateTime.utc(now.year, now.month, now.day);
    final last = lastDayOpened;
    if (openedOnEnoughDays) return this;
    if (last != null && !day.isAfter(last)) return this;
    return _with(daysOpened: daysOpened + 1, lastDayOpened: day);
  }

  bool get openedOnEnoughDays => daysOpened >= daysNeeded;

  /// Whether the days and the waiting time allow an invitation. A clock that
  /// was turned back lies before [lastShown] and allows none.
  bool isDue(DateTime now) {
    if (closed || !openedOnEnoughDays) return false;
    return daysHavePassed(waitDays, since: lastShown, now: now);
  }

  RatingInviteRecord shown(DateTime now) {
    final times = timesShown + 1;
    return _with(
      timesShown: times,
      lastShown: now,
      waitDays: _waits[times.clamp(1, _waits.length) - 1],
    );
  }

  /// "Later" was chosen: the waiting time starts again from [now].
  RatingInviteRecord postponed(DateTime now) {
    final last = lastShown;
    return last != null && last.isAfter(now) ? this : _with(lastShown: now);
  }

  RatingInviteRecord closedForGood() => _with(closed: true);

  RatingInviteRecord _with({
    int? daysOpened,
    DateTime? lastDayOpened,
    int? timesShown,
    DateTime? lastShown,
    int? waitDays,
    bool? closed,
  }) {
    return RatingInviteRecord(
      daysOpened: daysOpened ?? this.daysOpened,
      lastDayOpened: lastDayOpened ?? this.lastDayOpened,
      timesShown: timesShown ?? this.timesShown,
      lastShown: lastShown ?? this.lastShown,
      waitDays: waitDays ?? this.waitDays,
      closed: closed ?? this.closed,
    );
  }

  Map<String, dynamic> toJson() => {
        'daysOpened': daysOpened,
        'lastDayOpened': lastDayOpened?.toIso8601String(),
        'timesShown': timesShown,
        'lastShown': lastShown?.toUtc().toIso8601String(),
        'waitDays': waitDays,
        'closed': closed,
      };

  void save(SharedPreferences prefs) =>
      prefs.setString(_key, jsonEncode(toJson()));
}

/// The pages that have room for the invitation.
enum RatingInvitePlace { today, parentDashboard }

/// Decides when parents are invited to rate the app on Google Play.
///
/// The invitation comes after something was finished or some sounds were heard,
/// at most once per launch and never in a launch that showed a full-screen ad.
/// The app cannot know whether a rating was given; an opened store page counts
/// as one.
class RatingInviteProvider extends ChangeNotifier {
  RatingInviteProvider({DateTime Function() clock = DateTime.now})
      : _now = clock {
    _load();
  }

  /// How many sounds of one launch are a good moment. Listening is what most
  /// children do here, and many of them never finish a game.
  static const int soundsNeeded = 5;

  /// Written by versions up to 1.7.1 when they asked for Google's review card.
  static const String _googleCardKey = 'review_last_prompt';

  /// The counter of UsageStatsProvider. Its reset in the parent dashboard does
  /// not matter here: it is read once, on the first launch with this class.
  static const String _appOpensKey = 'stats_app_opens';

  final DateTime Function() _now;

  /// Null until the record is loaded; no invitation comes before that.
  SharedPreferences? _prefs;
  RatingInviteRecord _record = const RatingInviteRecord();

  bool _somethingFinished = false;
  int _soundsHeard = 0;
  bool _shownThisLaunch = false;
  RatingInvitePlace? _openPlace;

  /// When the invitation was last on the screen.
  DateTime? get lastShown => _record.lastShown;

  /// Whether the invitation stands on [place] now.
  bool isOpenAt(RatingInvitePlace place) => _openPlace == place;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final askedAt = prefs.getInt(_googleCardKey);
    final record = RatingInviteRecord.saved(prefs) ??
        RatingInviteRecord.fromOlderVersion(
          appOpens: prefs.getInt(_appOpensKey) ?? 0,
          googleCardAskedAt: askedAt == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(askedAt),
        );
    _prefs = prefs;
    _save(record.openedOn(_now()));
  }

  void _save(RatingInviteRecord record) {
    _record = record;
    final prefs = _prefs;
    if (prefs != null) record.save(prefs);
  }

  /// A quiz, a game or a painting was finished. The invitation may stand on
  /// the Today page when it is opened next.
  void finishedSomething() => _somethingFinished = true;

  /// An animal was heard; the same one may be heard again.
  void heardSound() => _soundsHeard++;

  /// Decides whether the invitation stands on [place], which is about to be
  /// on the screen. It counts as shown only with [seen]; until then it stays.
  ///
  /// Does not notify, because pages call it while they are being built.
  void pageAppears(RatingInvitePlace place) {
    // The dashboard opens only after the parent gate was passed, which is a
    // good moment by itself.
    final goodMoment = _somethingFinished ||
        _soundsHeard >= soundsNeeded ||
        place == RatingInvitePlace.parentDashboard;
    if (place == RatingInvitePlace.today) _somethingFinished = false;

    // Only the Play Store has a page for this app.
    final prefs = _prefs;
    if (prefs == null || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    if (AdService().fullScreenAdShown) {
      _openPlace = null;
      return;
    }

    final now = _now();
    final record = _record.openedOn(now);
    if (!identical(record, _record)) _save(record);
    if (!goodMoment || _shownThisLaunch || !record.isDue(now)) return;
    final promo = PromoRecord.saved(prefs).lastShown;
    if (!daysHavePassed(daysBetweenCards, since: promo, now: now)) return;

    _openPlace = place;
  }

  /// The invitation is on the screen, not only on the page: it may stand at
  /// the end of a long one. Counts once per launch.
  void seen() {
    if (_openPlace == null || _shownThisLaunch) return;
    _shownThisLaunch = true;
    _save(_record.shown(_now()));
    AnalyticsService().ratingInviteShown(_record.timesShown);
  }

  /// "Later", or the store could not be opened.
  void postpone() {
    seen();
    _save(_record.postponed(_now()));
    _openPlace = null;
    notifyListeners();
  }

  /// The store page was opened: the invitation never comes again.
  void closeForGood() {
    seen();
    _save(_record.closedForGood());
    _openPlace = null;
    notifyListeners();
  }
}
