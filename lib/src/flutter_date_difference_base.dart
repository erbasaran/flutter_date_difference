import 'package:flutter/widgets.dart';

import 'calculator/date_difference_calculator.dart';
import 'formatter/date_difference_formatter.dart';
import 'holidays/holiday_calendar.dart';
import 'holidays/holiday_calendars.dart';
import 'holidays/holiday_models.dart';
import 'locale_providers/locale_provider.dart' as locale_provider;
import 'localization/date_difference_locale.dart';
import 'localization/locale_registry.dart';
import 'models/date_difference.dart';
import 'models/date_difference_enums.dart';
import 'models/date_difference_options.dart';
import 'streams/date_difference_stream.dart';
import 'widgets/date_difference_scope.dart';

/// Main entry point for calculating and formatting date differences,
/// elapsed time ("time ago"), remaining countdowns ("time left"), relative
/// timestamps, calendar day labels, raw durations, ages, business days, and
/// interval progress across 52+ built-in languages.
///
/// Each [FlutterDateDifference] instance maintains its own isolated language,
/// custom text overrides, and default formatting options — safe to use
/// concurrently across multiple locales without global state interference.
///
/// ### Basic Example
/// ```dart
/// final diff = FlutterDateDifference(language: 'en');
/// print(diff.calculate(DateTime(2024, 1, 1), DateTime(2025, 3, 15)));
/// // "1 Year 2 Months 14 Days"
///
/// print(diff.elapsed(DateTime.now().subtract(const Duration(hours: 3))));
/// // "3 hours ago"
///
/// print(diff.remaining(DateTime.now().add(const Duration(days: 5))));
/// // "5 days left"
/// ```
class FlutterDateDifference {
  /// Creates a new [FlutterDateDifference] instance.
  ///
  /// - [language]: Optional BCP-47 / ISO language tag (for example, `'en'`,
  ///   `'tr'`, `'de-DE'`, `'zh-TW'`). When omitted, falls back to
  ///   [defaultLanguage] (if configured) and otherwise detects the system locale
  ///   across mobile, desktop, and web/WASM, falling back to English (`'en'`).
  /// - [locale]: Optional explicit [DateDifferenceLocale] to use directly
  ///   instead of looking up [language] in the registry.
  /// - [defaultOptions]: Default [DateDifferenceFormatOptions] applied to
  ///   formatting calls unless overridden per call (defaults to
  ///   [globalDefaultOptions]).
  FlutterDateDifference({
    String? language,
    DateDifferenceLocale? locale,
    DateDifferenceFormatOptions? defaultOptions,
    String? country,
    HolidayCalendar? holidayCalendar,
  })  : defaultOptions = defaultOptions ?? _globalDefaultOptions,
        holidayCalendar = holidayCalendar ??
            (country != null ? _requireCalendar(country) : null),
        _baseLocale = locale ??
            LocaleRegistry.resolve(
              language ?? _defaultLanguage ?? locale_provider.getSystemLocale(),
            ) {
    _effectiveLocale = _baseLocale;
  }

  static String? _defaultLanguage;
  static DateDifferenceFormatOptions _globalDefaultOptions =
      DateDifferenceFormatOptions.standard;

  /// Default formatting options applied when a method call does not supply
  /// explicit `options`.
  DateDifferenceFormatOptions defaultOptions;

  /// Optional default [HolidayCalendar] used by [businessDays],
  /// [isBusinessDay], [addBusinessDays], [holidaysForYear], [holidayOn],
  /// [isHoliday], and [nextHoliday] when no per-call `country` or `calendar`
  /// is supplied.
  HolidayCalendar? holidayCalendar;

  DateDifferenceLocale _baseLocale;
  late DateDifferenceLocale _effectiveLocale;

  /// Optional app-wide default language tag used when no explicit `language`
  /// is passed to constructors, extensions, or widgets.
  static String? get defaultLanguage => _defaultLanguage;

  /// Optional app-wide default [DateDifferenceFormatOptions] used when no
  /// explicit options are passed.
  static DateDifferenceFormatOptions get globalDefaultOptions =>
      _globalDefaultOptions;

