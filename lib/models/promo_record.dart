import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'promoted_app.dart';

/// Whether [days] days have passed since [last]. A clock that was turned back
/// lies before [last]: not yet.
bool daysHavePassed(int days, {required DateTime? since, required DateTime now}) =>
    since == null || now.difference(since) >= Duration(days: days);

/// The promo card and the invitation to rate the app keep at least this many
/// days between them, whichever comes first.
const int daysBetweenCards = 3;

/// What is saved about one app on the promo card.
@immutable
class _AppPromo {
  const _AppPromo({this.lastShown, this.closedAt, this.opened = false});

  factory _AppPromo.fromJson(Map<String, dynamic> json) => _AppPromo(
        lastShown: DateTime.tryParse(json['lastShown'] as String? ?? ''),
        closedAt: DateTime.tryParse(json['closedAt'] as String? ?? ''),
        opened: json['opened'] as bool? ?? false,
      );

  final DateTime? lastShown;
  final DateTime? closedAt;

  /// True once the store page was opened: the app is not shown any more.
  final bool opened;

  Map<String, dynamic> toJson() => {
        'lastShown': lastShown?.toUtc().toIso8601String(),
        'closedAt': closedAt?.toUtc().toIso8601String(),
        'opened': opened,
      };
}

/// What is saved about the promo card, and the rules that follow from it.
/// Every rule gets the time from outside.
@immutable
class PromoRecord {
  const PromoRecord() : _apps = const {};

  const PromoRecord._(this._apps);

  factory PromoRecord.saved(SharedPreferences prefs) {
    final saved = prefs.getString(_key);
    if (saved == null) return const PromoRecord();
    return PromoRecord._({
      for (final MapEntry(key: id, value: json)
          in (jsonDecode(saved) as Map<String, dynamic>).entries)
        id: _AppPromo.fromJson(json as Map<String, dynamic>),
    });
  }

  static const String _key = 'promo_card';

  static const int daysBetweenPromos = 14;
  static const int daysAfterClosing = 45;

  /// By [PromotedApp.id].
  final Map<String, _AppPromo> _apps;

  /// When a promo was last on the screen, whatever the app.
  DateTime? get lastShown {
    DateTime? latest;
    for (final app in _apps.values) {
      final shown = app.lastShown;
      if (shown == null) continue;
      if (latest == null || shown.isAfter(latest)) latest = shown;
    }
    return latest;
  }

  /// The one of [apps] whose turn it is at [now], or null. An app that was
  /// not shown for longer goes first.
  PromotedApp? due(List<PromotedApp> apps, DateTime now) {
    if (!daysHavePassed(daysBetweenPromos, since: lastShown, now: now)) {
      return null;
    }
    PromotedApp? next;
    for (final app in apps) {
      final promo = _of(app);
      if (promo.opened) continue;
      if (!daysHavePassed(daysAfterClosing, since: promo.closedAt, now: now)) {
        continue;
      }
      final before = next == null ? null : _of(next).lastShown;
      final shown = promo.lastShown;
      if (next == null ||
          before != null && (shown == null || shown.isBefore(before))) {
        next = app;
      }
    }
    return next;
  }

  PromoRecord shown(PromotedApp app, DateTime now) =>
      _with(app, _AppPromo(lastShown: now));

  /// The card was closed: it was on the screen until [now].
  PromoRecord closed(PromotedApp app, DateTime now) =>
      _with(app, _AppPromo(lastShown: _seenUntil(app, now), closedAt: now));

  PromoRecord opened(PromotedApp app, DateTime now) =>
      _with(app, _AppPromo(lastShown: _seenUntil(app, now), opened: true));

  /// [now], unless the clock was turned back while the card was open.
  DateTime _seenUntil(PromotedApp app, DateTime now) {
    final shown = _of(app).lastShown;
    return shown != null && shown.isAfter(now) ? shown : now;
  }

  _AppPromo _of(PromotedApp app) => _apps[app.id] ?? const _AppPromo();

  PromoRecord _with(PromotedApp app, _AppPromo promo) =>
      PromoRecord._({..._apps, app.id: promo});

  void save(SharedPreferences prefs) => prefs.setString(
      _key,
      jsonEncode({
        for (final MapEntry(key: id, value: promo) in _apps.entries)
          id: promo.toJson(),
      }));
}
