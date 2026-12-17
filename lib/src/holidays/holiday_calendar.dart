import 'package:flutter/foundation.dart';

import '../calculator/date_difference_calculator.dart';
import 'holiday_calculator.dart';
import 'holiday_models.dart';

/// Immutable, composable public holiday and working-day calendar for a country
/// or custom organization.
///
/// Combines deterministic annual holiday [rules] (fixed dates, Nth-weekday
/// rules, and Easter-based rules) with manually added variable, religious,
/// lunar, or company [customHolidays] and country-specific [weekendDays].
///
/// ### Example
/// ```dart
/// final tr2026 = HolidayCalendars.of('TR')!.withExtraHolidays([
///   DateTime(2026, 3, 20), // Ramazan Bayramı 1. Gün
///   DateTime(2026, 3, 21), // Ramazan Bayramı 2. Gün
///   DateTime(2026, 3, 22), // Ramazan Bayramı 3. Gün
/// ]);
///
/// final workDays = tr2026.businessDays(
///   DateTime(2026, 3, 1),
///   DateTime(2026, 4, 30),
///   inclusive: true,
/// );
/// ```
@immutable
class HolidayCalendar {
  /// Creates a [HolidayCalendar].
  HolidayCalendar({
    required this.countryCode,
    required this.countryName,
    String? nativeCountryName,
    this.weekendDays = DateDifferenceCalculator.defaultWeekendDays,
    this.rules = const <HolidayRule>[],
    Iterable<PublicHoliday> customHolidays = const <PublicHoliday>[],
    Iterable<DateTime> excludedDates = const <DateTime>[],
    this.observeWeekendHolidays = true,
    this.hasVariableReligiousOrLunarHolidays = false,
    this.bridgeSandwichWeekdays = false,
    this.bridgeHolidayName = "Citizens' Holiday",
    String? bridgeHolidayLocalName,
  })  : nativeCountryName = nativeCountryName ?? countryName,
        bridgeHolidayLocalName = bridgeHolidayLocalName ?? bridgeHolidayName,
        customHolidays = List<PublicHoliday>.unmodifiable(customHolidays),
        excludedDates = Set<DateTime>.unmodifiable(<DateTime>{
          for (final d in excludedDates) DateTime.utc(d.year, d.month, d.day),
        });

  /// Creates a standalone custom calendar with no built-in country rules.
  factory HolidayCalendar.custom({
    String code = 'CUSTOM',
    String name = 'Custom',
    Set<int> weekendDays = DateDifferenceCalculator.defaultWeekendDays,
    List<HolidayRule> rules = const <HolidayRule>[],
    Iterable<PublicHoliday> holidays = const <PublicHoliday>[],
    Iterable<DateTime> extraDates = const <DateTime>[],
    String extraDatesName = 'Custom Holiday',
  }) {
    return HolidayCalendar(
      countryCode: code,
      countryName: name,
      weekendDays: weekendDays,
      rules: rules,
      customHolidays: <PublicHoliday>[
        ...holidays,
        for (final d in extraDates)
          PublicHoliday(
            date: d,
            name: extraDatesName,
            countryCode: code,
            isFixed: false,
            isCustom: true,
          ),
      ],
    );
  }

  /// ISO 3166-1 alpha-2 country code (for example, `'TR'`, `'US'`, `'DE'`).
  final String countryCode;

  /// English country or calendar name (for example, `'Turkey'`).
  final String countryName;

  /// Native country name (for example, `'Türkiye'`).
  final String nativeCountryName;

  /// Days of the week treated as weekends (`DateTime.monday`..`DateTime.sunday`).
  final Set<int> weekendDays;

  /// Deterministic annual holiday rules for this calendar.
  final List<HolidayRule> rules;

  /// Variable, lunar, religious, or organization-specific holidays added
  /// manually to this calendar.
  final List<PublicHoliday> customHolidays;

  /// Normalized UTC dates explicitly excluded from this calendar.
  final Set<DateTime> excludedDates;

  /// Whether weekend substitution rules (`ObservedRule`) on [rules] are
  /// applied when resolving holidays.
  final bool observeWeekendHolidays;

  /// Indicates whether this country also observes non-deterministic lunar or
  /// religious holidays (such as Eid al-Fitr, Eid al-Adha, Lunar New Year, or
  /// Diwali) that should be layered manually via [withCustomHolidays] or
  /// [withExtraHolidays] for full-year coverage.
  final bool hasVariableReligiousOrLunarHolidays;

  /// When `true` (used by Japan's *Kokumin no Kyūjitsu* law), any single
  /// non-holiday weekday directly sandwiched between two statutory public
  /// holidays automatically becomes a statutory bridge holiday.
  final bool bridgeSandwichWeekdays;

