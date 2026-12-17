import '../calculator/date_difference_calculator.dart';
import '../flutter_date_difference_base.dart';
import '../formatter/date_difference_formatter.dart';
import '../holidays/holiday_calendar.dart';
import '../holidays/holiday_calendars.dart';
import '../holidays/holiday_models.dart';
import '../locale_providers/locale_provider.dart' as locale_provider;
import '../localization/date_difference_locale.dart';
import '../localization/locale_registry.dart';
import '../models/date_difference.dart';
import '../models/date_difference_enums.dart';
import '../models/date_difference_options.dart';

DateDifferenceLocale _resolveExtensionLocale(
  String? language,
  DateDifferenceLocale? locale,
) {
  if (locale != null) {
    return locale;
  }
  return LocaleRegistry.resolve(
    language ??
        FlutterDateDifference.defaultLanguage ??
        locale_provider.getSystemLocale(),
  );
}

HolidayCalendar? _resolveExtensionCalendar(
  String? country,
  HolidayCalendar? calendar,
) {
  if (calendar != null) {
    return calendar;
  }
  if (country == null) {
    return null;
  }
  final resolved = HolidayCalendars.of(country);
  if (resolved == null) {
    throw ArgumentError.value(
      country,
      'country',
      'Unsupported holiday country code. Check '
          'HolidayCalendars.supportedCountries or register a custom calendar '
          'with HolidayCalendars.register().',
    );
  }
  return resolved;
}

/// Ergonomic convenience extensions on [DateTime] for date differences,
/// elapsed time, remaining countdowns, relative timestamps, calendar day
/// labels, ages, business days, and anniversaries.
extension FlutterDateDifferenceExtension on DateTime {
  /// Returns the structured [DateDifference] from `this` date to [other].
  DateDifference dateDifference(DateTime other) {
    return DateDifferenceCalculator.calculate(this, other);
  }

  /// Formats the unsigned difference between `this` date and [other].
  String formattedDifference(
    DateTime other, {
    String? language,
    DateDifferenceLocale? locale,
    DateDifferenceFormatOptions? options,
  }) {
    final resolvedLocale = _resolveExtensionLocale(language, locale);
    final diff = DateDifferenceCalculator.calculate(this, other);
    return DateDifferenceFormatter.format(
      diff: diff,
      locale: resolvedLocale,
      mode: DateDifferenceMode.difference,
      options: options ?? FlutterDateDifference.globalDefaultOptions,
    );
  }

  /// Formats how much time has elapsed since `this` past date relative to
  /// [now] (defaults to `DateTime.now()`).
  ///
  /// Example: `post.createdAt.timeAgo(language: 'tr')` -> `'2 saat önce'`.
  String timeAgo({
    DateTime? now,
    String? language,
    DateDifferenceLocale? locale,
    DateDifferenceFormatOptions? options,
    bool allowFuture = false,
  }) {
    final resolvedLocale = _resolveExtensionLocale(language, locale);
    final diff =
        DateDifferenceCalculator.calculate(now ?? DateTime.now(), this);
    final effectiveOptions =
        options ?? FlutterDateDifference.globalDefaultOptions;

    if (diff.isFuture) {
      if (allowFuture) {
        return DateDifferenceFormatter.format(
          diff: diff,
          locale: resolvedLocale,
          mode: DateDifferenceMode.relative,
          options: effectiveOptions,
        );
      }
      return resolvedLocale.justNow;
    }

    return DateDifferenceFormatter.format(
      diff: diff,
      locale: resolvedLocale,
      mode: DateDifferenceMode.elapsed,
      options: effectiveOptions,
    );
  }

  /// Formats how much time remains until `this` future deadline relative to
  /// [now] (defaults to `DateTime.now()`).
  ///
  /// Example: `deadline.timeRemaining(language: 'en')` -> `'3 days left'`.
  String timeRemaining({
    DateTime? now,
    String? language,
    DateDifferenceLocale? locale,
    DateDifferenceFormatOptions? options,
    String? expiredText,
  }) {
    final resolvedLocale = _resolveExtensionLocale(language, locale);
    final diff =
        DateDifferenceCalculator.calculate(now ?? DateTime.now(), this);
    var effectiveOptions =
        options ?? FlutterDateDifference.globalDefaultOptions;
    if (expiredText != null) {
      effectiveOptions = effectiveOptions.copyWith(expiredText: expiredText);
    }

    return DateDifferenceFormatter.format(
      diff: diff,
      locale: resolvedLocale,
      mode: DateDifferenceMode.remaining,
      options: effectiveOptions,
    );
  }

  /// Formats `this` date bidirectionally relative to [now] (past: `"2 days ago"`,
  /// future: `"in 2 days"`, present: `"Just now"`).
  String relativeTime({
    DateTime? now,
    String? language,
    DateDifferenceLocale? locale,
    DateDifferenceFormatOptions? options,
  }) {
    final resolvedLocale = _resolveExtensionLocale(language, locale);
    final diff =
        DateDifferenceCalculator.calculate(now ?? DateTime.now(), this);
    return DateDifferenceFormatter.format(
      diff: diff,
      locale: resolvedLocale,
      mode: DateDifferenceMode.relative,
      options: options ?? FlutterDateDifference.globalDefaultOptions,
    );
  }

