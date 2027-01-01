import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart' show BuildContext, Localizations;

/// The language of the page, as the functions below want it.
String localeOf(BuildContext context) =>
    Localizations.localeOf(context).toString();

/// [value] with at most one digit after the decimal sign, as [locale] writes
/// it: "3.5" in English, "3,5" in German. [always] keeps a zero there.
String localNumber(double value, String locale, {bool always = false}) =>
    NumberFormat(always ? '0.0' : '0.#', locale).format(value);

/// A day and a time as [locale] writes them.
String localMoment(DateTime moment, String locale) =>
    DateFormat.yMd(locale).add_Hm().format(moment);