  /// English name assigned to automatically bridged sandwich weekdays.
  final String bridgeHolidayName;

  /// Local name assigned to automatically bridged sandwich weekdays.
  final String bridgeHolidayLocalName;

  /// Returns all resolved holidays falling in [year], sorted chronologically.
  List<PublicHoliday> holidaysForYear(int year) {
    final occupied = <DateTime>{};
    final rawEntries = <({HolidayRule rule, DateTime rawDate})>[];

    // Pass 1: resolve unshifted statutory dates in `year` and mark weekdays
    // that are already occupied by unshifted holidays.
    for (final rule in rules) {
      final rawDate = HolidayCalculator.resolveRawRuleDate(rule, year);
      if (rawDate == null) {
        continue;
      }
      rawEntries.add((rule: rule, rawDate: rawDate));
      final willStayUnshifted = !observeWeekendHolidays ||
          rule.observedRule == ObservedRule.none ||
          !_needsShift(rawDate, rule.observedRule);
      if (willStayUnshifted) {
        occupied.add(rawDate);
      }
    }

    final resolved = <PublicHoliday>[];

    // Pass 2: apply weekend observation rules in chronological order so
    // cascading holidays (such as UK Christmas + Boxing Day or Japan Golden
    // Week) shift cleanly to distinct weekdays.
    rawEntries.sort((a, b) => a.rawDate.compareTo(b.rawDate));
    for (final entry in rawEntries) {
      final rule = entry.rule;
      final effectiveObserved =
          observeWeekendHolidays ? rule.observedRule : ObservedRule.none;

      final shiftedResult = HolidayCalculator.applyObservedRule(
        entry.rawDate,
        effectiveObserved,
        weekendDays: weekendDays,
        occupiedDates: occupied,
      );

      final finalDate = shiftedResult.date;
      occupied.add(finalDate);

      if (finalDate.year == year && !excludedDates.contains(finalDate)) {
        resolved.add(
          PublicHoliday(
            date: finalDate,
            name: rule.name,
            localName: rule.localName,
            countryCode: countryCode,
            isFixed: rule is FixedHolidayRule,
            isObserved: shiftedResult.shifted,
          ),
        );
      }
    }

    // Handle cross-year forward observation (for example, Dec 31 falling on a
    // weekend in `year - 1` shifting into early January of `year`).
    if (observeWeekendHolidays) {
      for (final rule in rules) {
        if (rule.observedRule != ObservedRule.nextWeekday &&
            rule.observedRule != ObservedRule.sundayToNextWeekday) {
          continue;
        }
        final prevRaw = HolidayCalculator.resolveRawRuleDate(rule, year - 1);
        if (prevRaw == null || prevRaw.month != 12 || prevRaw.day < 25) {
          continue;
        }
        final shifted = HolidayCalculator.applyObservedRule(
          prevRaw,
          rule.observedRule,
          weekendDays: weekendDays,
          occupiedDates: occupied,
        );
        if (shifted.shifted &&
            shifted.date.year == year &&
            !excludedDates.contains(shifted.date)) {
          occupied.add(shifted.date);
          resolved.add(
            PublicHoliday(
              date: shifted.date,
              name: rule.name,
              localName: rule.localName,
              countryCode: countryCode,
              isFixed: rule is FixedHolidayRule,
              isObserved: true,
            ),
          );
        }
      }
    }

    // Handle cross-year backward observation (for example, US Jan 1 falling on
    // Saturday in `year + 1` is observed on Dec 31 of `year`).
    if (observeWeekendHolidays) {
      for (final rule in rules) {
        if (rule.observedRule != ObservedRule.nearestWeekday) {
          continue;
        }
        final nextRaw = HolidayCalculator.resolveRawRuleDate(rule, year + 1);
        if (nextRaw == null || nextRaw.month != 1 || nextRaw.day != 1) {
          continue;
        }
        final shifted = HolidayCalculator.applyObservedRule(
          nextRaw,
          rule.observedRule,
          weekendDays: weekendDays,
          occupiedDates: occupied,
        );
        if (shifted.date.year == year &&
            !excludedDates.contains(shifted.date)) {
          resolved.add(
            PublicHoliday(
              date: shifted.date,
              name: rule.name,
              localName: rule.localName,
              countryCode: countryCode,
              isFixed: rule is FixedHolidayRule,
              isObserved: true,
            ),
          );
        }
      }
    }

    // Apply sandwich weekday bridging (for example, Japan's Kokumin no
    // Kyūjitsu: a non-holiday weekday between two statutory holidays becomes
    // a public holiday, such as Sep 22, 2026 between Sep 21 & Sep 23).
    if (bridgeSandwichWeekdays && resolved.length >= 2) {
      final holidayDateSet = <DateTime>{for (final h in resolved) h.date};
      final bridged = <PublicHoliday>[];
      for (final h in resolved) {
        final nextDay = h.date.add(const Duration(days: 1));
        final twoDaysLater = h.date.add(const Duration(days: 2));
        if (nextDay.year == year &&
            !weekendDays.contains(nextDay.weekday) &&
            !holidayDateSet.contains(nextDay) &&
            holidayDateSet.contains(twoDaysLater) &&
            !excludedDates.contains(nextDay)) {
          holidayDateSet.add(nextDay);
          bridged.add(
            PublicHoliday(
              date: nextDay,
              name: bridgeHolidayName,
              localName: bridgeHolidayLocalName,
              countryCode: countryCode,
              isFixed: false,
            ),
          );
        }
      }
      resolved.addAll(bridged);
    }

    // Append custom/variable holidays falling in `year`.
    for (final custom in customHolidays) {
      if (custom.date.year == year && !excludedDates.contains(custom.date)) {
        resolved.add(custom);
      }
    }

    resolved.sort();
    return List<PublicHoliday>.unmodifiable(resolved);
  }

