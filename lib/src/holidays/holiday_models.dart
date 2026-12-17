import 'package:flutter/foundation.dart';

/// Calendar tradition used when calculating movable Easter-based holidays.
enum EasterCalendar {
  /// Gregorian (Western) Easter calculation.
  gregorian,

  /// Julian-based Orthodox (Eastern) Easter projected onto the Gregorian
  /// calendar.
  orthodox,
}

/// Astronomical equinox season used for statutory solar equinox holidays
/// (for example, Japan's Vernal Equinox Day and Autumnal Equinox Day).
enum EquinoxSeason {
  /// March vernal (spring) equinox.
  vernal,

  /// September autumnal (fall) equinox.
  autumnal,
}

/// Weekend substitution rule applied when a statutory holiday falls on a
/// weekend day.
enum ObservedRule {
  /// No substitution — the holiday stays on its exact calendar date.
  none,

  /// Saturday shifts backward to Friday; Sunday shifts forward to Monday
  /// (standard US federal holiday rule).
  nearestWeekday,

  /// Saturday or Sunday shifts forward to the next available weekday
  /// (cascading past already-occupied holidays, as in UK/AU/NZ bank holidays).
  nextWeekday,

  /// Only Sunday shifts forward to the next available weekday (as in Japan's
  /// Furikae Kyūjitsu and South Africa).
  sundayToNextWeekday,

  /// Only Sunday shifts backward to Saturday (used for Netherlands King's Day).
  sundayToPreviousSaturday,
}

/// Immutable representation of a resolved calendar public or custom holiday.
@immutable
class PublicHoliday implements Comparable<PublicHoliday> {
  /// Creates a [PublicHoliday].
  ///
  /// The [date] is normalized to date-only UTC midnight (`year`, `month`,
  /// `day`) so comparisons are independent of time-of-day and timezone.
  PublicHoliday({
    required DateTime date,
    required this.name,
    String? localName,
    this.countryCode,
    this.isFixed = true,
    this.isObserved = false,
    this.isCustom = false,
  })  : date = DateTime.utc(date.year, date.month, date.day),
        localName = localName ?? name;

  /// Normalized calendar date of this holiday (`year`, `month`, `day`).
  final DateTime date;

  /// English name of the holiday (for example, `'Republic Day'`).
  final String name;

  /// Native / local name of the holiday (for example, `'Cumhuriyet Bayramı'`).
  final String localName;

  /// Optional ISO 3166-1 alpha-2 country code (for example, `'TR'`, `'US'`).
  final String? countryCode;

  /// Whether this holiday originates from a fixed month/day rule.
  final bool isFixed;

  /// Whether [date] was shifted from its original date by an [ObservedRule].
  final bool isObserved;

  /// Whether this holiday was added manually by the developer (for example,
  /// variable religious, lunar, or company holidays).
  final bool isCustom;

  /// Returns `true` if this holiday falls on the same calendar date as [other].
  bool isOnDate(DateTime other) {
    return date.year == other.year &&
        date.month == other.month &&
        date.day == other.day;
  }

