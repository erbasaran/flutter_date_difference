import '../calculator/date_difference_calculator.dart';
import 'holiday_models.dart';

/// Pure algorithmic holiday date computation utilities (Gregorian & Orthodox
/// Easter Computus, Japanese astronomical equinoxes, Nth-weekday,
/// weekday-on-or-after, weekday-before-date, and weekend observation shifting).
abstract final class HolidayCalculator {
  /// Computes Western (Gregorian) Easter Sunday for [year] using the exact
  /// Anonymous Gregorian algorithm (Meeus/Jones/Butcher).
  static DateTime gregorianEasterSunday(int year) {
    final a = year % 19;
    final b = year ~/ 100;
    final c = year % 100;
    final d = b ~/ 4;
    final e = b % 4;
    final f = (b + 8) ~/ 25;
    final g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4;
    final k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final month = (h + l - 7 * m + 114) ~/ 31;
    final day = ((h + l - 7 * m + 114) % 31) + 1;
    return DateTime.utc(year, month, day);
  }

  /// Computes Eastern (Orthodox) Easter Sunday for [year] projected onto the
  /// Gregorian calendar using Meeus's Julian Computus algorithm.
  static DateTime orthodoxEasterSunday(int year) {
    final a = year % 4;
    final b = year % 7;
    final c = year % 19;
    final d = (19 * c + 15) % 30;
    final e = (2 * a + 4 * b - d + 34) % 7;
    final julianMonth = (d + e + 114) ~/ 31;
    final julianDay = ((d + e + 114) % 31) + 1;

    // Difference between Julian and Gregorian calendars for `year`.
    final century = year ~/ 100;
    final julianToGregorianDelta = century - (century ~/ 4) - 2;
    return DateTime.utc(
      year,
      julianMonth,
      julianDay,
    ).add(Duration(days: julianToGregorianDelta));
  }

  /// Computes Japan's statutory Vernal Equinox Day (`春分の日`, March 20/21)
  /// using the standard NAOJ solar-longitude approximation (exact across
  /// 1980–2099).
  static DateTime japanVernalEquinox(int year) {
    final day =
        (20.8431 + 0.242194 * (year - 1980)).floor() - ((year - 1980) ~/ 4);
    return DateTime.utc(year, 3, day);
  }

  /// Computes Japan's statutory Autumnal Equinox Day (`秋分の日`, September
  /// 22/23) using the standard NAOJ solar-longitude approximation (exact
  /// across 1980–2099).
  static DateTime japanAutumnalEquinox(int year) {
    final day =
        (23.2488 + 0.242194 * (year - 1980)).floor() - ((year - 1980) ~/ 4);
    return DateTime.utc(year, 9, day);
  }

  /// Computes the Nth (or last, when `occurrence == -1`) [weekday] in [month]
  /// of [year].
  static DateTime nthWeekdayOfMonth(
    int year,
    int month,
    int weekday,
    int occurrence,
  ) {
    if (occurrence == -1) {
      final lastDay = DateDifferenceCalculator.daysInMonth(year, month);
      final lastDate = DateTime.utc(year, month, lastDay);
      final diff = (lastDate.weekday - weekday + 7) % 7;
      return DateTime.utc(year, month, lastDay - diff);
    }

    final firstDate = DateTime.utc(year, month);
    final diff = (weekday - firstDate.weekday + 7) % 7;
    final day = 1 + diff + (occurrence - 1) * 7;
    final maxDay = DateDifferenceCalculator.daysInMonth(year, month);
    final clampedDay = day <= maxDay ? day : maxDay;
    return DateTime.utc(year, month, clampedDay);
  }

  /// Computes the closest [weekday] preceding `(year, month, day)`.
  static DateTime weekdayBeforeDate(
    int year,
    int month,
    int day,
    int weekday, {
    bool inclusive = false,
  }) {
    final maxDay = DateDifferenceCalculator.daysInMonth(year, month);
    final anchor = DateTime.utc(year, month, day <= maxDay ? day : maxDay);
    var delta = (anchor.weekday - weekday + 7) % 7;
    if (delta == 0 && !inclusive) {
      delta = 7;
    }
    return anchor.subtract(Duration(days: delta));
  }

