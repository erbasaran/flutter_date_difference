import 'package:flutter/widgets.dart';
import 'package:flutter_date_difference/flutter_date_difference.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(HolidayCalendars.resetCustomCalendars);

  group('HolidayCalendars registry & integrity', () {
    test('all 38 built-in countries resolve cleanly across multiple years', () {
      final codes = HolidayCalendars.supportedCountries;
      expect(codes.length, 38);

      for (final code in codes) {
        final cal = HolidayCalendars.of(code);
        expect(cal, isNotNull);
        expect(cal!.countryCode, code);
        expect(cal.countryName, isNotEmpty);
        expect(cal.nativeCountryName, isNotEmpty);

        for (final year in const <int>[2025, 2026, 2027]) {
          final holidays = cal.holidaysForYear(year);
          expect(holidays, isNotEmpty, reason: '$code ($year) empty');
          for (var i = 0; i < holidays.length; i++) {
            expect(holidays[i].date.year, year);
            expect(holidays[i].name, isNotEmpty);
            expect(holidays[i].localName, isNotEmpty);
            if (i > 0) {
              expect(
                !holidays[i].date.isBefore(holidays[i - 1].date),
                isTrue,
                reason: '$code ($year) not sorted',
              );
            }
          }
        }
      }
    });

    test('resolves ISO codes, aliases, and BCP-47 locale tags', () {
      expect(HolidayCalendars.of('TR')?.countryCode, 'TR');
      expect(HolidayCalendars.of('tr')?.countryCode, 'TR');
      expect(HolidayCalendars.of('tr-TR')?.countryCode, 'TR');
      expect(HolidayCalendars.of('TUR')?.countryCode, 'TR');
      expect(HolidayCalendars.of('UK')?.countryCode, 'GB');
      expect(HolidayCalendars.of('en_GB')?.countryCode, 'GB');
      expect(HolidayCalendars.of('en-US')?.countryCode, 'US');
      expect(HolidayCalendars.of('UAE')?.countryCode, 'AE');
      expect(HolidayCalendars.of('zh_Hans_CN')?.countryCode, 'CN');
      expect(HolidayCalendars.of('XX'), isNull);
      expect(HolidayCalendars.isSupported('tr-TR'), isTrue);
      expect(HolidayCalendars.isSupported('ZZ'), isFalse);
    });

    test('supports custom country calendar registration and restoration', () {
      final custom = HolidayCalendar.custom(
        code: 'ACME',
        name: 'Acme Corp',
        rules: const <HolidayRule>[
          FixedHolidayRule(month: 6, day: 15, name: 'Founders Day'),
        ],
      );
      HolidayCalendars.register(custom);
      expect(HolidayCalendars.isSupported('ACME'), isTrue);
      expect(
        HolidayCalendars.of('ACME')!.isHoliday(DateTime(2026, 6, 15)),
        isTrue,
      );

      HolidayCalendars.unregister('ACME');
      expect(HolidayCalendars.isSupported('ACME'), isFalse);
    });
  });

  group('Gregorian & Orthodox Easter Computus', () {
    test('computes exact Gregorian Easter Sunday dates', () {
      expect(HolidayCalculator.gregorianEasterSunday(2024),
          DateTime.utc(2024, 3, 31));
      expect(HolidayCalculator.gregorianEasterSunday(2025),
          DateTime.utc(2025, 4, 20));
      expect(HolidayCalculator.gregorianEasterSunday(2026),
          DateTime.utc(2026, 4, 5));
      expect(HolidayCalculator.gregorianEasterSunday(2027),
          DateTime.utc(2027, 3, 28));
      expect(HolidayCalculator.gregorianEasterSunday(2028),
          DateTime.utc(2028, 4, 16));
    });

    test('computes exact Orthodox Easter Sunday dates', () {
      expect(HolidayCalculator.orthodoxEasterSunday(2024),
          DateTime.utc(2024, 5, 5));
      expect(HolidayCalculator.orthodoxEasterSunday(2025),
          DateTime.utc(2025, 4, 20));
      expect(HolidayCalculator.orthodoxEasterSunday(2026),
          DateTime.utc(2026, 4, 12));
      expect(HolidayCalculator.orthodoxEasterSunday(2027),
          DateTime.utc(2027, 5, 2));
    });
  });

  group('Turkey (TR) fixed holidays + variable custom holidays', () {
    test('includes all 7 statutory holidays with accurate startYear', () {
      final tr = HolidayCalendars.of('TR')!;
      expect(tr.hasVariableReligiousOrLunarHolidays, isTrue);

      final holidays2026 = tr.holidaysForYear(2026);
      expect(holidays2026.length, 7);
      expect(tr.holidayOn(DateTime(2026, 4, 23))?.localName,
          'Ulusal Egemenlik ve Çocuk Bayramı');
      expect(tr.holidayOn(DateTime(2026, 10, 29))?.localName,
          'Cumhuriyet Bayramı');

      // July 15 became a national holiday in 2017; May 1 in 2009
      expect(tr.isHoliday(DateTime(2016, 7, 15)), isFalse);
      expect(tr.isHoliday(DateTime(2017, 7, 15)), isTrue);
      expect(tr.isHoliday(DateTime(2008, 5)), isFalse);
      expect(tr.isHoliday(DateTime(2009, 5)), isTrue);
    });

    test('layers variable religious holidays seamlessly for business days', () {
      final tr2026 =
          HolidayCalendars.of('TR')!.withCustomHolidays(<PublicHoliday>[
        PublicHoliday(
          date: DateTime(2026, 3, 20),
          name: 'Eid al-Fitr Day 1',
          localName: 'Ramazan Bayramı 1. Gün',
        ),
        PublicHoliday(
          date: DateTime(2026, 3, 21),
          name: 'Eid al-Fitr Day 2',
          localName: 'Ramazan Bayramı 2. Gün',
        ),
        PublicHoliday(
          date: DateTime(2026, 3, 22),
          name: 'Eid al-Fitr Day 3',
          localName: 'Ramazan Bayramı 3. Gün',
        ),
      ]);

      expect(tr2026.holidaysForYear(2026).length, 10);
      expect(tr2026.holidayOn(DateTime(2026, 3, 20))?.localName,
          'Ramazan Bayramı 1. Gün');

      // 2026-04-22 (Wed) + 1 business day skips 2026-04-23 (Thu) -> 2026-04-24 (Fri)
      expect(tr2026.addBusinessDays(DateTime(2026, 4, 22), 1),
          DateTime(2026, 4, 24));

      // 2026-04-30 (Thu) + 1 business day skips May 1 (Fri) + Sat + Sun -> May 4 (Mon)
      expect(tr2026.addBusinessDays(DateTime(2026, 4, 30), 1),
          DateTime(2026, 5, 4));

      // April 2026: 30 days, 8 weekend days, 1 weekday holiday (Apr 23 Thu) -> 21 workdays
      expect(
        tr2026.businessDays(DateTime(2026, 4), DateTime(2026, 4, 30),
            inclusive: true),
        21,
      );

      // March 2026: 31 days, 9 weekend days (Mar 1 Sun + 4 Sat + 4 Sun),
      // 1 weekday custom holiday (Mar 20 Fri; Mar 21-22 are Sat-Sun) -> 21 workdays
      expect(
        tr2026.businessDays(DateTime(2026, 3), DateTime(2026, 3, 31),
            inclusive: true),
        21,
      );

      // Next holiday after April 1 -> April 23
      expect(
        tr2026.nextHoliday(from: DateTime(2026, 4))?.date,
        DateTime.utc(2026, 4, 23),
      );

      // Excluding a date via withoutDates works cleanly
      final withoutApr23 =
          tr2026.withoutDates(<DateTime>[DateTime(2026, 4, 23)]);
      expect(withoutApr23.isHoliday(DateTime(2026, 4, 23)), isFalse);
      expect(
        withoutApr23.businessDays(DateTime(2026, 4), DateTime(2026, 4, 30),
            inclusive: true),
        22,
      );
    });
  });

  group('Observed rules, cascading, Nth-weekday & non-Sat/Sun weekends', () {
    test('US federal holidays observe nearest weekday including cross-year',
        () {
      final us = HolidayCalendars.of('US')!;

      // 2026-07-04 is Saturday -> observed Friday 2026-07-03
      expect(us.isHoliday(DateTime(2026, 7, 3)), isTrue);
      expect(us.holidayOn(DateTime(2026, 7, 3))?.isObserved, isTrue);
      expect(us.isHoliday(DateTime(2026, 7, 4)), isFalse);

      // Disable observed shifting -> stays July 4
      final unshifted = us.copyWith(observeWeekendHolidays: false);
      expect(unshifted.isHoliday(DateTime(2026, 7, 4)), isTrue);
      expect(unshifted.isHoliday(DateTime(2026, 7, 3)), isFalse);

      // Nth-weekday holidays in 2026
      expect(
          us.isHoliday(DateTime(2026, 1, 19)), isTrue); // MLK Day (3rd Mon Jan)
      expect(us.isHoliday(DateTime(2026, 5, 25)),
          isTrue); // Memorial Day (last Mon May)
      expect(us.isHoliday(DateTime(2026, 11, 26)),
          isTrue); // Thanksgiving (4th Thu Nov)

      // Juneteenth started in 2021
      expect(us.isHoliday(DateTime(2020, 6, 19)), isFalse);
      expect(us.isHoliday(DateTime(2026, 6, 19)), isTrue);

      // Cross-year: Jan 1, 2022 is Saturday -> observed Friday Dec 31, 2021
      expect(us.isHoliday(DateTime(2021, 12, 31)), isTrue);
      expect(us.holidayOn(DateTime(2021, 12, 31))?.name, "New Year's Day");
    });

    test('UK cascading bank holidays shift Christmas and Boxing Day cleanly',
        () {
      final uk = HolidayCalendars.of('UK')!;

      // 2027: Dec 25 Sat, Dec 26 Sun -> Mon Dec 27 & Tue Dec 28
      expect(uk.isHoliday(DateTime(2027, 12, 27)), isTrue);
      expect(uk.isHoliday(DateTime(2027, 12, 28)), isTrue);

      // 2022: Dec 25 Sun, Dec 26 Mon -> Mon Dec 26 (Boxing Day) & Tue Dec 27 (Christmas)
      expect(uk.holidayOn(DateTime(2022, 12, 26))?.name, 'Boxing Day');
      expect(uk.holidayOn(DateTime(2022, 12, 27))?.name, 'Christmas Day');
    });

    test('Netherlands Koningsdag shifts Sunday to previous Saturday', () {
      final nl = HolidayCalendars.of('NL')!;
      // 2025-04-27 is Sunday -> Saturday 2025-04-26
      expect(nl.isHoliday(DateTime(2025, 4, 26)), isTrue);
      expect(nl.isHoliday(DateTime(2025, 4, 27)), isFalse);
      // 2026-04-27 is Monday -> stays 2026-04-27
      expect(nl.isHoliday(DateTime(2026, 4, 27)), isTrue);
    });

    test('Japan Golden Week, astronomical equinoxes, and Silver Week bridge',
        () {
      final jp = HolidayCalendars.of('JP')!;
      // 2026-05-03 is Sunday, May 4 & 5 are holidays -> substitute on Wed May 6
      expect(jp.isHoliday(DateTime(2026, 5, 4)), isTrue);
      expect(jp.isHoliday(DateTime(2026, 5, 5)), isTrue);
      expect(jp.isHoliday(DateTime(2026, 5, 6)), isTrue);
      expect(jp.holidayOn(DateTime(2026, 5, 6))?.isObserved, isTrue);

      // NAOJ official Vernal & Autumnal Equinox dates 2024–2028
      expect(HolidayCalculator.japanVernalEquinox(2024),
          DateTime.utc(2024, 3, 20));
      expect(HolidayCalculator.japanVernalEquinox(2026),
          DateTime.utc(2026, 3, 20));
      expect(HolidayCalculator.japanVernalEquinox(2027),
          DateTime.utc(2027, 3, 21));
      expect(HolidayCalculator.japanAutumnalEquinox(2024),
          DateTime.utc(2024, 9, 22));
      expect(HolidayCalculator.japanAutumnalEquinox(2026),
          DateTime.utc(2026, 9, 23));
      expect(HolidayCalculator.japanAutumnalEquinox(2028),
          DateTime.utc(2028, 9, 22));

      // Silver Week 2026: Mon Sep 21 (Respect for the Aged) & Wed Sep 23
      // (Autumnal Equinox) bridge Tue Sep 22 as Citizens' Holiday (国民の休日)!
      expect(jp.isHoliday(DateTime(2026, 9, 21)), isTrue);
      expect(jp.isHoliday(DateTime(2026, 9, 22)), isTrue);
      expect(jp.holidayOn(DateTime(2026, 9, 22))?.localName, '国民の休日');
      expect(jp.isHoliday(DateTime(2026, 9, 23)), isTrue);
    });

    test(
        'verified statutory laws for PL, HU, RO, NL, CH, SE, FI, MX, CN, EG, ID, AZ',
        () {
      // Poland: Christmas Eve Dec 24 became statutory in 2025
      final pl = HolidayCalendars.of('PL')!;
      expect(pl.isHoliday(DateTime(2024, 12, 24)), isFalse);
      expect(pl.isHoliday(DateTime(2025, 12, 24)), isTrue);
      expect(pl.holidaysForYear(2026).length, 14);

      // Hungary: Christmas Eve Dec 24 became statutory in 2026
      final hu = HolidayCalendars.of('HU')!;
      expect(hu.isHoliday(DateTime(2025, 12, 24)), isFalse);
      expect(hu.isHoliday(DateTime(2026, 12, 24)), isTrue);

      // Romania: Jan 6 & Jan 7 became statutory in 2024
      final ro = HolidayCalendars.of('RO')!;
      expect(ro.isHoliday(DateTime(2023, 1, 6)), isFalse);
      expect(ro.isHoliday(DateTime(2024, 1, 6)), isTrue);
      expect(ro.isHoliday(DateTime(2024, 1, 7)), isTrue);

      // Netherlands: Liberation Day (May 5) is statutory day off every 5 years
      final nl = HolidayCalendars.of('NL')!;
      expect(nl.isHoliday(DateTime(2025, 5, 5)), isTrue);
      expect(nl.isHoliday(DateTime(2026, 5, 5)), isFalse);
      expect(nl.isHoliday(DateTime(2030, 5, 5)), isTrue);

      // Switzerland: strictly 4 universal all-26-cantons holidays
      final ch = HolidayCalendars.of('CH')!;
      expect(ch.holidaysForYear(2026).length, 4);
      expect(ch.isHoliday(DateTime(2026, 8)), isTrue);

      // Sweden & Finland: Midsummer Day (Sat Jun 20–26) & All Saints' Day (Sat Oct 31–Nov 6)
      final se = HolidayCalendars.of('SE')!;
      final fi = HolidayCalendars.of('FI')!;
      expect(se.holidayOn(DateTime(2026, 6, 20))?.name, 'Midsummer Day');
      expect(se.holidayOn(DateTime(2026, 10, 31))?.name, "All Saints' Day");
      expect(fi.holidayOn(DateTime(2026, 6, 20))?.name, 'Midsummer Day');
      expect(fi.isHoliday(DateTime(2026, 12, 24)), isTrue);

      // Mexico: Oct 1 presidential transition every 6 years starting 2024
      final mx = HolidayCalendars.of('MX')!;
      expect(mx.isHoliday(DateTime(2024, 10)), isTrue);
      expect(mx.isHoliday(DateTime(2026, 10)), isFalse);
      expect(mx.isHoliday(DateTime(2030, 10)), isTrue);
      expect(mx.isHoliday(DateTime(2018, 12)), isTrue);

      // China: May 2 added in 2025 Labour Day reform
      final cn = HolidayCalendars.of('CN')!;
      expect(cn.isHoliday(DateTime(2024, 5, 2)), isFalse);
      expect(cn.isHoliday(DateTime(2025, 5, 2)), isTrue);

      // Egypt: Sham El-Nessim (Orthodox Easter Monday: Apr 13, 2026)
      final eg = HolidayCalendars.of('EG')!;
      expect(eg.holidayOn(DateTime(2026, 4, 13))?.name, 'Sham El-Nessim');

      // Indonesia: Good Friday, Easter Sunday (2024+), Ascension Day
      final id = HolidayCalendars.of('ID')!;
      expect(id.isHoliday(DateTime(2026, 4, 3)), isTrue); // Good Friday
      expect(id.isHoliday(DateTime(2026, 4, 5)), isTrue); // Easter Sunday
      expect(id.isHoliday(DateTime(2023, 4, 9)),
          isFalse); // Easter Sunday pre-2024
      expect(id.isHoliday(DateTime(2026, 5, 14)), isTrue); // Ascension Day

      // Azerbaijan: Jan 20 Mourning Day (non-working), Oct 18 is working day,
      // Novruz Sat/Sun 2026 (Mar 21-22) shifts to Wed/Thu Mar 25-26
      final az = HolidayCalendars.of('AZ')!;
      expect(az.isHoliday(DateTime(2026, 1, 20)), isTrue);
      expect(az.isHoliday(DateTime(2026, 10, 18)), isFalse);
      expect(az.isHoliday(DateTime(2026, 3, 25)), isTrue);
      expect(az.isHoliday(DateTime(2026, 3, 26)), isTrue);

      // New Zealand marks Matariki as variable lunar holiday
      expect(HolidayCalendars.of('NZ')!.hasVariableReligiousOrLunarHolidays,
          isTrue);
    });

    test('Canada Victoria Day falls on Monday strictly before May 25', () {
      final ca = HolidayCalendars.of('CA')!;
      expect(ca.holidayOn(DateTime(2025, 5, 19))?.name, 'Victoria Day');
      // 2026-05-25 is Monday -> strictly preceding Monday is May 18
      expect(ca.holidayOn(DateTime(2026, 5, 18))?.name, 'Victoria Day');
    });

    test('Saudi Arabia and Egypt use Fri-Sat weekends automatically', () {
      final sa = HolidayCalendars.of('SA')!;
      expect(sa.isBusinessDay(DateTime(2026, 1, 2)), isFalse); // Friday
      expect(sa.isBusinessDay(DateTime(2026, 1, 3)), isFalse); // Saturday
      expect(sa.isBusinessDay(DateTime(2026, 1, 4)), isTrue); // Sunday workday!
      expect(sa.isHoliday(DateTime(2026, 2, 22)), isTrue); // Founding Day
      expect(sa.isBusinessDay(DateTime(2026, 2, 22)), isFalse);
    });
  });

  group('FlutterDateDifference, DateTime extensions & Scope integration', () {
    test('FlutterDateDifference accepts country, calendar, and extra holidays',
        () {
      final dd = FlutterDateDifference(language: 'tr', country: 'TR');

      expect(dd.isHoliday(DateTime(2026, 4, 23)), isTrue);
      expect(dd.isBusinessDay(DateTime(2026, 4, 23)), isFalse);
      expect(
          dd.addBusinessDays(DateTime(2026, 4, 22), 1), DateTime(2026, 4, 24));

      // Ad-hoc variable holiday merges with Turkey's fixed holidays
      expect(
        dd.businessDays(
          DateTime(2026, 4),
          DateTime(2026, 4, 30),
          holidays: <DateTime>[DateTime(2026, 4, 15)],
          inclusive: true,
        ),
        20,
      );

      // Unknown explicit country throws ArgumentError to catch typos early
      expect(
        () => dd.businessDays(DateTime(2026, 4), DateTime(2026, 4, 30),
            country: 'TKR'),
        throwsArgumentError,
      );
    });

    test('DateTime extensions support country and calendar directly', () {
      expect(DateTime(2026, 4, 23).isPublicHoliday(country: 'TR'), isTrue);
      expect(
        DateTime(2026, 4, 23).publicHoliday(country: 'TR')?.localName,
        'Ulusal Egemenlik ve Çocuk Bayramı',
      );
      expect(
        DateTime(2026, 4, 22).addBusinessDays(1, country: 'TR'),
        DateTime(2026, 4, 24),
      );
      expect(
        DateTime(2026, 4).businessDaysUntil(
          DateTime(2026, 4, 30),
          country: 'TR',
          inclusive: true,
        ),
        21,
      );
      expect(DateTime(2026, 1, 4).isBusinessDay(country: 'SA'), isTrue);
      expect(DateTime(2026, 1, 2).isBusinessDay(country: 'SA'), isFalse);
    });

    testWidgets('FlutterDateDifferenceScope propagates country holidayCalendar',
        (
      tester,
    ) async {
      late bool apr23IsHoliday;
      late int aprilWorkDays;

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: FlutterDateDifferenceScope(
            language: 'tr',
            country: 'TR',
            child: Builder(
              builder: (context) {
                final dd = FlutterDateDifference.of(context);
                apr23IsHoliday = dd.isHoliday(DateTime(2026, 4, 23));
                aprilWorkDays = dd.businessDays(
                  DateTime(2026, 4),
                  DateTime(2026, 4, 30),
                  inclusive: true,
                );
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      expect(apr23IsHoliday, isTrue);
      expect(aprilWorkDays, 21);
    });
  });
}