  /// Sets an optional app-wide default language tag (for example, `'tr'` or
  /// `'en-US'`). Pass `null` to resume automatic system locale detection.
  ///
  /// Existing [FlutterDateDifference] instances retain their own isolated
  /// locales.
  static void setDefaultLanguage(String? language) {
    _defaultLanguage = language;
  }

  /// Sets app-wide default [DateDifferenceFormatOptions] for newly created
  /// instances, extensions, and widgets that do not override `options`.
  static void setDefaultOptions(DateDifferenceFormatOptions options) {
    _globalDefaultOptions = options;
  }

  /// Resets [defaultLanguage] and [globalDefaultOptions] back to their
  /// built-in initial defaults.
  static void resetDefaults() {
    _defaultLanguage = null;
    _globalDefaultOptions = DateDifferenceFormatOptions.standard;
  }

  /// Creates a [FlutterDateDifference] configured from the nearest
  /// [FlutterDateDifferenceScope] or ambient `Localizations` in [context],
  /// falling back to [defaultLanguage] and the system locale.
  ///
  /// Idiomatic Flutter usage inside `build`:
  /// ```dart
  /// final dd = FlutterDateDifference.of(context);
  /// return Text(dd.elapsed(post.createdAt));
  /// ```
  static FlutterDateDifference of(BuildContext context) {
    final scope = FlutterDateDifferenceScope.maybeOf(context);
    final resolvedLocale = scope?.resolvedLocale ??
        _resolveFromContextLocale(context) ??
        LocaleRegistry.resolve(
          _defaultLanguage ?? locale_provider.getSystemLocale(),
        );
    return FlutterDateDifference(
      locale: resolvedLocale,
      defaultOptions: scope?.options ?? _globalDefaultOptions,
      holidayCalendar: scope?.resolvedHolidayCalendar,
    );
  }

  static DateDifferenceLocale? _resolveFromContextLocale(BuildContext context) {
    final contextLocale = Localizations.maybeLocaleOf(context);
    if (contextLocale == null) {
      return null;
    }
    return LocaleRegistry.resolve(contextLocale.toLanguageTag());
  }

  /// The currently active [DateDifferenceLocale] (including any custom text
  /// overrides applied via [setTexts]).
  DateDifferenceLocale get locale => _effectiveLocale;

  /// The canonical language code of the active locale (for example, `'en'`,
  /// `'tr'`, `'zh_hant'`).
  String get language => _effectiveLocale.code;

  /// Returns an unmodifiable sorted list of all supported canonical language
  /// codes (built-in and custom registered).
  static List<String> get supportedLanguages => LocaleRegistry.supportedCodes;

  /// Returns an unmodifiable map of all active built-in and registered
  /// [DateDifferenceLocale] objects keyed by canonical code.
  static Map<String, DateDifferenceLocale> get supportedLocales =>
      LocaleRegistry.allLocales;

  /// Returns `true` if [languageTag] resolves to a built-in or registered
  /// locale.
  static bool isLanguageSupported(String languageTag) =>
      LocaleRegistry.isSupported(languageTag);

  /// Resolves [languageTag] to its [DateDifferenceLocale], falling back to
  /// English (`'en'`) if unrecognized.
  static DateDifferenceLocale resolveLocale(String? languageTag) =>
      LocaleRegistry.resolve(languageTag);

  /// Registers a custom [locale] globally (or overrides a built-in locale with
  /// the same canonical code).
  static void registerLocale(DateDifferenceLocale locale) =>
      LocaleRegistry.register(locale);

  /// Unregisters a previously registered custom locale by [code].
  static void unregisterLocale(String code) => LocaleRegistry.unregister(code);

  /// Resets all globally registered custom locales, restoring the built-in set.
  static void resetCustomLocales() => LocaleRegistry.resetCustomLocales();

