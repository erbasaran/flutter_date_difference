import 'package:flutter_date_difference/flutter_date_difference.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final dd = FlutterDateDifference(language: 'en');
  final start = DateTime(2025, 1, 1, 10);

  group('Formatting styles and presets', () {
    test('short and compact styles format accurately', () {
      final end = DateTime(2026, 3, 10, 14, 30, 15);
      expect(
        dd.calculate(start, end, options: DateDifferenceFormatOptions.short),
        '1 yr 2 mos 9 days',
      );
      expect(
        dd.calculate(start, end, options: DateDifferenceFormatOptions.compact),
        '1y 2mo 9d',
      );
      expect(
        dd.calculate(
          start,
          end,
          options: DateDifferenceFormatOptions.detailed,
        ),
        '1 Year 2 Months 9 Days 4 Hours 30 Minutes 15 Seconds',
      );
    });

    test('digital countdown formats HH:MM:SS, multi-day, and MM:SS', () {
      final twoHours = start.add(
        const Duration(hours: 2, minutes: 5, seconds: 9),
      );
      expect(
        dd.remaining(
          twoHours,
          now: start,
          options: DateDifferenceFormatOptions.digitalCountdown,
        ),
        '02:05:09',
      );

      final multiDay = start.add(
        const Duration(days: 3, hours: 4, minutes: 15, seconds: 30),
      );
      expect(
        dd.remaining(
          multiDay,
          now: start,
          options: DateDifferenceFormatOptions.digitalCountdown,
        ),
        '3d 04:15:30',
      );

      final otpEnd = start.add(const Duration(minutes: 4, seconds: 7));
      expect(
        dd.remaining(
          otpEnd,
          now: start,
          options: const DateDifferenceFormatOptions(
            style: DateDifferenceStyle.digital,
            units: <DateDifferenceUnit>{
              DateDifferenceUnit.minute,
              DateDifferenceUnit.second,
            },
          ),
        ),
        '04:07',
      );
    });

    test('includeWeeks splits calendar days into weeks and days', () {
      final end = DateTime(2025, 1, 18, 10);
      expect(
        dd.calculate(
          start,
          end,
          options: const DateDifferenceFormatOptions(includeWeeks: true),
        ),
        '2 Weeks 3 Days',
      );
    });

    test('explicit units roll up omitted larger units without data loss', () {
      final end = start.add(const Duration(days: 45, hours: 4, minutes: 15));

      expect(
        dd.calculate(
          start,
          end,
          options: const DateDifferenceFormatOptions(
            units: <DateDifferenceUnit>{
              DateDifferenceUnit.day,
              DateDifferenceUnit.hour,
            },
          ),
        ),
        '45 Days 4 Hours',
      );

      final twoDaysThreeHours = start.add(
        const Duration(days: 2, hours: 3, minutes: 15),
      );
      expect(
        dd.calculate(
          start,
          twoDaysThreeHours,
          options: const DateDifferenceFormatOptions(
            units: <DateDifferenceUnit>{
              DateDifferenceUnit.hour,
              DateDifferenceUnit.minute,
            },
          ),
        ),
        '51 Hours 15 Minutes',
      );

      expect(
        dd.calculate(
          DateTime(2023),
          DateTime(2025, 4, 6),
          options: const DateDifferenceFormatOptions(
            units: <DateDifferenceUnit>{
              DateDifferenceUnit.month,
              DateDifferenceUnit.day,
            },
          ),
        ),
        '27 Months 5 Days',
      );

      expect(
        dd.calculate(
          start,
          start.add(const Duration(minutes: 2, seconds: 5)),
          options: const DateDifferenceFormatOptions(
            units: <DateDifferenceUnit>{DateDifferenceUnit.second},
          ),
        ),
        '125 Seconds',
      );
    });

    test('maxUnits rounding and carry-up works across unit boundaries', () {
      expect(
        dd.calculate(
          start,
          start.add(const Duration(hours: 1, minutes: 45)),
          options: const DateDifferenceFormatOptions(maxUnits: 1, round: true),
        ),
        '2 Hours',
      );

      expect(
        dd.calculate(
          start,
          start.add(const Duration(hours: 23, minutes: 45)),
          options: const DateDifferenceFormatOptions(maxUnits: 1, round: true),
        ),
        '1 Day',
      );

      expect(
        dd.calculate(
          DateTime(2025),
          DateTime(2025, 12, 21),
          options: const DateDifferenceFormatOptions(maxUnits: 1, round: true),
        ),
        '1 Year',
      );

      expect(
        dd.elapsed(
          start.subtract(const Duration(days: 1, hours: 2)),
          now: start,
          options: DateDifferenceFormatOptions.social,
        ),
        'Yesterday',
      );
      expect(
        dd.elapsed(
          start.subtract(const Duration(days: 1, hours: 18)),
          now: start,
          options: DateDifferenceFormatOptions.social,
        ),
        '2 days ago',
      );
      expect(
        dd.relative(
          start.add(const Duration(days: 1, hours: 2)),
          now: start,
          options: DateDifferenceFormatOptions.social,
        ),
        'Tomorrow',
      );
    });

    test('conjunctions, custom separators, and casing transformations', () {
      expect(
        dd.calculate(
          DateTime(2023),
          DateTime(2024, 3),
          options: DateDifferenceFormatOptions.natural,
        ),
        '1 Year and 2 Months',
      );
      expect(
        dd.calculate(
          DateTime(2023),
          DateTime(2024, 3, 4),
          options: DateDifferenceFormatOptions.natural,
        ),
        '1 Year, 2 Months and 3 Days',
      );
      expect(
        dd.calculate(
          DateTime(2023),
          DateTime(2024, 3, 4),
          options: const DateDifferenceFormatOptions(
            separator: ' · ',
            casing: DateDifferenceCasing.lower,
          ),
        ),
        '1 year · 2 months · 3 days',
      );
      expect(
        dd.relative(
          start.add(const Duration(days: 2)),
          now: start,
          options: const DateDifferenceFormatOptions(
            casing: DateDifferenceCasing.sentence,
          ),
        ),
        'In 2 days',
      );
    });
  });
}
