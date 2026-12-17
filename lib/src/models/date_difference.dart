import 'package:flutter/foundation.dart';

import 'date_difference_enums.dart';

/// Immutable, exact calendar and duration breakdown between two [DateTime]
/// values.
///
/// All component fields ([years], [months], [days], [hours], [minutes],
/// [seconds], [milliseconds], [microseconds]) are non-negative magnitudes.
/// Use [direction], [isPast], [isFuture], or [isPresent] to inspect sign and
/// temporal order from [from] to [to].
@immutable
class DateDifference implements Comparable<DateDifference> {
  /// Creates an immutable [DateDifference] breakdown.
  const DateDifference({
    required this.from,
    required this.to,
    required this.direction,
    required this.years,
    required this.months,
    required this.days,
    required this.hours,
    required this.minutes,
    required this.seconds,
    this.milliseconds = 0,
    this.microseconds = 0,
    required this.duration,
  });

  /// Creates a [DateDifference] directly from a raw [Duration].
  ///
  /// Because a standalone [Duration] has no calendar anchor, [years] and
  /// [months] are `0`, and the magnitude is decomposed into exact [days],
  /// [hours], [minutes], [seconds], [milliseconds], and [microseconds].
  /// Negative durations produce [DateDifferenceDirection.past].
  factory DateDifference.fromDuration(
    Duration duration, {
    DateTime? reference,
  }) {
    final anchor = reference ?? DateTime.utc(1970);
    final target = anchor.add(duration);
    final abs = duration.abs();
    final direction = duration == Duration.zero
        ? DateDifferenceDirection.present
        : duration.isNegative
            ? DateDifferenceDirection.past
            : DateDifferenceDirection.future;

    return DateDifference(
      from: anchor,
      to: target,
      direction: direction,
      years: 0,
      months: 0,
      days: abs.inDays,
      hours: abs.inHours % 24,
      minutes: abs.inMinutes % 60,
      seconds: abs.inSeconds % 60,
      milliseconds: abs.inMilliseconds % 1000,
      microseconds: abs.inMicroseconds % 1000,
      duration: abs,
    );
  }

  /// The starting (reference) timestamp.
  final DateTime from;

  /// The ending (target) timestamp.
  final DateTime to;

  /// Temporal direction from [from] to [to].
  ///
  /// - [DateDifferenceDirection.future] when [to] is after [from].
  /// - [DateDifferenceDirection.past] when [to] is before [from].
  /// - [DateDifferenceDirection.present] when both represent the same instant.
  final DateDifferenceDirection direction;

  /// Whole completed calendar years.
  final int years;

  /// Remaining whole completed calendar months (0–11).
  final int months;

  /// Remaining whole calendar days (0–30).
  final int days;

  /// Remaining hours (0–23).
  final int hours;

  /// Remaining minutes (0–59).
  final int minutes;

  /// Remaining seconds (0–59).
  final int seconds;

  /// Remaining milliseconds (0–999).
  final int milliseconds;

  /// Remaining microseconds (0–999).
  final int microseconds;

  /// Exact non-negative elapsed [Duration] between [from] and [to].
  final Duration duration;

  /// Whole 7-day weeks contained in [days].
  int get weeks => days ~/ 7;

  /// Remaining days after extracting [weeks] (`days % 7`).
  int get daysWithoutWeeks => days % 7;

  /// Whether [to] occurs before [from].
  bool get isPast => direction == DateDifferenceDirection.past;

  /// Whether [to] occurs after [from].
  bool get isFuture => direction == DateDifferenceDirection.future;

  /// Whether [from] and [to] represent the exact same instant.
  bool get isPresent => direction == DateDifferenceDirection.present;

  /// Whether the elapsed duration is exactly zero.
  bool get isZero => duration == Duration.zero;

  /// Signed elapsed [Duration] (`-duration` when [isPast], otherwise
  /// [duration]).
  Duration get signedDuration => isPast ? -duration : duration;