  /// Looks up a built-in or registered [HolidayCalendar] by ISO country code
  /// (for example, `'TR'`, `'US'`, `'DE'`, `'GB'`), alias (`'UK'`, `'UAE'`),
  /// or BCP-47 locale tag (`'tr-TR'`, `'en-US'`).
  static HolidayCalendar? holidayCalendarOf(String countryOrLocaleTag) =>
      HolidayCalendars.of(countryOrLocaleTag);

  /// Returns an unmodifiable sorted list of all supported canonical country
  /// codes for holiday calendars.
  static List<String> get supportedHolidayCountries =>
      HolidayCalendars.supportedCountries;

  /// Registers a custom [HolidayCalendar] globally (or overrides an existing
  /// country calendar).
  static void registerHolidayCalendar(HolidayCalendar calendar) =>
      HolidayCalendars.register(calendar);

  /// Computes the exact immutable [DateDifference] between [from] and [to].
  static DateDifference between(DateTime from, DateTime to) =>
      DateDifferenceCalculator.calculate(from, to);

  /// Creates a reactive [Stream] emitting live [DateDifference] snapshots from
  /// current time to [target].
  ///
  /// Useful in BLoC, Riverpod `StreamProvider`, or non-widget controllers.
  static Stream<DateDifference> watchDifference(
    DateTime target, {
    Duration? interval,
    DateDifferenceFormatOptions options = DateDifferenceFormatOptions.standard,
    bool stopAtZero = false,
    DateTime Function()? clock,
  }) {
    return DateDifferenceStream.watchDifference(
      target,
      interval: interval,
      options: options,
      stopAtZero: stopAtZero,
      clock: clock,
    );
  }

  /// Creates a derived [FlutterDateDifference] instance preserving this
  /// instance's active locale, options, and holiday calendar unless overridden.
  FlutterDateDifference copyWith({
    String? language,
    DateDifferenceLocale? locale,
    DateDifferenceFormatOptions? defaultOptions,
    HolidayCalendar? holidayCalendar,
  }) {
    final nextLocale = locale ??
        (language != null
            ? LocaleRegistry.resolve(language)
            : _effectiveLocale);
    return FlutterDateDifference(
      locale: nextLocale,
      defaultOptions: defaultOptions ?? this.defaultOptions,
      holidayCalendar: holidayCalendar ?? this.holidayCalendar,
    );
  }

  /// Switches this instance's active language to [language].
  ///
  /// Supports BCP-47 tags such as `'tr'`, `'tr-TR'`, `'en_US'`, `'zh-Hant'`,
  /// `'pt-BR'`. If [language] is unrecognized, the current language remains
  /// unchanged (preserving backwards compatibility with v1.x).
  ///
  /// By default (`resetCustomTexts: true`), clears any prior [setTexts]
  /// overrides so the new language's translations take full effect.
  void setLanguage({
    required String language,
    bool resetCustomTexts = true,
  }) {
    final resolved = LocaleRegistry.tryResolve(language);
    if (resolved == null) {
      return;
    }
    _baseLocale = resolved;
    if (resetCustomTexts) {
      _effectiveLocale = resolved;
    }
  }

  /// Applies a custom [DateDifferenceLocale] directly to this instance.
  void setLocale(DateDifferenceLocale locale) {
    _baseLocale = locale;
    _effectiveLocale = locale;
  }

  /// Clears any custom text overrides applied via [setTexts], restoring the
  /// base locale's built-in translations.
  void clearCustomTexts() {
    _effectiveLocale = _baseLocale;
  }