  /// Computes the first [weekday] on or after `(year, startMonth, startDay)`.
  static DateTime weekdayOnOrAfter(
    int year,
    int startMonth,
    int startDay,
    int weekday,
  ) {
    final maxDay = DateDifferenceCalculator.daysInMonth(year, startMonth);
    final anchor = DateTime.utc(
      year,
      startMonth,
      startDay <= maxDay ? startDay : maxDay,
    );
    final delta = (weekday - anchor.weekday + 7) % 7;
    return anchor.add(Duration(days: delta));
  }

  /// Evaluates the raw (unshifted) date of [rule] in [year], or returns `null`
  /// if [rule] is not active in [year].
  static DateTime? resolveRawRuleDate(HolidayRule rule, int year) {
    if (!rule.isActiveInYear(year)) {
      return null;
    }
    return switch (rule) {
      FixedHolidayRule(:final month, :final day) => DateTime.utc(
          year,
          month,
          day <= DateDifferenceCalculator.daysInMonth(year, month)
              ? day
              : DateDifferenceCalculator.daysInMonth(year, month),
        ),
      NthWeekdayHolidayRule(
        :final month,
        :final weekday,
        :final occurrence,
      ) =>
        nthWeekdayOfMonth(year, month, weekday, occurrence),
      WeekdayBeforeDateHolidayRule(
        :final month,
        :final day,
        :final weekday,
        :final inclusive,
      ) =>
        weekdayBeforeDate(year, month, day, weekday, inclusive: inclusive),
      WeekdayOnOrAfterHolidayRule(
        :final startMonth,
        :final startDay,
        :final weekday,
      ) =>
        weekdayOnOrAfter(year, startMonth, startDay, weekday),
      EasterOffsetHolidayRule(:final offsetDays, :final calendar) =>
        (calendar == EasterCalendar.gregorian
                ? gregorianEasterSunday(year)
                : orthodoxEasterSunday(year))
            .add(Duration(days: offsetDays)),
      AstronomicalEquinoxHolidayRule(:final season) =>
        season == EquinoxSeason.vernal
            ? japanVernalEquinox(year)
            : japanAutumnalEquinox(year),
    };
  }

  /// Applies [observedRule] to [rawDate], skipping [weekendDays] and any
  /// already-[occupiedDates] when cascading forward.
  ///
  /// Returns a record `(date, wasShifted)`.
  static ({DateTime date, bool shifted}) applyObservedRule(
    DateTime rawDate,
    ObservedRule observedRule, {
    required Set<int> weekendDays,
    required Set<DateTime> occupiedDates,
  }) {
    switch (observedRule) {
      case ObservedRule.none:
        return (date: rawDate, shifted: false);
      case ObservedRule.nearestWeekday:
        if (rawDate.weekday == DateTime.saturday) {
          return (
            date: rawDate.subtract(const Duration(days: 1)),
            shifted: true,
          );
        }
        if (rawDate.weekday == DateTime.sunday) {
          return (date: rawDate.add(const Duration(days: 1)), shifted: true);
        }
        return (date: rawDate, shifted: false);
      case ObservedRule.nextWeekday:
        if (!weekendDays.contains(rawDate.weekday)) {
          return (date: rawDate, shifted: false);
        }
        var candidate = rawDate.add(const Duration(days: 1));
        while (weekendDays.contains(candidate.weekday) ||
            occupiedDates.contains(candidate)) {
          candidate = candidate.add(const Duration(days: 1));
        }
        return (date: candidate, shifted: true);
      case ObservedRule.sundayToNextWeekday:
        if (rawDate.weekday != DateTime.sunday) {
          return (date: rawDate, shifted: false);
        }
        var candidate = rawDate.add(const Duration(days: 1));
        while (weekendDays.contains(candidate.weekday) ||
            occupiedDates.contains(candidate)) {
          candidate = candidate.add(const Duration(days: 1));
        }
        return (date: candidate, shifted: true);
      case ObservedRule.sundayToPreviousSaturday:
        if (rawDate.weekday != DateTime.sunday) {
          return (date: rawDate, shifted: false);
        }
        return (
          date: rawDate.subtract(const Duration(days: 1)),
          shifted: true,
        );
    }
  }
}
