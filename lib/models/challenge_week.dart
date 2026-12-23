import '../utils/daily_animal_cycle.dart';

/// The week a set of weekly challenges belongs to: Monday to Sunday, the same
/// rhythm the countdown on the challenge screen shows.
class ChallengeWeek {
  ChallengeWeek._();

  /// Grows by one every Monday and never restarts, so New Year does not cut a
  /// week in two and the same number never comes back a year later.
  ///
  /// Day 0 (1 January 1970) was a Thursday; + 3 moves the change to Monday.
  static int keyOf(DateTime day) => (DailyAnimalCycle.dayNumber(day) + 3) ~/ 7;

  /// The calendar week (1-53) shown to the user, as ISO 8601 counts it: a
  /// week belongs to the year of its Thursday.
  static int numberOf(DateTime day) {
    final thursday = DateTime.utc(day.year, day.month, day.day + 4 - day.weekday);
    final dayOfYear = thursday.difference(DateTime.utc(thursday.year)).inDays;
    return dayOfYear ~/ 7 + 1;
  }

  /// Monday 00:00 after [now], when the next challenges come.
  static DateTime endOf(DateTime now) =>
      DateTime(now.year, now.month, now.day + 8 - now.weekday);

  /// The week number app versions up to 1.6.0 saved: sevenths of a year,
  /// counted from 1 January. Only used to take over their saved challenges.
  static int legacyNumberOf(DateTime now) {
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    return (dayOfYear / 7).ceil();
  }
}