  /// Overrides specific localized words or phrase templates on this instance.
  ///
  /// Preserves full backwards compatibility with v1.x parameters (`now`,
  /// `year`, `yearPlural`, `month`, `monthPlural`, `day`, `dayPlural`, `hour`,
  /// `hourPlural`, `minute`, `minutePlural`) and adds support for weeks,
  /// seconds, relative day names, and elapsed/future/remaining templates.
  void setTexts({
    String? now,
    String? justNow,
    String? expired,
    String? today,
    String? yesterday,
    String? tomorrow,
    String? year,
    String? yearPlural,
    String? month,
    String? monthPlural,
    String? week,
    String? weekPlural,
    String? day,
    String? dayPlural,
    String? hour,
    String? hourPlural,
    String? minute,
    String? minutePlural,
    String? second,
    String? secondPlural,
    String? agoTemplate,
    String? inFutureTemplate,
    String? remainingTemplate,
    String? remainingSingularTemplate,
    String? conjunction,
  }) {
    final current = _effectiveLocale;
    final patchedUnits = <DateDifferenceUnit>{
      if (year != null || yearPlural != null) DateDifferenceUnit.year,
      if (month != null || monthPlural != null) DateDifferenceUnit.month,
      if (week != null || weekPlural != null) DateDifferenceUnit.week,
      if (day != null || dayPlural != null) DateDifferenceUnit.day,
      if (hour != null || hourPlural != null) DateDifferenceUnit.hour,
      if (minute != null || minutePlural != null) DateDifferenceUnit.minute,
      if (second != null || secondPlural != null) DateDifferenceUnit.second,
    };

    Map<DateDifferenceUnit, UnitLabels>? pruneOverrides(
      Map<DateDifferenceUnit, UnitLabels>? source,
    ) {
      if (source == null || patchedUnits.isEmpty) {
        return source;
      }
      final copy = Map<DateDifferenceUnit, UnitLabels>.of(source);
      for (final unit in patchedUnits) {
        copy.remove(unit);
      }
      return copy;
    }

    _effectiveLocale = current.copyWith(
      now: now,
      justNow: justNow ?? now,
      expired: expired,
      today: today,
      yesterday: yesterday,
      tomorrow: tomorrow,
      agoTemplate: agoTemplate,
      inFutureTemplate: inFutureTemplate,
      remainingTemplate: remainingTemplate,
      remainingSingularTemplate: remainingSingularTemplate,
      clearRemainingSingularTemplate:
          remainingTemplate != null && remainingSingularTemplate == null,
      conjunction: conjunction,
      year: _patchUnit(current.year, one: year, other: yearPlural),
      month: _patchUnit(current.month, one: month, other: monthPlural),
      week: _patchUnit(current.week, one: week, other: weekPlural),
      day: _patchUnit(current.day, one: day, other: dayPlural),
      hour: _patchUnit(current.hour, one: hour, other: hourPlural),
      minute: _patchUnit(current.minute, one: minute, other: minutePlural),
      second: _patchUnit(current.second, one: second, other: secondPlural),
      relativeUnitOverrides: pruneOverrides(current.relativeUnitOverrides),
      pastUnitOverrides: pruneOverrides(current.pastUnitOverrides),
      futureUnitOverrides: pruneOverrides(current.futureUnitOverrides),
    );
  }

  /// Computes the structured, immutable [DateDifference] from [date1] to
  /// [date2].
  DateDifference difference(DateTime date1, DateTime date2) {
    return DateDifferenceCalculator.calculate(date1, date2);
  }

  /// Calculates and formats the unsigned human-readable difference between
  /// [date1] and [date2].
  ///
  /// Order-independent: `calculate(a, b) == calculate(b, a)`.
  String calculate(
    DateTime date1,
    DateTime date2, {
    DateDifferenceFormatOptions? options,
  }) {
    final diff = DateDifferenceCalculator.calculate(date1, date2);
    return DateDifferenceFormatter.format(
      diff: diff,
      locale: _effectiveLocale,
      mode: DateDifferenceMode.difference,
      options: options ?? defaultOptions,
    );
  }

  /// Formats an already-computed [DateDifference] using the given [mode] and
  /// [options].
  String format(
    DateDifference diff, {
    DateDifferenceMode mode = DateDifferenceMode.difference,
    DateDifferenceFormatOptions? options,
  }) {
    return DateDifferenceFormatter.format(
      diff: diff,
      locale: _effectiveLocale,
      mode: mode,
      options: options ?? defaultOptions,
    );
  }