  /// Formats `this` date relative to [now] by comparing calendar dates only
  /// (`"Today"`, `"Yesterday"`, `"Tomorrow"`, `"3 days ago"`, `"in 3 days"`).
  String calendarDay({
    DateTime? now,
    String? language,
    DateDifferenceLocale? locale,
    DateDifferenceMode mode = DateDifferenceMode.relative,
    DateDifferenceFormatOptions? options,
  }) {
    final resolvedLocale = _resolveExtensionLocale(language, locale);
    return DateDifferenceFormatter.formatCalendarDay(
      date: this,
      reference: now ?? DateTime.now(),
      locale: resolvedLocale,
      mode: mode,
      options: options ?? FlutterDateDifference.globalDefaultOptions,
    );
  }

  /// Returns the signed number of calendar days from `this` date to [other],
  /// ignoring time-of-day.
  int calendarDaysUntil(DateTime other) {
    return DateDifferenceCalculator.calendarDaysBetween(this, other);
  }

  /// Computes the exact calendar age [DateDifference] treating `this` as a
  /// birth date as of [asOf] (defaults to `DateTime.now()`).
  DateDifference ageDifference({DateTime? asOf}) {
    return DateDifferenceCalculator.age(this, asOf: asOf);
  }

  /// Returns the completed calendar age in whole years treating `this` as a
  /// birth date as of [asOf] (defaults to `DateTime.now()`).
  int ageInYears({DateTime? asOf}) {
    return DateDifferenceCalculator.ageInYears(this, asOf: asOf);
  }

  /// Calculates the number of business (working) days between `this` and
  /// [other], optionally applying a built-in [country] calendar or custom
  /// [calendar] and merging any additional variable [holidays].
  int businessDaysUntil(
    DateTime other, {
    String? country,
    HolidayCalendar? calendar,
    Set<int>? weekendDays,
    Iterable<DateTime> holidays = const <DateTime>[],
    bool inclusive = false,
  }) {
    final activeCalendar = _resolveExtensionCalendar(country, calendar);
    if (activeCalendar != null) {
      final effective = weekendDays != null
          ? activeCalendar.withWeekendDays(weekendDays)
          : activeCalendar;
      return effective.businessDays(
        this,
        other,
        inclusive: inclusive,
        extraHolidays: holidays,
      );
    }
    return DateDifferenceCalculator.businessDays(
      this,
      other,
      weekendDays: weekendDays ?? DateDifferenceCalculator.defaultWeekendDays,
      holidays: holidays,
      inclusive: inclusive,
    );
  }

  /// Returns `true` if `this` date is a working day (not a weekend or
  /// public/custom holiday).
  bool isBusinessDay({
    String? country,
    HolidayCalendar? calendar,
    Set<int>? weekendDays,
    Iterable<DateTime> holidays = const <DateTime>[],
  }) {
    final activeCalendar = _resolveExtensionCalendar(country, calendar);
    final effectiveWeekends = weekendDays ??
        activeCalendar?.weekendDays ??
        DateDifferenceCalculator.defaultWeekendDays;
    if (effectiveWeekends.contains(weekday)) {
      return false;
    }
    if (activeCalendar != null && activeCalendar.isHoliday(this)) {
      return false;
    }
    return DateDifferenceCalculator.isBusinessDay(
      this,
      weekendDays: effectiveWeekends,
      holidays: holidays,
    );
  }

  /// Adds (or subtracts, if negative) [days] working days to `this` date,
  /// skipping weekends, any [country]/[calendar] public holidays, and
  /// additional [holidays].
  DateTime addBusinessDays(
    int days, {
    String? country,
    HolidayCalendar? calendar,
    Set<int>? weekendDays,
    Iterable<DateTime> holidays = const <DateTime>[],
  }) {
    final activeCalendar = _resolveExtensionCalendar(country, calendar);
    if (activeCalendar != null) {
      final effective = weekendDays != null
          ? activeCalendar.withWeekendDays(weekendDays)
          : activeCalendar;
      return effective.addBusinessDays(this, days, extraHolidays: holidays);
    }
    return DateDifferenceCalculator.addBusinessDays(
      this,
      days,
      weekendDays: weekendDays ?? DateDifferenceCalculator.defaultWeekendDays,
      holidays: holidays,
    );
  }

  /// Returns `true` if `this` date is a holiday in the given [country] or
  /// [calendar].
  bool isPublicHoliday({String? country, HolidayCalendar? calendar}) {
    return publicHoliday(country: country, calendar: calendar) != null;
  }

  /// Returns the [PublicHoliday] on `this` date for [country] or [calendar],
  /// or `null` if `this` date is not a holiday.
  PublicHoliday? publicHoliday({String? country, HolidayCalendar? calendar}) {
    final activeCalendar = _resolveExtensionCalendar(country, calendar);
    if (activeCalendar == null) {
      throw ArgumentError(
        'Provide either `country` or `calendar` to query public holidays.',
      );
    }
    return activeCalendar.holidayOn(this);
  }

  /// Returns the next calendar anniversary of `this` date on or after [from]
  /// (defaults to `DateTime.now()`).
  DateTime nextAnniversary({DateTime? from}) {
    return DateDifferenceCalculator.nextAnniversary(this, from: from);
  }
}
