import 'package:flutter/widgets.dart';

import '../holidays/holiday_calendar.dart';
import '../holidays/holiday_calendars.dart';
import '../localization/date_difference_locale.dart';
import '../localization/locale_registry.dart';
import '../models/date_difference_options.dart';

/// An [InheritedWidget] that configures default language, locale,
/// [DateDifferenceFormatOptions], and optional [HolidayCalendar] for all
/// descendant `DateDifferenceText`, `DateDifferenceBuilder`, and
/// `FlutterDateDifference.of(context)` calls.
///
/// ### Example
/// ```dart
/// FlutterDateDifferenceScope(
///   language: appState.languageCode,
///   country: 'TR',
///   options: DateDifferenceFormatOptions.social,
///   child: MaterialApp(home: HomePage()),
/// )
/// ```
class FlutterDateDifferenceScope extends InheritedWidget {
  /// Creates a [FlutterDateDifferenceScope].
  const FlutterDateDifferenceScope({
    super.key,
    this.language,
    this.locale,
    this.options,
    this.country,
    this.holidayCalendar,
    required super.child,
  });

  /// Optional BCP-47 language tag (for example, `'tr'`, `'en-US'`, `'de'`).
  final String? language;

  /// Optional explicit [DateDifferenceLocale] overriding [language].
  final DateDifferenceLocale? locale;

  /// Optional default [DateDifferenceFormatOptions] inherited by descendant
  /// widgets and `FlutterDateDifference.of(context)`.
  final DateDifferenceFormatOptions? options;

  /// Optional ISO country code (for example, `'TR'`, `'US'`, `'DE'`) used to
  /// resolve a default [HolidayCalendar] when [holidayCalendar] is `null`.
  final String? country;

  /// Optional explicit [HolidayCalendar] inherited by
  /// `FlutterDateDifference.of(context)`.
  final HolidayCalendar? holidayCalendar;

  /// Returns the effective [DateDifferenceLocale] configured directly on this
  /// scope, or `null` if neither [locale] nor [language] was provided.
  DateDifferenceLocale? get resolvedLocale {
    if (locale != null) {
      return locale;
    }
    if (language != null) {
      return LocaleRegistry.resolve(language);
    }
    return null;
  }

  /// Returns the effective [HolidayCalendar] configured on this scope, or
  /// `null` if neither [holidayCalendar] nor [country] was provided.
  HolidayCalendar? get resolvedHolidayCalendar {
    if (holidayCalendar != null) {
      return holidayCalendar;
    }
    if (country != null) {
      return HolidayCalendars.of(country!);
    }
    return null;
  }

  /// Returns the nearest ancestor [FlutterDateDifferenceScope], or `null` if
  /// none exists in the widget tree.
  static FlutterDateDifferenceScope? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<FlutterDateDifferenceScope>();
  }

  @override
  bool updateShouldNotify(covariant FlutterDateDifferenceScope oldWidget) {
    return oldWidget.language != language ||
        oldWidget.locale != locale ||
        oldWidget.options != options ||
        oldWidget.country != country ||
        oldWidget.holidayCalendar != holidayCalendar;
  }
}