  /// Formats a raw [Duration] using this instance's active locale and
  /// [options].
  ///
  /// Examples:
  /// - `formatDuration(const Duration(hours: 2, minutes: 35))` ->
  ///   `"2 Hours 35 Minutes"`
  /// - `formatDuration(const Duration(days: 3), mode: DateDifferenceMode.remaining)`
  ///   -> `"3 days left"`
  String formatDuration(
    Duration duration, {
    DateDifferenceMode mode = DateDifferenceMode.difference,
    DateDifferenceFormatOptions? options,
  }) {
    final diff = DateDifference.fromDuration(duration);
    return DateDifferenceFormatter.format(
      diff: diff,
      locale: _effectiveLocale,
      mode: mode,
      options: options ?? defaultOptions,
    );
  }

  /// Formats the elapsed time since [date] relative to [now] (defaults to
  /// `DateTime.now()`).
  String elapsed(
    DateTime date, {
    DateTime? now,
    DateDifferenceFormatOptions? options,
    bool allowFuture = false,
  }) {
    final reference = now ?? DateTime.now();
    final diff = DateDifferenceCalculator.calculate(reference, date);
    final effectiveOptions = options ?? defaultOptions;

    if (diff.isFuture) {
      if (allowFuture) {
        return DateDifferenceFormatter.format(
          diff: diff,
          locale: _effectiveLocale,
          mode: DateDifferenceMode.relative,
          options: effectiveOptions,
        );
      }
      return _effectiveLocale.justNow;
    }

    return DateDifferenceFormatter.format(
      diff: diff,
      locale: _effectiveLocale,
      mode: DateDifferenceMode.elapsed,
      options: effectiveOptions,
    );
  }

  /// Formats the remaining time until a future [target] deadline relative to
  /// [now] (defaults to `DateTime.now()`).
  String remaining(
    DateTime target, {
    DateTime? now,
    DateDifferenceFormatOptions? options,
    String? expiredText,
  }) {
    final reference = now ?? DateTime.now();
    final diff = DateDifferenceCalculator.calculate(reference, target);
    var effectiveOptions = options ?? defaultOptions;
    if (expiredText != null) {
      effectiveOptions = effectiveOptions.copyWith(expiredText: expiredText);
    }

    return DateDifferenceFormatter.format(
      diff: diff,
      locale: _effectiveLocale,
      mode: DateDifferenceMode.remaining,
      options: effectiveOptions,
    );
  }

  /// Formats [date] bidirectionally relative to [now] (defaults to
  /// `DateTime.now()`).
  String relative(
    DateTime date, {
    DateTime? now,
    DateDifferenceFormatOptions? options,
  }) {
    final reference = now ?? DateTime.now();
    final diff = DateDifferenceCalculator.calculate(reference, date);
    return DateDifferenceFormatter.format(
      diff: diff,
      locale: _effectiveLocale,
      mode: DateDifferenceMode.relative,
      options: options ?? defaultOptions,
    );
  }

  /// Formats [date] relative to [now] by comparing calendar dates only
  /// (ignoring time-of-day) — ideal for chat day headers, due dates, invoices,
  /// and delivery schedules.
  ///
  /// - Same calendar day -> `"Today"` / `"Bugün"` / `"Heute"`
  /// - Previous calendar day -> `"Yesterday"` / `"Dün"` / `"Gestern"`
  /// - Next calendar day -> `"Tomorrow"` / `"Yarın"` / `"Morgen"`
  /// - Other dates -> formatted date difference (for example, `"3 days ago"`,
  ///   `"in 3 days"`, or `"3 days left"` when [mode] is
  ///   [DateDifferenceMode.remaining]).
  String calendarDay(
    DateTime date, {
    DateTime? now,
    DateDifferenceMode mode = DateDifferenceMode.relative,
    DateDifferenceFormatOptions? options,
  }) {
    return DateDifferenceFormatter.formatCalendarDay(
      date: date,
      reference: now ?? DateTime.now(),
      locale: _effectiveLocale,
      mode: mode,
      options: options ?? defaultOptions,
    );
  }

