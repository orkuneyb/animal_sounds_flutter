import 'package:animal_sounds_flutter/models/promo_record.dart';
import 'package:animal_sounds_flutter/models/promoted_app.dart';
import 'package:animal_sounds_flutter/providers/rating_invite_provider.dart';
import 'package:animal_sounds_flutter/services/ad_service.dart';
import 'package:animal_sounds_flutter/services/analytics_service.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Decides when a card on the Explore tab shows another app of ours.
///
/// Google Play counts the card as advertising in a children's app. It comes
/// now and then, never at the start of the app, never in a launch that showed
/// a full-screen ad and never to a family that paid for having no ads. The
/// invitation to rate the app goes first: while one is due, no card comes.
class PromoProvider extends ChangeNotifier {
  PromoProvider({
    DateTime Function() clock = DateTime.now,
    List<PromotedApp>? apps,
  })  : _now = clock,
        _apps = apps ?? PromotedApp.active {
    SharedPreferences.getInstance().then((prefs) => _prefs = prefs);
  }

  final DateTime Function() _now;
  final List<PromotedApp> _apps;

  /// Null until loaded; no card comes before that.
  SharedPreferences? _prefs;

  PromotedApp? _open;

  /// The app that the card shows now, or null if there is no card.
  PromotedApp? get open => _open;

  /// Decides whether the card stands on the page that is about to be seen.
  /// The date is saved here, before the first frame that shows the card.
  ///
  /// [withAds] is false for a family that removed ads, and as long as that is
  /// not known. The card comes only if [listAtTop], so that a child who
  /// scrolled keeps the place; it is then due at the next visit.
  ///
  /// Does not notify, because the page calls it while it is being built.
  void pageAppears({required bool withAds, required bool listAtTop}) {
    final prefs = _prefs;
    // Only the Play Store has pages for our apps.
    if (prefs == null || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    if (!withAds || AdService().fullScreenAdShown) {
      _open = null;
      return;
    }
    if (_open != null || !listAtTop) return;

    final now = _now();
    final invite = RatingInviteRecord.saved(prefs)?.openedOn(now);
    if (invite == null || !invite.openedOnEnoughDays || invite.isDue(now)) {
      return;
    }
    if (!daysHavePassed(daysBetweenCards, since: invite.lastShown, now: now)) {
      return;
    }
    final record = PromoRecord.saved(prefs);
    final app = record.due(_apps, now);
    if (app == null) return;

    _open = app;
    record.shown(app, now).save(prefs);
    AnalyticsService().promoShown(app.id);
  }

  /// The card was closed: its app takes a longer break.
  void close() => _finish('close', (record, app) => record.closed(app, _now()));

  /// The store page was opened: its app never comes again.
  void storeOpened() =>
      _finish('open', (record, app) => record.opened(app, _now()));

  void _finish(
    String action,
    PromoRecord Function(PromoRecord record, PromotedApp app) change,
  ) {
    final app = _open;
    final prefs = _prefs;
    if (app == null || prefs == null) return;
    change(PromoRecord.saved(prefs), app).save(prefs);
    AnalyticsService().promoAction(app.id, action);
    _open = null;
    notifyListeners();
  }
}
