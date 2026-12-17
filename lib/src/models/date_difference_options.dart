import 'package:flutter/foundation.dart';

import 'date_difference_enums.dart';

/// Immutable configuration controlling how a date difference is formatted.
@immutable
class DateDifferenceFormatOptions {
  /// Creates formatting options for date difference output.
  const DateDifferenceFormatOptions({
    this.style = DateDifferenceStyle.full,
    this.maxUnits,
    this.units,
    this.includeWeeks = false,
    this.includeTime = false,
    this.includeSeconds = false,
    this.includeZeroUnits = false,
    this.useRelativeDayNames = false,
    this.justNowThreshold,
    this.separator,
    this.lastSeparator,
    this.useConjunction = false,
    this.useLocalizedDigits,
    this.casing = DateDifferenceCasing.localeDefault,
    this.round = false,
    this.expiredText,
  }) : assert(
          maxUnits == null || maxUnits > 0,
          'maxUnits must be greater than zero when specified.',
        );

  /// Standard backwards-compatible formatting options.
  ///
  /// Shows years, months, and days for differences of 1 day or more,
  /// and hours/minutes for sub-day differences.
  static const DateDifferenceFormatOptions standard =
      DateDifferenceFormatOptions();

  /// Detailed formatting that includes date units, hours, minutes, and seconds.
  static const DateDifferenceFormatOptions detailed =
      DateDifferenceFormatOptions(
    includeTime: true,
    includeSeconds: true,
  );

  /// Short abbreviated unit formatting (for example, `"2 yrs 3 mos"`).
  static const DateDifferenceFormatOptions short = DateDifferenceFormatOptions(
    style: DateDifferenceStyle.short,
  );

  /// Ultra-compact symbol formatting (for example, `"2y 3m 5d"`).
  static const DateDifferenceFormatOptions compact =
      DateDifferenceFormatOptions(
    style: DateDifferenceStyle.compact,
  );

  /// Countdown formatting showing days, hours, minutes, and seconds.
  static const DateDifferenceFormatOptions countdown =
      DateDifferenceFormatOptions(
    includeTime: true,
    includeSeconds: true,
  );

  /// Digital timer formatting (for example, `"02:15:30"` or `"3d 02:15:30"`).
  static const DateDifferenceFormatOptions digitalCountdown =
      DateDifferenceFormatOptions(
    style: DateDifferenceStyle.digital,
    includeTime: true,
    includeSeconds: true,
  );

  /// Social-feed friendly relative formatting showing the single largest
  /// rounded unit and natural terms such as `"Yesterday"` or `"Tomorrow"`.
  static const DateDifferenceFormatOptions social = DateDifferenceFormatOptions(
    maxUnits: 1,
    useRelativeDayNames: true,
    round: true,
  );

  /// Natural prose formatting joined with localized commas and conjunctions
  /// (for example, `"1 Year, 2 Months and 3 Days"`).
  static const DateDifferenceFormatOptions natural =
      DateDifferenceFormatOptions(
    useConjunction: true,
  );

  /// Verbosity style (`full`, `short`, `compact`, or `digital`).
  final DateDifferenceStyle style;

  /// Maximum number of non-zero units to display, from largest to smallest.
  ///
  /// When `null`, all active non-zero units are shown.
  final int? maxUnits;

  /// Explicit set of units allowed in the output.
  ///
  /// When `null`, units are selected automatically based on [includeWeeks],
  /// [includeTime], and [includeSeconds].
  final Set<DateDifferenceUnit>? units;

  /// Whether calendar days should be split into weeks and remaining days.
  final bool includeWeeks;

  /// Whether hours and minutes are included even when the difference is
  /// at least one day.
  final bool includeTime;

  /// Whether seconds are included in the formatted output.
  final bool includeSeconds;

  /// Whether units with a value of `0` are kept in the output.
  final bool includeZeroUnits;

  /// Whether single-day relative differences should render as natural terms
  /// such as `"Yesterday"`, `"Tomorrow"`, or `"Today"` in relative modes.
  final bool useRelativeDayNames;

  /// Differences strictly shorter than this duration render as `"Now"` /
  /// `"Just now"`.
  ///
  /// When `null`, defaults to `1 second` if [includeSeconds] is `true`,
  /// otherwise `1 minute`.
  final Duration? justNowThreshold;

  /// Custom separator between adjacent formatted units.
  ///
  /// When `null`, defaults to `', '` if [useConjunction] is `true`, otherwise
  /// the locale's default unit separator (typically `' '`).
  final String? separator;

  /// Custom separator placed between the penultimate and final units.
  ///
  /// Overrides [useConjunction] when provided.
  final String? lastSeparator;