  /// Returns all resolved holidays falling within the inclusive calendar date
  /// range `[start, end]` (order-independent).
  List<PublicHoliday> holidaysInRange(DateTime start, DateTime end) {
    final s = DateTime.utc(start.year, start.month, start.day);
    final e = DateTime.utc(end.year, end.month, end.day);
    final earlier = s.isBefore(e) ? s : e;
    final later = s.isBefore(e) ? e : s;

    final result = <PublicHoliday>[];
    for (var y = earlier.year; y <= later.year; y++) {
      for (final holiday in holidaysForYear(y)) {
        if (!holiday.date.isBefore(earlier) && !holiday.date.isAfter(later)) {
          result.add(holiday);
        }
      }
    }
    return List<PublicHoliday>.unmodifiable(result);
  }

  /// Returns the [PublicHoliday] on [date], or `null` if [date] is not a
  /// holiday in this calendar.
  PublicHoliday? holidayOn(DateTime date) {
    final target = DateTime.utc(date.year, date.month, date.day);
    for (final holiday in holidaysForYear(target.year)) {
      if (holiday.date == target) {
        return holiday;
      }
    }
    return null;
  }

  /// Returns `true` if [date] is a holiday in this calendar.
  bool isHoliday(DateTime date) => holidayOn(date) != null;

  /// Returns `true` if [date] falls on one of this calendar's [weekendDays].
  bool isWeekend(DateTime date) => weekendDays.contains(date.weekday);

  /// Returns `true` if [date] is a working day (neither weekend nor holiday).
  bool isBusinessDay(DateTime date) => !isWeekend(date) && !isHoliday(date);

  /// Calculates the number of business (working) days between [start] and
  /// [end] using this calendar's [weekendDays] and resolved holidays.
  ///
  /// You may also pass [extraHolidays] for one-off ad-hoc exclusions without
  /// creating a new calendar instance.
  int businessDays(
    DateTime start,
    DateTime end, {
    bool inclusive = false,
    Iterable<DateTime> extraHolidays = const <DateTime>[],
  }) {
    final rangeHolidays = <DateTime>[
      for (final h in holidaysInRange(start, end)) h.date,
      ...extraHolidays,
    ];
    return DateDifferenceCalculator.businessDays(
      start,
      end,
      weekendDays: weekendDays,
      holidays: rangeHolidays,
      inclusive: inclusive,
    );
  }