  /// Returns a copy of this holiday with selected fields replaced.
  PublicHoliday copyWith({
    DateTime? date,
    String? name,
    String? localName,
    String? countryCode,
    bool? isFixed,
    bool? isObserved,
    bool? isCustom,
  }) {
    return PublicHoliday(
      date: date ?? this.date,
      name: name ?? this.name,
      localName: localName ?? this.localName,
      countryCode: countryCode ?? this.countryCode,
      isFixed: isFixed ?? this.isFixed,
      isObserved: isObserved ?? this.isObserved,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  @override
  int compareTo(PublicHoliday other) {
    final cmp = date.compareTo(other.date);
    if (cmp != 0) {
      return cmp;
    }
    return name.compareTo(other.name);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PublicHoliday &&
        other.date == date &&
        other.name == name &&
        other.localName == localName &&
        other.countryCode == countryCode &&
        other.isFixed == isFixed &&
        other.isObserved == isObserved &&
        other.isCustom == isCustom;
  }

  @override
  int get hashCode => Object.hash(
        date,
        name,
        localName,
        countryCode,
        isFixed,
        isObserved,
        isCustom,
      );

  @override
  String toString() =>
      'PublicHoliday(${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}: $name'
      '${isObserved ? ' [observed]' : ''})';
}

/// Base class for deterministic annual or periodic holiday generation rules.
@immutable
sealed class HolidayRule {
  /// Creates a [HolidayRule].
  const HolidayRule({
    required this.name,
    String? localName,
    this.startYear,
    this.endYear,
    this.intervalYears,
    this.observedRule = ObservedRule.none,
  })  : assert(
          intervalYears == null || intervalYears > 0,
          'intervalYears must be greater than zero when specified.',
        ),
        localName = localName ?? name;

  /// English name of the holiday.
  final String name;

  /// Native / local name of the holiday.
  final String localName;

  /// Optional inclusive first Gregorian year this holiday existed.
  final int? startYear;

  /// Optional inclusive final Gregorian year this holiday existed.
  final int? endYear;

  /// Optional recurrence interval in years (for example, `5` for Netherlands
  /// Liberation Day every 5 years since 1945, or `6` for Mexico's presidential
  /// transition day every 6 years since 2024).
  final int? intervalYears;

  /// Optional weekend substitution rule for this holiday.
  final ObservedRule observedRule;

  /// Whether this rule applies in [year].
  bool isActiveInYear(int year) {
    if (startYear != null && year < startYear!) {
      return false;
    }
    if (endYear != null && year > endYear!) {
      return false;
    }
    if (intervalYears != null) {
      final anchor = startYear ?? 0;
      if ((year - anchor) % intervalYears! != 0) {
        return false;
      }
    }
    return true;
  }
}

/// A recurring holiday on a fixed Gregorian [month] (`1..12`) and [day]
/// (`1..31`) every active year (for example, April 23 in Turkey or July 4 in
/// the United States).
@immutable
final class FixedHolidayRule extends HolidayRule {
  /// Creates a [FixedHolidayRule].
  const FixedHolidayRule({
    required this.month,
    required this.day,
    required super.name,
    super.localName,
    super.startYear,
    super.endYear,
    super.intervalYears,
    super.observedRule,
  })  : assert(month >= 1 && month <= 12, 'month must be 1..12'),
        assert(day >= 1 && day <= 31, 'day must be 1..31');

  /// Calendar month (`1..12`).
  final int month;

  /// Calendar day of month (`1..31`).
  final int day;
}

/// A recurring holiday on the Nth [weekday] of [month] (for example, 4th
/// Thursday of November for US Thanksgiving, or last Monday of May via
/// `occurrence: -1` for US Memorial Day).
@immutable
final class NthWeekdayHolidayRule extends HolidayRule {
  /// Creates an [NthWeekdayHolidayRule].
  ///
  /// - [weekday]: [DateTime.monday]..[DateTime.sunday].
  /// - [occurrence]: `1..5` for the Nth weekday from the start of [month], or
  ///   `-1` for the last occurrence of [weekday] in [month].
  const NthWeekdayHolidayRule({
    required this.month,
    required this.weekday,
    required this.occurrence,
    required super.name,
    super.localName,
    super.startYear,
    super.endYear,
    super.intervalYears,
  })  : assert(month >= 1 && month <= 12, 'month must be 1..12'),
        assert(
          weekday >= DateTime.monday && weekday <= DateTime.sunday,
          'weekday must be DateTime.monday..DateTime.sunday',
        ),
        assert(
          occurrence == -1 || (occurrence >= 1 && occurrence <= 5),
          'occurrence must be 1..5 or -1',
        );

  /// Calendar month (`1..12`).
  final int month;

  /// Target day of week (`DateTime.monday`..`DateTime.sunday`).
  final int weekday;

  /// Nth occurrence (`1..5`) or `-1` for the last occurrence in [month].
  final int occurrence;
}

/// A recurring holiday falling on the [weekday] immediately preceding
/// `(month, day)` (for example, Canada's Victoria Day on the Monday strictly
/// preceding May 25).
@immutable
final class WeekdayBeforeDateHolidayRule extends HolidayRule {
  /// Creates a [WeekdayBeforeDateHolidayRule].
  const WeekdayBeforeDateHolidayRule({
    required this.month,
    required this.day,
    required this.weekday,
    required super.name,
    super.localName,
    this.inclusive = false,
    super.startYear,
    super.endYear,
    super.intervalYears,
  })  : assert(month >= 1 && month <= 12, 'month must be 1..12'),
        assert(day >= 1 && day <= 31, 'day must be 1..31'),
        assert(
          weekday >= DateTime.monday && weekday <= DateTime.sunday,
          'weekday must be DateTime.monday..DateTime.sunday',
        );

  /// Anchor calendar month (`1..12`).
  final int month;

  /// Anchor day of month (`1..31`).
  final int day;

  /// Target day of week (`DateTime.monday`..`DateTime.sunday`).
  final int weekday;

  /// Whether the anchor date itself may be selected if it matches [weekday].
  final bool inclusive;
}

/// A recurring holiday falling on the first [weekday] on or after
/// `(startMonth, startDay)` (for example, Swedish/Finnish Midsummer Day on the
/// Saturday between June 20 and June 26, or All Saints' Day on the Saturday
/// between October 31 and November 6).
@immutable
final class WeekdayOnOrAfterHolidayRule extends HolidayRule {
  /// Creates a [WeekdayOnOrAfterHolidayRule].
  const WeekdayOnOrAfterHolidayRule({
    required this.startMonth,
    required this.startDay,
    required this.weekday,
    required super.name,
    super.localName,
    super.startYear,
    super.endYear,
    super.intervalYears,
  })  : assert(startMonth >= 1 && startMonth <= 12, 'startMonth must be 1..12'),
        assert(startDay >= 1 && startDay <= 31, 'startDay must be 1..31'),
        assert(
          weekday >= DateTime.monday && weekday <= DateTime.sunday,
          'weekday must be DateTime.monday..DateTime.sunday',
        );

  /// Inclusive window start month (`1..12`).
  final int startMonth;

  /// Inclusive window start day (`1..31`).
  final int startDay;

  /// Target day of week (`DateTime.monday`..`DateTime.sunday`).
  final int weekday;
}

/// A movable Christian holiday defined as [offsetDays] from Easter Sunday
/// (for example, `-2` Good Friday, `+1` Easter Monday, `+39` Ascension Day,
/// `+50` Whit Monday, `+60` Corpus Christi).
@immutable
final class EasterOffsetHolidayRule extends HolidayRule {
  /// Creates an [EasterOffsetHolidayRule].
  const EasterOffsetHolidayRule({
    required this.offsetDays,
    required super.name,
    super.localName,
    this.calendar = EasterCalendar.gregorian,
    super.startYear,
    super.endYear,
    super.intervalYears,
  });

  /// Signed offset in days from Easter Sunday.
  final int offsetDays;

  /// Whether to compute Gregorian (Western) or Orthodox (Eastern) Easter.
  final EasterCalendar calendar;
}

/// A solar astronomical equinox holiday (Japan's Vernal Equinox Day and
/// Autumnal Equinox Day calculated in Japan Standard Time).
@immutable
final class AstronomicalEquinoxHolidayRule extends HolidayRule {
  /// Creates an [AstronomicalEquinoxHolidayRule].
  const AstronomicalEquinoxHolidayRule({
    required this.season,
    required super.name,
    super.localName,
    super.startYear,
    super.endYear,
    super.observedRule,
  });

  /// Whether to compute the March vernal or September autumnal equinox.
  final EquinoxSeason season;
}