  /// Whether to join 2 or more units with localized punctuation and
  /// conjunction (for example, `"1 Year, 2 Months and 3 Days"`).
  final bool useConjunction;

  /// Controls whether localized numeral scripts (such as Arabic `٠-٩` or
  /// Persian `۰-۹`) are used.
  ///
  /// When `null`, follows the locale's default preference.
  final bool? useLocalizedDigits;

  /// Casing transformation applied to formatted output.
  final DateDifferenceCasing casing;

  /// When `true` and [maxUnits] truncates smaller units, rounds the last
  /// displayed unit up if the omitted remainder is at least half of that unit.
  final bool round;

  /// Optional custom text returned by `remaining()` when the target date has
  /// already passed.
  final String? expiredText;

  /// Returns a copy of these options with the given fields replaced.
  DateDifferenceFormatOptions copyWith({
    DateDifferenceStyle? style,
    int? maxUnits,
    bool clearMaxUnits = false,
    Set<DateDifferenceUnit>? units,
    bool clearUnits = false,
    bool? includeWeeks,
    bool? includeTime,
    bool? includeSeconds,
    bool? includeZeroUnits,
    bool? useRelativeDayNames,
    Duration? justNowThreshold,
    bool clearJustNowThreshold = false,
    String? separator,
    bool clearSeparator = false,
    String? lastSeparator,
    bool clearLastSeparator = false,
    bool? useConjunction,
    bool? useLocalizedDigits,
    bool clearUseLocalizedDigits = false,
    DateDifferenceCasing? casing,
    bool? round,
    String? expiredText,
    bool clearExpiredText = false,
  }) {
    return DateDifferenceFormatOptions(
      style: style ?? this.style,
      maxUnits: clearMaxUnits ? null : (maxUnits ?? this.maxUnits),
      units: clearUnits ? null : (units ?? this.units),
      includeWeeks: includeWeeks ?? this.includeWeeks,
      includeTime: includeTime ?? this.includeTime,
      includeSeconds: includeSeconds ?? this.includeSeconds,
      includeZeroUnits: includeZeroUnits ?? this.includeZeroUnits,
      useRelativeDayNames: useRelativeDayNames ?? this.useRelativeDayNames,
      justNowThreshold: clearJustNowThreshold
          ? null
          : (justNowThreshold ?? this.justNowThreshold),
      separator: clearSeparator ? null : (separator ?? this.separator),
      lastSeparator:
          clearLastSeparator ? null : (lastSeparator ?? this.lastSeparator),
      useConjunction: useConjunction ?? this.useConjunction,
      useLocalizedDigits: clearUseLocalizedDigits
          ? null
          : (useLocalizedDigits ?? this.useLocalizedDigits),
      casing: casing ?? this.casing,
      round: round ?? this.round,
      expiredText: clearExpiredText ? null : (expiredText ?? this.expiredText),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is DateDifferenceFormatOptions &&
        other.style == style &&
        other.maxUnits == maxUnits &&
        setEquals(other.units, units) &&
        other.includeWeeks == includeWeeks &&
        other.includeTime == includeTime &&
        other.includeSeconds == includeSeconds &&
        other.includeZeroUnits == includeZeroUnits &&
        other.useRelativeDayNames == useRelativeDayNames &&
        other.justNowThreshold == justNowThreshold &&
        other.separator == separator &&
        other.lastSeparator == lastSeparator &&
        other.useConjunction == useConjunction &&
        other.useLocalizedDigits == useLocalizedDigits &&
        other.casing == casing &&
        other.round == round &&
        other.expiredText == expiredText;
  }

  @override
  int get hashCode => Object.hash(
        style,
        maxUnits,
        units == null ? null : Object.hashAllUnordered(units!),
        includeWeeks,
        includeTime,
        includeSeconds,
        includeZeroUnits,
        useRelativeDayNames,
        justNowThreshold,
        separator,
        lastSeparator,
        useConjunction,
        useLocalizedDigits,
        casing,
        round,
        expiredText,
      );

  @override
  String toString() {
    return 'DateDifferenceFormatOptions('
        'style: $style, '
        'maxUnits: $maxUnits, '
        'units: $units, '
        'includeWeeks: $includeWeeks, '
        'includeTime: $includeTime, '
        'includeSeconds: $includeSeconds, '
        'includeZeroUnits: $includeZeroUnits, '
        'useRelativeDayNames: $useRelativeDayNames, '
        'justNowThreshold: $justNowThreshold, '
        'separator: $separator, '
        'lastSeparator: $lastSeparator, '
        'useConjunction: $useConjunction, '
        'useLocalizedDigits: $useLocalizedDigits, '
        'casing: $casing, '
        'round: $round, '
        'expiredText: $expiredText)';
  }
}