  /// Adds (or subtracts, if negative) [days] working days to [date], skipping
  /// this calendar's [weekendDays] and all resolved holidays (plus optional
  /// [extraHolidays]).
  DateTime addBusinessDays(
    DateTime date,
    int days, {
    Iterable<DateTime> extraHolidays = const <DateTime>[],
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
    if (days == 0) {
      return date;
    }

    final extraSet = <DateTime>{
      for (final d in extraHolidays) DateTime.utc(d.year, d.month, d.day),
    };
    final yearCache = <int, Set<DateTime>>{};

    Set<DateTime> holidayDatesForYear(int year) {
      return yearCache.putIfAbsent(
        year,
        () => <DateTime>{
          for (final h in holidaysForYear(year)) h.date,
        },
      );
    }

    final step = days > 0 ? 1 : -1;
    var remaining = days.abs();
    var cursor = DateTime.utc(date.year, date.month, date.day);

    while (remaining > 0) {
      cursor = cursor.add(Duration(days: step));
      if (!validWeekends.contains(cursor.weekday) &&
          !extraSet.contains(cursor) &&
          !holidayDatesForYear(cursor.year).contains(cursor)) {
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

  /// Returns the next upcoming [PublicHoliday] on or after [from] (defaults to
  /// `DateTime.now()`), searching up to [maxYearsAhead] years forward.
  PublicHoliday? nextHoliday({DateTime? from, int maxYearsAhead = 2}) {
    final ref = from ?? DateTime.now();
    final startDay = DateTime.utc(ref.year, ref.month, ref.day);
    for (var offset = 0; offset <= maxYearsAhead; offset++) {
      for (final holiday in holidaysForYear(startDay.year + offset)) {
        if (!holiday.date.isBefore(startDay)) {
          return holiday;
        }
      }
    }
    return null;
  }

  /// Returns a derived calendar with additional unnamed variable holiday
  /// [dates] layered on top of this calendar's built-in rules.
  HolidayCalendar withExtraHolidays(
    Iterable<DateTime> dates, {
    String name = 'Custom Holiday',
    String? localName,
  }) {
    return withCustomHolidays(<PublicHoliday>[
      for (final d in dates)
        PublicHoliday(
          date: d,
          name: name,
          localName: localName ?? name,
          countryCode: countryCode,
          isFixed: false,
          isCustom: true,
        ),
    ]);
  }

  /// Returns a derived calendar with additional named [holidays] (such as
  /// religious, lunar, or company holidays) layered on top of this calendar.
  HolidayCalendar withCustomHolidays(Iterable<PublicHoliday> holidays) {
    return copyWith(
      customHolidays: <PublicHoliday>[
        ...customHolidays,
        for (final h in holidays)
          h.copyWith(
            countryCode: h.countryCode ?? countryCode,
            isCustom: true,
          ),
      ],
    );
  }

  /// Returns a derived calendar with additional annual [extraRules].
  HolidayCalendar withRules(Iterable<HolidayRule> extraRules) {
    return copyWith(rules: <HolidayRule>[...rules, ...extraRules]);
  }

  /// Returns a derived calendar excluding specific calendar [dates].
  HolidayCalendar withoutDates(Iterable<DateTime> dates) {
    return copyWith(
      excludedDates: <DateTime>{
        ...excludedDates,
        for (final d in dates) DateTime.utc(d.year, d.month, d.day),
      },
    );
  }

  /// Returns a derived calendar with custom [weekendDays].
  HolidayCalendar withWeekendDays(Set<int> weekendDays) {
    return copyWith(weekendDays: weekendDays);
  }

  /// Returns a copy of this calendar with selected fields replaced.
  HolidayCalendar copyWith({
    String? countryCode,
    String? countryName,
    String? nativeCountryName,
    Set<int>? weekendDays,
    List<HolidayRule>? rules,
    Iterable<PublicHoliday>? customHolidays,
    Iterable<DateTime>? excludedDates,
    bool? observeWeekendHolidays,
    bool? hasVariableReligiousOrLunarHolidays,
    bool? bridgeSandwichWeekdays,
    String? bridgeHolidayName,
    String? bridgeHolidayLocalName,
  }) {
    return HolidayCalendar(
      countryCode: countryCode ?? this.countryCode,
      countryName: countryName ?? this.countryName,
      nativeCountryName: nativeCountryName ?? this.nativeCountryName,
      weekendDays: weekendDays ?? this.weekendDays,
      rules: rules ?? this.rules,
      customHolidays: customHolidays ?? this.customHolidays,
      excludedDates: excludedDates ?? this.excludedDates,
      observeWeekendHolidays:
          observeWeekendHolidays ?? this.observeWeekendHolidays,
      hasVariableReligiousOrLunarHolidays:
          hasVariableReligiousOrLunarHolidays ??
              this.hasVariableReligiousOrLunarHolidays,
      bridgeSandwichWeekdays:
          bridgeSandwichWeekdays ?? this.bridgeSandwichWeekdays,
      bridgeHolidayName: bridgeHolidayName ?? this.bridgeHolidayName,
      bridgeHolidayLocalName:
          bridgeHolidayLocalName ?? this.bridgeHolidayLocalName,
    );
  }

  bool _needsShift(DateTime date, ObservedRule rule) {
    return switch (rule) {
      ObservedRule.none => false,
      ObservedRule.nearestWeekday =>
        date.weekday == DateTime.saturday || date.weekday == DateTime.sunday,
      ObservedRule.nextWeekday => weekendDays.contains(date.weekday),
      ObservedRule.sundayToNextWeekday ||
      ObservedRule.sundayToPreviousSaturday =>
        date.weekday == DateTime.sunday,
    };
  }
}
