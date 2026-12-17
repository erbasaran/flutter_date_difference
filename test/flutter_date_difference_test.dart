import 'package:flutter_date_difference/flutter_date_difference.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('v1.x backwards compatibility', () {
    test('two date difference matches all original v1.x expectations', () {
      final dateDiff = FlutterDateDifference(language: 'en');

      expect(
        dateDiff.calculate(
          DateTime(2022),
          DateTime(2022, 1, 1, 0, 0, 1),
        ),
        'Now',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 1, 1, 12, 16),
        ),
        '1 Minute',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 1, 1, 12, 18),
        ),
        '3 Minutes',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 1, 1, 13, 15),
        ),
        '1 Hour',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 1, 1, 14, 15),
        ),
        '2 Hours',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 1, 1, 14, 16),
        ),
        '2 Hours 1 Minute',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 1, 1, 14, 17),
        ),
        '2 Hours 2 Minutes',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 1, 2, 14, 17),
        ),
        '1 Day',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 1, 3, 14, 15),
        ),
        '2 Days',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 2, 1, 14, 15),
        ),
        '1 Month',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 3, 1, 14, 15),
        ),
        '2 Months',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 3, 2, 14, 15),
        ),
        '2 Months 1 Day',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 3, 3, 14, 15),
        ),
        '2 Months 2 Days',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2022, 8, 1, 14, 15),
        ),
        '7 Months',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2023, 1, 1, 14, 15),
        ),
        '1 Year',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2023, 2, 1, 14, 15),
        ),
        '1 Year 1 Month',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2023, 2, 2, 14, 15),
        ),
        '1 Year 1 Month 1 Day',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2023, 2, 3, 14, 15),
        ),
        '1 Year 1 Month 2 Days',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2023, 3, 3, 14, 15),
        ),
        '1 Year 2 Months 2 Days',
      );
      expect(
        dateDiff.calculate(
          DateTime(2022, 1, 1, 12, 15),
          DateTime(2025, 3, 3, 14, 15),
        ),
        '3 Years 2 Months 2 Days',
      );
    });
  });

  group('Instance isolation and customization', () {
    test('multiple instances keep completely independent language states', () {
      final en = FlutterDateDifference(language: 'en');
      final tr = FlutterDateDifference(language: 'tr');
      final de = FlutterDateDifference(language: 'de');
      final a = DateTime(2024);
      final b = DateTime(2025, 3, 4);

      expect(en.calculate(a, b), '1 Year 2 Months 3 Days');
      expect(tr.calculate(a, b), '1 Yıl 2 Ay 3 Gün');
      expect(de.calculate(a, b), '1 Jahr 2 Monate 3 Tage');

      en.setTexts(day: 'D', dayPlural: 'Ds');
      expect(en.calculate(DateTime(2024), DateTime(2024, 1, 4)), '3 Ds');
      expect(tr.calculate(DateTime(2024), DateTime(2024, 1, 4)), '3 Gün');
    });

    test('setLanguage clears prior setTexts overrides by default', () {
      final dd = FlutterDateDifference(language: 'en');
      dd.setTexts(day: 'CustomDay', dayPlural: 'CustomDays');
      expect(
        dd.calculate(DateTime(2024), DateTime(2024, 1, 3)),
        '2 CustomDays',
      );

      dd.setLanguage(language: 'tr');
      expect(dd.language, 'tr');
      expect(dd.calculate(DateTime(2024), DateTime(2024, 1, 3)), '2 Gün');
    });

    test('setTexts overrides relativeUnitOverrides for patched units', () {
      final dd = FlutterDateDifference(language: 'de');
      final now = DateTime(2025, 5, 10, 12);
      expect(
        dd.elapsed(DateTime(2025, 5, 8, 12), now: now),
        'vor 2 Tagen',
      );

      dd.setTexts(day: 'TagX', dayPlural: 'TageX');
      expect(
        dd.elapsed(DateTime(2025, 5, 8, 12), now: now),
        'vor 2 TageX',
      );

      dd.clearCustomTexts();
      expect(
        dd.elapsed(DateTime(2025, 5, 8, 12), now: now),
        'vor 2 Tagen',
      );
    });

    test('setLanguage ignores unknown language tags gracefully', () {
      final dd = FlutterDateDifference(language: 'tr');
      dd.setLanguage(language: 'xx_UNKNOWN');
      expect(dd.language, 'tr');
    });
  });

  group('Elapsed, remaining, and relative modes', () {
    final now = DateTime(2026, 6, 15, 12);

    test('elapsed formats past times naturally across languages', () {
      final en = FlutterDateDifference(language: 'en');
      final tr = FlutterDateDifference(language: 'tr');
      final de = FlutterDateDifference(language: 'de');
      final fr = FlutterDateDifference(language: 'fr');
      final ja = FlutterDateDifference(language: 'ja');

      final threeHoursAgo = now.subtract(const Duration(hours: 3));
      final twoDaysAgo = now.subtract(const Duration(days: 2));
      final tenSecondsAgo = now.subtract(const Duration(seconds: 10));
      final futureDate = now.add(const Duration(hours: 2));

      expect(en.elapsed(threeHoursAgo, now: now), '3 hours ago');
      expect(tr.elapsed(threeHoursAgo, now: now), '3 saat önce');
      expect(de.elapsed(twoDaysAgo, now: now), 'vor 2 Tagen');
      expect(fr.elapsed(twoDaysAgo, now: now), 'il y a 2 jours');
      expect(ja.elapsed(threeHoursAgo, now: now), '3時間前');

      expect(en.elapsed(tenSecondsAgo, now: now), 'Just now');
      expect(tr.elapsed(tenSecondsAgo, now: now), 'Az önce');

      expect(en.elapsed(futureDate, now: now), 'Just now');
      expect(en.elapsed(futureDate, now: now, allowFuture: true), 'in 2 hours');
    });

    test('remaining formats future deadlines and expired states', () {
      final en = FlutterDateDifference(language: 'en');
      final tr = FlutterDateDifference(language: 'tr');
      final de = FlutterDateDifference(language: 'de');
      final ja = FlutterDateDifference(language: 'ja');

      final inTwoDays = now.add(const Duration(days: 2));
      final pastDeadline = now.subtract(const Duration(minutes: 10));

      expect(en.remaining(inTwoDays, now: now), '2 days left');
      expect(tr.remaining(inTwoDays, now: now), '2 gün kaldı');
      expect(de.remaining(inTwoDays, now: now), 'noch 2 Tage');
      expect(ja.remaining(inTwoDays, now: now), '残り2日');

      expect(en.remaining(pastDeadline, now: now), 'Expired');
      expect(tr.remaining(pastDeadline, now: now), 'Süre doldu');
      expect(
        tr.remaining(pastDeadline, now: now, expiredText: 'Bitti'),
        'Bitti',
      );
    });

    test('relative formats past, future, and present bidirectionally', () {
      final en = FlutterDateDifference(language: 'en');
      final tr = FlutterDateDifference(language: 'tr');

      final past = now.subtract(const Duration(days: 4));
      final future = now.add(const Duration(days: 4));

      expect(en.relative(past, now: now), '4 days ago');
      expect(en.relative(future, now: now), 'in 4 days');
      expect(en.relative(now, now: now), 'Just now');

      expect(tr.relative(past, now: now), '4 gün önce');
      expect(tr.relative(future, now: now), '4 gün sonra');
      expect(tr.relative(now, now: now), 'Az önce');
    });
  });

  group('DateTime extensions', () {
    test('all extension helpers delegate accurately', () {
      final now = DateTime(2026, 6, 15, 12);
      final past = DateTime(2026, 6, 13, 12);
      final future = DateTime(2026, 6, 20, 12);
      final birthDate = DateTime(1995, 6, 15);

      expect(past.dateDifference(now).days, 2);
      expect(past.formattedDifference(now, language: 'tr'), '2 Gün');
      expect(past.timeAgo(now: now, language: 'tr'), '2 gün önce');
      expect(future.timeRemaining(now: now, language: 'en'), '5 days left');
      expect(future.relativeTime(now: now, language: 'en'), 'in 5 days');
      expect(birthDate.ageInYears(asOf: now), 31);
      expect(birthDate.ageDifference(asOf: now).years, 31);

      // Monday 2026-01-05 to Friday 2026-01-09
      final mon = DateTime(2026, 1, 5);
      final fri = DateTime(2026, 1, 9);
      expect(mon.isBusinessDay(), isTrue);
      expect(DateTime(2026, 1, 10).isBusinessDay(), isFalse);
      expect(mon.businessDaysUntil(fri), 4);
      expect(mon.businessDaysUntil(fri, inclusive: true), 5);
      expect(mon.addBusinessDays(5), DateTime(2026, 1, 12));
      expect(
        birthDate.nextAnniversary(from: DateTime(2026, 6, 16)),
        DateTime(2027, 6, 15),
      );
    });
  });
}
