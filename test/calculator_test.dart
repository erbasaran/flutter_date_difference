import 'package:flutter_date_difference/flutter_date_difference.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Gregorian leap years and month lengths', () {
    test('isLeapYear obeys full Gregorian 4/100/400 rule', () {
      expect(DateDifferenceCalculator.isLeapYear(2024), isTrue);
      expect(DateDifferenceCalculator.isLeapYear(2023), isFalse);
      expect(DateDifferenceCalculator.isLeapYear(2000), isTrue);
      expect(DateDifferenceCalculator.isLeapYear(2400), isTrue);
      expect(DateDifferenceCalculator.isLeapYear(1900), isFalse);
      expect(DateDifferenceCalculator.isLeapYear(2100), isFalse);
    });

    test('daysInMonth returns exact counts and validates bounds', () {
      expect(DateDifferenceCalculator.daysInMonth(2024, 2), 29);
      expect(DateDifferenceCalculator.daysInMonth(2023, 2), 28);
      expect(DateDifferenceCalculator.daysInMonth(1900, 2), 28);
      expect(DateDifferenceCalculator.daysInMonth(2000, 2), 29);
      expect(DateDifferenceCalculator.daysInMonth(2025, 4), 30);
      expect(DateDifferenceCalculator.daysInMonth(2025, 12), 31);
      expect(DateDifferenceCalculator.daysInYear(2024), 366);
      expect(DateDifferenceCalculator.daysInYear(1900), 365);

      expect(
        () => DateDifferenceCalculator.daysInMonth(2025, 0),
        throwsRangeError,
      );
      expect(
        () => DateDifferenceCalculator.daysInMonth(2025, 13),
        throwsRangeError,
      );
    });
  });

  group('Exact calendar difference edge cases', () {
    test('handles month-end clamping accurately', () {
      final janToFeb = DateDifferenceCalculator.calculate(
        DateTime(2023, 1, 31),
        DateTime(2023, 2, 28),
      );
      expect(janToFeb.years, 0);
      expect(janToFeb.months, 1);
      expect(janToFeb.days, 0);

      final janToMar = DateDifferenceCalculator.calculate(
        DateTime(2023, 1, 31),
        DateTime(2023, 3),
      );
      expect(janToMar.months, 1);
      expect(janToMar.days, 1);

      final leapJanToFeb = DateDifferenceCalculator.calculate(
        DateTime(2024, 1, 31),
        DateTime(2024, 2, 29),
      );
      expect(leapJanToFeb.months, 1);
      expect(leapJanToFeb.days, 0);

      final leapJanToFeb28 = DateDifferenceCalculator.calculate(
        DateTime(2024, 1, 31),
        DateTime(2024, 2, 28),
      );
      expect(leapJanToFeb28.months, 0);
      expect(leapJanToFeb28.days, 28);

      final marToApr = DateDifferenceCalculator.calculate(
        DateTime(2023, 3, 31),
        DateTime(2023, 4, 30),
      );
      expect(marToApr.months, 1);
      expect(marToApr.days, 0);
    });

    test('handles Feb 29 leap-day transitions accurately', () {
      final oneYear = DateDifferenceCalculator.calculate(
        DateTime(2024, 2, 29),
        DateTime(2025, 2, 28),
      );
      expect(oneYear.years, 1);
      expect(oneYear.months, 0);
      expect(oneYear.days, 0);

      final oneYearOneDay = DateDifferenceCalculator.calculate(
        DateTime(2024, 2, 29),
        DateTime(2025, 3),
      );
      expect(oneYearOneDay.years, 1);
      expect(oneYearOneDay.months, 0);
      expect(oneYearOneDay.days, 1);

      final fourYears = DateDifferenceCalculator.calculate(
        DateTime(2024, 2, 29),
        DateTime(2028, 2, 29),
      );
      expect(fourYears.years, 4);
      expect(fourYears.months, 0);
      expect(fourYears.days, 0);
    });

    test('fixes v1.0.2 monthCount+month==12 rollover bug', () {
      final diff = DateDifferenceCalculator.calculate(
        DateTime(2023, 10, 30),
        DateTime(2023, 12),
      );
      expect(diff.years, 0);
      expect(diff.months, 1);
      expect(diff.days, 1);
    });

    test('respects time-of-day across month boundaries', () {
      final diff = DateDifferenceCalculator.calculate(
        DateTime(2022, 1, 1, 23, 59),
        DateTime(2022, 2, 1, 0, 1),
      );
      expect(diff.months, 0);
      expect(diff.days, 30);
      expect(diff.hours, 0);
      expect(diff.minutes, 2);
    });

    test('normalizes mixed UTC and local inputs consistently', () {
      final utc = DateTime.utc(2025, 5, 1, 12);
      final localSameInstant = utc.toLocal();
      final diff = DateDifferenceCalculator.calculate(utc, localSameInstant);

      expect(diff.isPresent, isTrue);
      expect(diff.isZero, isTrue);
      expect(diff.duration, Duration.zero);
    });

    test('handles direction, huge spans, and ISO-8601 output in O(1)', () {
      final huge = DateDifferenceCalculator.calculate(
        DateTime.utc(1),
        DateTime.utc(9999, 12, 31, 23, 59, 59),
      );
      expect(huge.years, 9998);
      expect(huge.months, 11);
      expect(huge.days, 30);
      expect(huge.hours, 23);
      expect(huge.minutes, 59);
      expect(huge.seconds, 59);
      expect(huge.isFuture, isTrue);
      expect(huge.toIso8601Duration(), 'P9998Y11M30DT23H59M59S');

      final reverse = DateDifferenceCalculator.calculate(
        DateTime.utc(2025, 3, 10),
        DateTime.utc(2025, 3, 5),
      );
      expect(reverse.isPast, isTrue);
      expect(reverse.days, 5);
      expect(reverse.toIso8601Duration(includeSign: true), '-P5D');

      final same = DateDifferenceCalculator.calculate(
        DateTime.utc(2025, 3, 10),
        DateTime.utc(2025, 3, 10),
      );
      expect(same.isPresent, isTrue);
      expect(same.toIso8601Duration(), 'PT0S');
    });

    test('addMonthsClamped handles negative rollovers past year zero', () {
      final result = DateDifferenceCalculator.addMonthsClamped(
        DateTime.utc(1, 1, 31),
        -2,
      );
      expect(result, DateTime.utc(0, 11, 30));
    });
  });

  group('Age, business days, progress, and anniversaries', () {
    test('calculates exact age and handles future birth dates safely', () {
      final dob = DateTime(2000, 2, 29);
      expect(
        DateDifferenceCalculator.ageInYears(dob, asOf: DateTime(2025, 2, 27)),
        24,
      );
      expect(
        DateDifferenceCalculator.ageInYears(dob, asOf: DateTime(2025, 2, 28)),
        25,
      );
      expect(
        DateDifferenceCalculator.ageInYears(
          DateTime(2030),
          asOf: DateTime(2025),
        ),
        0,
      );
    });

    test('calculates business days with custom weekends and holidays', () {
      final start = DateTime(2026, 1, 5);
      final end = DateTime(2026, 1, 16);

      expect(DateDifferenceCalculator.businessDays(start, end), 9);
      expect(
        DateDifferenceCalculator.businessDays(start, end, inclusive: true),
        10,
      );
      expect(
        DateDifferenceCalculator.businessDays(end, start, inclusive: true),
        10,
      );
      expect(
        DateDifferenceCalculator.businessDays(
          start,
          end,
          inclusive: true,
          holidays: <DateTime>[
            DateTime(2026, 1, 7, 15),
            DateTime(2026, 1, 7, 9),
            DateTime(2026, 1, 10),
          ],
        ),
        9,
      );
      expect(
        DateDifferenceCalculator.businessDays(
          DateTime(2026, 1, 4),
          DateTime(2026, 1, 10),
          weekendDays: const <int>{DateTime.friday, DateTime.saturday},
          inclusive: true,
        ),
        5,
      );
    });

    test('addBusinessDays skips weekends and holidays in both directions', () {
      final friday = DateTime(2026, 1, 9, 10, 30);
      final holidayMonday = DateTime(2026, 1, 12);

      expect(
        DateDifferenceCalculator.addBusinessDays(
          friday,
          1,
          holidays: <DateTime>[holidayMonday],
        ),
        DateTime(2026, 1, 13, 10, 30),
      );

      expect(
        DateDifferenceCalculator.addBusinessDays(
          DateTime(2026, 1, 13, 10, 30),
          -1,
          holidays: <DateTime>[holidayMonday],
        ),
        friday,
      );

      expect(
        () => DateDifferenceCalculator.addBusinessDays(
          friday,
          1,
          weekendDays: const <int>{1, 2, 3, 4, 5, 6, 7},
        ),
        throwsArgumentError,
      );
    });

    test('progress clamps cleanly between 0.0 and 1.0', () {
      final start = DateTime(2026);
      final end = DateTime(2026, 1, 11);

      expect(
        DateDifferenceCalculator.progress(
          start,
          end,
          current: DateTime(2025, 12, 31),
        ),
        0.0,
      );
      expect(
        DateDifferenceCalculator.progress(
          start,
          end,
          current: DateTime(2026, 1, 6),
        ),
        closeTo(0.5, 1e-9),
      );
      expect(
        DateDifferenceCalculator.progress(
          start,
          end,
          current: DateTime(2026, 2),
        ),
        1.0,
      );
    });

    test('nextAnniversary resolves leap-day and normal dates accurately', () {
      final leapOrigin = DateTime(2020, 2, 29);
      expect(
        DateDifferenceCalculator.nextAnniversary(
          leapOrigin,
          from: DateTime(2025, 2),
        ),
        DateTime(2025, 2, 28),
      );
      expect(
        DateDifferenceCalculator.nextAnniversary(
          leapOrigin,
          from: DateTime(2025, 3),
        ),
        DateTime(2026, 2, 28),
      );
      expect(
        DateDifferenceCalculator.nextAnniversary(
          leapOrigin,
          from: DateTime(2028),
        ),
        DateTime(2028, 2, 29),
      );
    });
  });
}