  /// Creates a reactive [Stream] emitting localized formatted strings for
  /// [target] with adaptive refresh intervals.
  ///
  /// When [mode] is [DateDifferenceMode.remaining], closes automatically once
  /// the countdown expires.
  Stream<String> watch(
    DateTime target, {
    DateDifferenceMode mode = DateDifferenceMode.relative,
    DateDifferenceFormatOptions? options,
    Duration? interval,
    DateTime Function()? clock,
    bool distinct = true,
  }) {
    return DateDifferenceStream.watchFormatted(
      target: target,
      locale: _effectiveLocale,
      mode: mode,
      options: options ?? defaultOptions,
      interval: interval,
      clock: clock,
      distinct: distinct,
    );
  }

  /// Calculates and formats the exact calendar age from [birthDate] as of
  /// [asOf] (defaults to `DateTime.now()`).
  String age(
    DateTime birthDate, {
    DateTime? asOf,
    DateDifferenceFormatOptions? options,
  }) {
    final diff = DateDifferenceCalculator.age(birthDate, asOf: asOf);
    return DateDifferenceFormatter.format(
      diff: diff,
      locale: _effectiveLocale,
      mode: DateDifferenceMode.difference,
      options: options ?? defaultOptions,
    );
  }

  /// Returns the completed calendar age in whole years from [birthDate] as of
  /// [asOf] (defaults to `DateTime.now()`).
  int ageInYears(DateTime birthDate, {DateTime? asOf}) {
    return DateDifferenceCalculator.ageInYears(birthDate, asOf: asOf);
  }

  /// Calculates the number of business (working) days between [start] and
  /// [end].
  ///
  /// - Provide [country] (for example, `'TR'`, `'US'`, `'DE'`, `'SA'`) or
  ///   [calendar] (or configure [holidayCalendar] on this instance) to apply
  ///   that country's statutory holidays and official weekend schedule
  ///   automatically.
  /// - Pass additional variable/religious/company dates via [holidays]; they
  ///   are automatically merged with any active country calendar holidays.
  /// - Pass [weekendDays] to explicitly override the calendar's weekend days.
  int businessDays(
    DateTime start,
    DateTime end, {
    String? country,
    HolidayCalendar? calendar,
    Set<int>? weekendDays,
    Iterable<DateTime> holidays = const <DateTime>[],
    bool inclusive = false,
  }) {
    final activeCalendar = _resolveCalendar(
      country: country,
      calendar: calendar,
    );
    if (activeCalendar != null) {
      final effective = weekendDays != null
          ? activeCalendar.withWeekendDays(weekendDays)
          : activeCalendar;
      return effective.businessDays(
        start,
        end,
        inclusive: inclusive,
        extraHolidays: holidays,
      );
    }
    return DateDifferenceCalculator.businessDays(
      start,
      end,
      weekendDays: weekendDays ?? DateDifferenceCalculator.defaultWeekendDays,
      holidays: holidays,
      inclusive: inclusive,
    );
  }

  /// Returns `true` if [date] is a working day (neither a weekend nor a
  /// public/custom holiday).
  bool isBusinessDay(
    DateTime date, {
    String? country,
    HolidayCalendar? calendar,
    Set<int>? weekendDays,
    Iterable<DateTime> holidays = const <DateTime>[],
  }) {
    final activeCalendar = _resolveCalendar(
      country: country,
      calendar: calendar,
    );
    final effectiveWeekends = weekendDays ??
        activeCalendar?.weekendDays ??
        DateDifferenceCalculator.defaultWeekendDays;
    if (effectiveWeekends.contains(date.weekday)) {
      return false;
    }
    if (activeCalendar != null && activeCalendar.isHoliday(date)) {
      return false;
    }
    return DateDifferenceCalculator.isBusinessDay(
      date,
      weekendDays: effectiveWeekends,
      holidays: holidays,
    );
  }

