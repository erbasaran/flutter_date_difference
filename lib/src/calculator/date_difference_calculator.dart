import '../models/date_difference.dart';
import '../models/date_difference_enums.dart';

/// Pure, exact $O(1)$ Gregorian calendar arithmetic utilities for computing
/// date differences, ages, business days, anniversaries, and progress ratios.
abstract final class DateDifferenceCalculator {
  /// Default weekend days (Saturday and Sunday).
  static const Set<int> defaultWeekendDays = <int>{
    DateTime.saturday,
    DateTime.sunday,
  };

  static const List<int> _monthDays = <int>[
    31,
    28,
    31,
    30,
    31,
    30,
    31,
    31,
    30,
    31,
    30,
    31,
  ];

  /// Returns `true` if [year] is a Gregorian leap year.
  ///
  /// Correctly handles century years (divisible by 100 are not leap years
  /// unless also divisible by 400).
  static bool isLeapYear(int year) {
    return (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
  }

  /// Returns the number of days in [month] (`1..12`) of [year].
  ///
  /// Throws a [RangeError] if [month] is not between `1` and `12`.
  static int daysInMonth(int year, int month) {
    RangeError.checkValueInInterval(month, 1, 12, 'month');
    if (month == 2 && isLeapYear(year)) {
      return 29;
    }
    return _monthDays[month - 1];
  }

  /// Returns the total number of days in [year] (`366` for leap years,
  /// `365` otherwise).
  static int daysInYear(int year) => isLeapYear(year) ? 366 : 365;

  /// Adds [monthsToAdd] calendar months to [date], clamping the day of month
  /// to the last valid day of the resulting month.
  ///
  /// For example, adding `1` month to `2023-01-31` yields `2023-02-28`, and
  /// adding `12` months to `2024-02-29` yields `2025-02-28`.
  static DateTime addMonthsClamped(DateTime date, int monthsToAdd) {
    final totalMonths = date.year * 12 + (date.month - 1) + monthsToAdd;
    final adjustedYear =
        totalMonths >= 0 ? totalMonths ~/ 12 : -((-totalMonths + 11) ~/ 12);
    final monthIndex = totalMonths - adjustedYear * 12;
    final targetMonth = monthIndex + 1;
    final maxDay = daysInMonth(adjustedYear, targetMonth);
    final targetDay = date.day <= maxDay ? date.day : maxDay;

    if (date.isUtc) {
      return DateTime.utc(
        adjustedYear,
        targetMonth,
        targetDay,
        date.hour,
        date.minute,
        date.second,
        date.millisecond,
        date.microsecond,
      );
    }
    return DateTime(
      adjustedYear,
      targetMonth,
      targetDay,
      date.hour,
      date.minute,
      date.second,
      date.millisecond,
      date.microsecond,
    );
  }

  /// Computes the exact calendar and duration difference from [from] to [to].
  ///
  /// - Runs in constant $O(1)$ time regardless of span length.
  /// - Handles mixed UTC/local inputs by normalizing both to UTC.
  /// - Properly clamps end-of-month and leap-day transitions.
  /// - Preserves DST-safe wall-clock day boundaries across different dates
  ///   while honoring exact elapsed duration on same-day DST transitions.
  static DateDifference calculate(DateTime from, DateTime to) {
    final normalizedFrom = from.isUtc == to.isUtc ? from : from.toUtc();
    final normalizedTo = from.isUtc == to.isUtc ? to : to.toUtc();

    final rawDuration = normalizedTo.difference(normalizedFrom);
    final DateDifferenceDirection direction;
    final DateTime earlier;
    final DateTime later;

    if (rawDuration == Duration.zero) {
      return DateDifference(
        from: from,
        to: to,
        direction: DateDifferenceDirection.present,
        years: 0,
        months: 0,
        days: 0,
        hours: 0,
        minutes: 0,
        seconds: 0,
        duration: Duration.zero,
      );
    } else if (rawDuration.isNegative) {
      direction = DateDifferenceDirection.past;
      earlier = normalizedTo;
      later = normalizedFrom;
    } else {
      direction = DateDifferenceDirection.future;
      earlier = normalizedFrom;
      later = normalizedTo;
    }

    final absDuration = rawDuration.abs();

    // If both local timestamps fall on the exact same calendar date and span
    // a DST offset shift, use the exact elapsed duration for sub-day accuracy.
    final sameLocalCalendarDay = !earlier.isUtc &&
        earlier.year == later.year &&
        earlier.month == later.month &&
        earlier.day == later.day;
    if (sameLocalCalendarDay &&
        earlier.timeZoneOffset != later.timeZoneOffset) {
      return DateDifference(
        from: from,
        to: to,
        direction: direction,
        years: 0,
        months: 0,
        days: absDuration.inDays,
        hours: absDuration.inHours % 24,
        minutes: absDuration.inMinutes % 60,
        seconds: absDuration.inSeconds % 60,
        milliseconds: absDuration.inMilliseconds % 1000,
        microseconds: absDuration.inMicroseconds % 1000,
        duration: absDuration,
      );
    }

    // Project wall-clock fields into UTC containers for DST-immune exact
    // calendar arithmetic.
    final e = _toWallClockUtc(earlier);
    final l = _toWallClockUtc(later);

    var totalMonths = (l.year - e.year) * 12 + (l.month - e.month);
    var anchor = addMonthsClamped(e, totalMonths);
    if (anchor.isAfter(l)) {
      totalMonths -= 1;
      anchor = addMonthsClamped(e, totalMonths);
    }

    final years = totalMonths ~/ 12;
    final months = totalMonths % 12;
    final remainder = l.difference(anchor);

    return DateDifference(
      from: from,
      to: to,
      direction: direction,
      years: years,
      months: months,
      days: remainder.inDays,
      hours: remainder.inHours % 24,
      minutes: remainder.inMinutes % 60,
      seconds: remainder.inSeconds % 60,
      milliseconds: remainder.inMilliseconds % 1000,
      microseconds: remainder.inMicroseconds % 1000,
      duration: absDuration,
    );
  }

  /// Calculates the exact calendar age from [birthDate] as of [asOf]
  /// (defaults to `DateTime.now()`).
  ///
  /// If [birthDate] is after [asOf], returns a zero [DateDifference].
  static DateDifference age(DateTime birthDate, {DateTime? asOf}) {
    final reference = asOf ?? DateTime.now();
    if (birthDate.isAfter(reference)) {
      return DateDifference(
        from: birthDate,
        to: reference,
        direction: DateDifferenceDirection.present,
        years: 0,
        months: 0,
        days: 0,
        hours: 0,
        minutes: 0,
        seconds: 0,
        duration: Duration.zero,
      );
    }
    return calculate(birthDate, reference);
  }

  /// Returns the completed age in whole calendar years from [birthDate]
  /// as of [asOf] (defaults to `DateTime.now()`).
  static int ageInYears(DateTime birthDate, {DateTime? asOf}) {
    return age(birthDate, asOf: asOf).years;
  }

  /// Calculates the number of business (working) days between [start] and
  /// [end].
  ///
  /// - Order-independent: `businessDays(a, b) == businessDays(b, a)`.
  /// - By default ([inclusive] = `false`), counts working days in `(start, end]`
  ///   so that `Monday -> Monday` is `0` and `Monday -> Tuesday` is `1`.
  /// - When [inclusive] = `true`, counts working days in `[start, end]`
  ///   inclusive of both endpoints (for example, `Monday -> Friday` is `5`).
  /// - Supports custom [weekendDays] (using [DateTime.monday]..[DateTime.sunday])
  ///   and custom [holidays] (matched by calendar year, month, and day).
  static int businessDays(
    DateTime start,
    DateTime end, {
    Set<int> weekendDays = defaultWeekendDays,
    Iterable<DateTime> holidays = const <DateTime>[],
    bool inclusive = false,
  }) {
    final startDate = DateTime.utc(start.year, start.month, start.day);
    final endDate = DateTime.utc(end.year, end.month, end.day);

    final DateTime earlier;
    final DateTime later;
    if (startDate.isBefore(endDate)) {
      earlier = startDate;
      later = endDate;
    } else {
      earlier = endDate;
      later = startDate;
    }

    final rangeStart =
        inclusive ? earlier : earlier.add(const Duration(days: 1));
    if (rangeStart.isAfter(later)) {
      return 0;
    }

    final validWeekends = weekendDays
        .where((day) => day >= DateTime.monday && day <= DateTime.sunday)
        .toSet();
    final workdaysPerWeek = 7 - validWeekends.length;
    if (workdaysPerWeek <= 0) {
      return 0;
    }

    final totalSpanDays = later.difference(rangeStart).inDays + 1;
    final fullWeeks = totalSpanDays ~/ 7;
    final remainingDays = totalSpanDays % 7;

    var count = fullWeeks * workdaysPerWeek;
    for (var i = 0; i < remainingDays; i++) {
      final weekday = rangeStart.add(Duration(days: i)).weekday;
      if (!validWeekends.contains(weekday)) {
        count += 1;
      }
    }

    if (holidays.isNotEmpty) {
      final uniqueHolidays = <DateTime>{
        for (final holiday in holidays)
          DateTime.utc(holiday.year, holiday.month, holiday.day),
      };
      for (final holiday in uniqueHolidays) {
        final inRange =
            !holiday.isBefore(rangeStart) && !holiday.isAfter(later);
        if (inRange && !validWeekends.contains(holiday.weekday)) {
          count -= 1;
        }
      }
    }

    return count < 0 ? 0 : count;
  }

  /// Returns `true` if [date] is a working day (neither in [weekendDays] nor
  /// in [holidays]).
  static bool isBusinessDay(
    DateTime date, {
    Set<int> weekendDays = defaultWeekendDays,
    Iterable<DateTime> holidays = const <DateTime>[],
  }) {
    if (weekendDays.contains(date.weekday)) {
      return false;
    }
    for (final holiday in holidays) {
      if (holiday.year == date.year &&
          holiday.month == date.month &&
          holiday.day == date.day) {
        return false;
      }
    }
    return true;
  }

  /// Adds (or subtracts, if negative) [businessDaysCount] working days to
  /// [date], skipping [weekendDays] and [holidays].
  ///
  /// Throws an [ArgumentError] if [weekendDays] excludes all 7 days of the
  /// week.
  static DateTime addBusinessDays(
    DateTime date,
    int businessDaysCount, {
    Set<int> weekendDays = defaultWeekendDays,
    Iterable<DateTime> holidays = const <DateTime>[],
  }) {
    final validWeekends = weekendDays
        .where((day) => day >= DateTime.monday && day <= DateTime.sunday)
        .toSet();
    if (validWeekends.length >= 7) {
      throw ArgumentError.value(
        weekendDays,
        'weekendDays',
        'Cannot exclude all 7 days of the week.',
      );
    }
    if (businessDaysCount == 0) {
      return date;
    }

    final holidaySet = <DateTime>{
      for (final holiday in holidays)
        DateTime.utc(holiday.year, holiday.month, holiday.day),
    };

    final step = businessDaysCount > 0 ? 1 : -1;
    var remaining = businessDaysCount.abs();
    var cursor = DateTime.utc(date.year, date.month, date.day);

    while (remaining > 0) {
      cursor = cursor.add(Duration(days: step));
      if (!validWeekends.contains(cursor.weekday) &&
          !holidaySet.contains(cursor)) {
        remaining -= 1;
      }
    }

    if (date.isUtc) {
      return DateTime.utc(
        cursor.year,
        cursor.month,
        cursor.day,
        date.hour,
        date.minute,
        date.second,
        date.millisecond,
        date.microsecond,
      );
    }
    return DateTime(
      cursor.year,
      cursor.month,
      cursor.day,
      date.hour,
      date.minute,
      date.second,
      date.millisecond,
      date.microsecond,
    );
  }

  /// Computes the elapsed progress ratio (`0.0` to `1.0`) of [current]
  /// (defaults to `DateTime.now()`) within the interval `[start, end]`.
  ///
  /// Returns `0.0` if [current] is at or before [start], and `1.0` if
  /// [current] is at or after [end] (or if `start` is not before `end`).
  static double progress(DateTime start, DateTime end, {DateTime? current}) {
    final now = current ?? DateTime.now();
    final totalMicros = end.difference(start).inMicroseconds;
    if (totalMicros <= 0) {
      return now.isBefore(start) ? 0.0 : 1.0;
    }
    final elapsedMicros = now.difference(start).inMicroseconds;
    if (elapsedMicros <= 0) {
      return 0.0;
    }
    if (elapsedMicros >= totalMicros) {
      return 1.0;
    }
    return elapsedMicros / totalMicros;
  }

  /// Returns the signed number of calendar days from [from] to [to], ignoring
  /// time-of-day components.
  ///
  /// - Returns `0` when both dates fall on the same calendar day.
  /// - Returns `-1` when [to] is yesterday relative to [from].
  /// - Returns `+1` when [to] is tomorrow relative to [from].
  static int calendarDaysBetween(DateTime from, DateTime to) {
    final normalizedFrom = from.isUtc == to.isUtc ? from : from.toUtc();
    final normalizedTo = from.isUtc == to.isUtc ? to : to.toUtc();
    final fromDay = DateTime.utc(
      normalizedFrom.year,
      normalizedFrom.month,
      normalizedFrom.day,
    );
    final toDay = DateTime.utc(
      normalizedTo.year,
      normalizedTo.month,
      normalizedTo.day,
    );
    return toDay.difference(fromDay).inDays;
  }

  /// Creates a [DateDifference] breakdown directly from a raw [Duration].
  static DateDifference fromDuration(
    Duration duration, {
    DateTime? reference,
  }) {
    return DateDifference.fromDuration(duration, reference: reference);
  }

  /// Returns the next occurrence of [origin]'s calendar month and day on or
  /// after [from] (defaults to `DateTime.now()`).
  ///
  /// Handles February 29 anniversaries gracefully by falling back to
  /// February 28 in non-leap years.
  static DateTime nextAnniversary(DateTime origin, {DateTime? from}) {
    final rawReference = from ?? DateTime.now();
    final reference =
        origin.isUtc ? rawReference.toUtc() : rawReference.toLocal();
    final candidateThisYear = _anniversaryInYear(origin, reference.year);
    if (!candidateThisYear.isBefore(reference)) {
      return candidateThisYear;
    }
    return _anniversaryInYear(origin, reference.year + 1);
  }

  static DateTime _anniversaryInYear(DateTime origin, int year) {
    final maxDay = daysInMonth(year, origin.month);
    final day = origin.day <= maxDay ? origin.day : maxDay;
    if (origin.isUtc) {
      return DateTime.utc(
        year,
        origin.month,
        day,
        origin.hour,
        origin.minute,
        origin.second,
        origin.millisecond,
        origin.microsecond,
      );
    }
    return DateTime(
      year,
      origin.month,
      day,
      origin.hour,
      origin.minute,
      origin.second,
      origin.millisecond,
      origin.microsecond,
    );
  }

  static DateTime _toWallClockUtc(DateTime dt) {
    return DateTime.utc(
      dt.year,
      dt.month,
      dt.day,
      dt.hour,
      dt.minute,
      dt.second,
      dt.millisecond,
      dt.microsecond,
    );
  }
}