  /// Whether [from] and [to] fall on the same calendar date (normalizing to
  /// UTC if one is UTC and the other is local).
  bool get isSameDay {
    final a = from.isUtc == to.isUtc ? from : from.toUtc();
    final b = from.isUtc == to.isUtc ? to : to.toUtc();
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  int compareTo(DateDifference other) =>
      signedDuration.compareTo(other.signedDuration);

  /// Total completed calendar months (`years * 12 + months`).
  int get totalMonths => years * 12 + months;

  /// Total completed 7-day weeks across the entire duration.
  int get totalWeeks => duration.inDays ~/ 7;

  /// Total completed 24-hour days across the entire duration.
  int get totalDays => duration.inDays;

  /// Total completed hours across the entire duration.
  int get totalHours => duration.inHours;

  /// Total completed minutes across the entire duration.
  int get totalMinutes => duration.inMinutes;

  /// Total completed seconds across the entire duration.
  int get totalSeconds => duration.inSeconds;

  /// Total milliseconds across the entire duration.
  int get totalMilliseconds => duration.inMilliseconds;

  /// Total microseconds across the entire duration.
  int get totalMicroseconds => duration.inMicroseconds;

  /// Fractional total days (`duration.inMicroseconds / microsecondsPerDay`).
  double get exactTotalDays =>
      duration.inMicroseconds / Duration.microsecondsPerDay;

  /// Fractional total hours.
  double get exactTotalHours =>
      duration.inMicroseconds / Duration.microsecondsPerHour;

  /// Fractional total minutes.
  double get exactTotalMinutes =>
      duration.inMicroseconds / Duration.microsecondsPerMinute;

  /// Fractional total seconds.
  double get exactTotalSeconds =>
      duration.inMicroseconds / Duration.microsecondsPerSecond;

  /// Formats this difference as an ISO-8601 duration string
  /// (for example, `'P1Y2M3DT4H5M6S'`).
  ///
  /// When [includeSign] is `true` and [isPast] is `true`, prefixes with `'-'`.
  String toIso8601Duration({bool includeSign = false}) {
    final buffer = StringBuffer();
    if (includeSign && isPast) {
      buffer.write('-');
    }
    buffer.write('P');
    if (years > 0) {
      buffer.write('${years}Y');
    }
    if (months > 0) {
      buffer.write('${months}M');
    }
    if (days > 0) {
      buffer.write('${days}D');
    }
    if (hours > 0 || minutes > 0 || seconds > 0) {
      buffer.write('T');
      if (hours > 0) {
        buffer.write('${hours}H');
      }
      if (minutes > 0) {
        buffer.write('${minutes}M');
      }
      if (seconds > 0) {
        buffer.write('${seconds}S');
      }
    }
    final result = buffer.toString();
    if (result == 'P' || result == '-P') {
      return '${result}T0S';
    }
    return result;
  }

  /// Converts the calendar and time components to a serializable map.
  Map<String, int> toMap() => <String, int>{
        'years': years,
        'months': months,
        'days': days,
        'hours': hours,
        'minutes': minutes,
        'seconds': seconds,
        'milliseconds': milliseconds,
        'microseconds': microseconds,
      };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is DateDifference &&
        other.from == from &&
        other.to == to &&
        other.direction == direction &&
        other.years == years &&
        other.months == months &&
        other.days == days &&
        other.hours == hours &&
        other.minutes == minutes &&
        other.seconds == seconds &&
        other.milliseconds == milliseconds &&
        other.microseconds == microseconds &&
        other.duration == duration;
  }

  @override
  int get hashCode => Object.hash(
        from,
        to,
        direction,
        years,
        months,
        days,
        hours,
        minutes,
        seconds,
        milliseconds,
        microseconds,
        duration,
      );

  @override
  String toString() {
    return 'DateDifference('
        'direction: $direction, '
        'years: $years, '
        'months: $months, '
        'days: $days, '
        'hours: $hours, '
        'minutes: $minutes, '
        'seconds: $seconds, '
        'duration: $duration)';
  }
}