  /// Adds (or subtracts, if negative) [days] working days to [date], skipping
  /// weekends, any active [country]/[calendar] public holidays, and additional
  /// [holidays].
  DateTime addBusinessDays(
    DateTime date,
    int days, {
    String? country,
    HolidayCalendar? calendar,
    Set<int>? weekendDays,
    Iterable<DateTime> holidays = const <DateTime>[],
  }) {
    final activeCalendar = _resolveCalendar(
      country: country,
      calendar: calendar,
    );
    if (activeCalendar != null) {
      final effective = weekendDays != null
          ? activeCalendar.withWeekendDays(weekendDays)
          : activeCalendar;
      return effective.addBusinessDays(date, days, extraHolidays: holidays);
    }
    return DateDifferenceCalculator.addBusinessDays(
      date,
      days,
      weekendDays: weekendDays ?? DateDifferenceCalculator.defaultWeekendDays,
      holidays: holidays,
    );
  }

  /// Returns all resolved [PublicHoliday]s in [year] for [country], [calendar],
  /// or this instance's configured [holidayCalendar].
  ///
  /// Throws an [ArgumentError] if no calendar is available or [country] is
  /// unsupported.
  List<PublicHoliday> holidaysForYear(
    int year, {
    String? country,
    HolidayCalendar? calendar,
  }) {
    final activeCalendar = _requireActiveCalendar(
      country: country,
      calendar: calendar,
    );
    return activeCalendar.holidaysForYear(year);
  }

  /// Returns the [PublicHoliday] on [date] for [country], [calendar], or this
  /// instance's configured [holidayCalendar], or `null` if [date] is not a
  /// holiday.
  PublicHoliday? holidayOn(
    DateTime date, {
    String? country,
    HolidayCalendar? calendar,
  }) {
    final activeCalendar = _requireActiveCalendar(
      country: country,
      calendar: calendar,
    );
    return activeCalendar.holidayOn(date);
  }

  /// Returns `true` if [date] is a holiday in [country], [calendar], or this
  /// instance's configured [holidayCalendar].
  bool isHoliday(
    DateTime date, {
    String? country,
    HolidayCalendar? calendar,
  }) {
    return holidayOn(date, country: country, calendar: calendar) != null;
  }

  /// Returns the next upcoming [PublicHoliday] on or after [from] (defaults to
  /// `DateTime.now()`).
  PublicHoliday? nextHoliday({
    DateTime? from,
    String? country,
    HolidayCalendar? calendar,
    int maxYearsAhead = 2,
  }) {
    final activeCalendar = _requireActiveCalendar(
      country: country,
      calendar: calendar,
    );
    return activeCalendar.nextHoliday(from: from, maxYearsAhead: maxYearsAhead);
  }

  HolidayCalendar? _resolveCalendar({
    String? country,
    HolidayCalendar? calendar,
  }) {
    if (calendar != null) {
      return calendar;
    }
    if (country != null) {
      return _requireCalendar(country);
    }
    return holidayCalendar;
  }

  HolidayCalendar _requireActiveCalendar({
    String? country,
    HolidayCalendar? calendar,
  }) {
    final resolved = _resolveCalendar(country: country, calendar: calendar);
    if (resolved == null) {
      throw ArgumentError(
        'Provide either `country`, `calendar`, or configure `holidayCalendar` '
        'on this FlutterDateDifference instance.',
      );
    }
    return resolved;
  }

  static HolidayCalendar _requireCalendar(String country) {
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

  /// Returns the elapsed progress ratio (`0.0` to `1.0`) of [current]
  /// (defaults to `DateTime.now()`) within `[start, end]`.
  double progress(DateTime start, DateTime end, {DateTime? current}) {
    return DateDifferenceCalculator.progress(start, end, current: current);
  }

  /// Returns the next occurrence of [origin]'s calendar month and day on or
  /// after [from] (defaults to `DateTime.now()`).
  DateTime nextAnniversary(DateTime origin, {DateTime? from}) {
    return DateDifferenceCalculator.nextAnniversary(origin, from: from);
  }

  static UnitLabels _patchUnit(
    UnitLabels current, {
    String? one,
    String? other,
  }) {
    if (one == null && other == null) {
      return current;
    }
    return current.copyWith(
      one: one,
      other: other ?? one,
      two: other,
      few: other,
      many: other,
      omitNumberForOne: one != null ? false : null,
      omitNumberForTwo: other != null ? false : null,
    );
  }
}
