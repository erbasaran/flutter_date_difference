import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_date_difference/flutter_date_difference.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(FlutterDateDifference.resetDefaults);

  group('Calendar day formatting', () {
    test('formats Today, Yesterday, Tomorrow, and multi-day deltas', () {
      final now = DateTime(2026, 6, 15, 22, 30);
      final tr = FlutterDateDifference(language: 'tr');
      final en = FlutterDateDifference(language: 'en');

      // Same calendar day even 22 hours earlier
      final earlierToday = DateTime(2026, 6, 15, 0, 15);
      expect(tr.calendarDay(earlierToday, now: now), 'Bugün');
      expect(en.calendarDay(earlierToday, now: now), 'Today');

      // Yesterday & Tomorrow ignoring hours
      final yesterdayLate = DateTime(2026, 6, 14, 23, 59);
      final tomorrowEarly = DateTime(2026, 6, 16, 0, 1);
      expect(tr.calendarDay(yesterdayLate, now: now), 'Dün');
      expect(en.calendarDay(yesterdayLate, now: now), 'Yesterday');
      expect(tr.calendarDay(tomorrowEarly, now: now), 'Yarın');
      expect(en.calendarDay(tomorrowEarly, now: now), 'Tomorrow');

      // Remaining mode on yesterday shows expired
      expect(
        tr.calendarDay(
          yesterdayLate,
          now: now,
          mode: DateDifferenceMode.remaining,
        ),
        'Süre doldu',
      );

      // Multi-day past & future
      expect(
        tr.calendarDay(DateTime(2026, 6, 10, 8), now: now),
        '5 gün önce',
      );
      expect(
        tr.calendarDay(DateTime(2026, 6, 20, 8), now: now),
        '5 gün sonra',
      );
      expect(
        tr.calendarDay(
          DateTime(2026, 6, 20, 8),
          now: now,
          mode: DateDifferenceMode.remaining,
        ),
        '5 gün kaldı',
      );

      // Extension shortcut
      expect(earlierToday.calendarDay(now: now, language: 'de'), 'Heute');
      expect(now.calendarDaysUntil(tomorrowEarly), 1);
      expect(now.calendarDaysUntil(yesterdayLate), -1);
    });
  });

  group('Duration formatting & DateDifference helpers', () {
    test('formatDuration and Duration extension format accurately', () {
      final tr = FlutterDateDifference(language: 'tr');
      const dur = Duration(hours: 2, minutes: 35);

      expect(tr.formatDuration(dur), '2 Saat 35 Dakika');
      expect(dur.formattedDifference(language: 'tr'), '2 Saat 35 Dakika');
      expect(
        const Duration(minutes: 4, seconds: 9).toDigitalCountdown(),
        '00:04:09',
      );
      expect(
        const Duration(days: 3).formattedDifference(
          language: 'tr',
          mode: DateDifferenceMode.remaining,
        ),
        '3 gün kaldı',
      );

      final negDiff = const Duration(hours: -5).toDateDifference();
      expect(negDiff.isPast, isTrue);
      expect(negDiff.hours, 5);
      expect(negDiff.signedDuration, const Duration(hours: -5));
    });

    test('DateDifference implements Comparable and formatting extensions', () {
      final now = DateTime(2026, 5, 10, 12);
      final past = DateDifferenceCalculator.calculate(
        now,
        now.subtract(const Duration(days: 2)),
      );
      final same = DateDifferenceCalculator.calculate(now, now);
      final future = DateDifferenceCalculator.calculate(
        now,
        now.add(const Duration(days: 3)),
      );

      final list = <DateDifference>[future, past, same]..sort();
      expect(list, <DateDifference>[past, same, future]);

      expect(same.isSameDay, isTrue);
      expect(past.isSameDay, isFalse);

      expect(past.format(language: 'en'), '2 Days');
      expect(past.formatElapsed(language: 'tr'), '2 gün önce');
      expect(future.formatRemaining(language: 'tr'), '3 gün kaldı');
      expect(future.formatRelative(language: 'en'), 'in 3 days');
    });
  });

  group('Global defaults and copyWith', () {
    test('setDefaultLanguage and setDefaultOptions apply cleanly', () {
      FlutterDateDifference.setDefaultLanguage('tr');
      FlutterDateDifference.setDefaultOptions(
        DateDifferenceFormatOptions.short,
      );

      final dd = FlutterDateDifference();
      expect(dd.language, 'tr');
      expect(
        dd.calculate(DateTime(2025), DateTime(2026, 3)),
        '1 yıl 2 ay',
      );
      expect(
        DateTime(2025).formattedDifference(DateTime(2026, 3)),
        '1 yıl 2 ay',
      );

      // copyWith preserves locale unless overridden
      final derived = dd.copyWith(
        defaultOptions: DateDifferenceFormatOptions.compact,
      );
      expect(derived.language, 'tr');
      expect(
        derived.calculate(DateTime(2025), DateTime(2026, 3)),
        '1y 2ay',
      );

      // Value equality on locales and unit labels
      expect(
        FlutterDateDifference.resolveLocale('tr'),
        FlutterDateDifference.resolveLocale('tr-TR'),
      );
    });
  });

  group('Reactive streams', () {
    test('watch emits countdown ticks and auto-closes upon expiration',
        () async {
      var fakeNow = DateTime(2026, 1, 1, 12);
      final target = fakeNow.add(const Duration(seconds: 2));
      final dd = FlutterDateDifference(language: 'en');

      final values = <String>[];
      final done = Completer<void>();

      final sub = dd.watch(
        target,
        mode: DateDifferenceMode.remaining,
        options: DateDifferenceFormatOptions.digitalCountdown,
        interval: const Duration(milliseconds: 20),
        clock: () {
          final current = fakeNow;
          fakeNow = fakeNow.add(const Duration(seconds: 1));
          return current;
        },
      ).listen(
        values.add,
        onDone: done.complete,
      );

      await done.future.timeout(const Duration(seconds: 2));
      await sub.cancel();

      expect(values, <String>['00:00:02', '00:00:01', '00:00:00']);
    });

    test('watchDifference emits initial value and stops cleanly on cancel',
        () async {
      final now = DateTime(2026, 1, 1, 12);
      final target = now.add(const Duration(hours: 5));

      final first = await FlutterDateDifference.watchDifference(
        target,
        clock: () => now,
      ).first;

      expect(first.hours, 5);
      expect(first.isFuture, isTrue);
    });
  });

  group('FlutterDateDifferenceScope and FlutterDateDifference.of(context)', () {
    testWidgets(
        'descendants inherit scope language and options and rebuild on switch',
        (
      tester,
    ) async {
      final now = DateTime(2026, 6, 15, 12);
      final target = now.subtract(const Duration(days: 2));

      Widget buildApp(String lang, DateDifferenceFormatOptions opts) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: FlutterDateDifferenceScope(
            language: lang,
            options: opts,
            child: Builder(
              builder: (context) {
                final dd = FlutterDateDifference.of(context);
                return Column(
                  children: <Widget>[
                    Text('of:${dd.elapsed(target, now: now)}'),
                    DateDifferenceText.elapsed(target, reference: now),
                  ],
                );
              },
            ),
          ),
        );
      }

      await tester.pumpWidget(
        buildApp('tr', DateDifferenceFormatOptions.standard),
      );
      expect(find.text('of:2 gün önce'), findsOneWidget);
      expect(find.text('2 gün önce'), findsOneWidget);

      await tester.pumpWidget(
        buildApp('en', DateDifferenceFormatOptions.compact),
      );
      expect(find.text('of:2d ago'), findsOneWidget);
      expect(find.text('2d ago'), findsOneWidget);
    });
  });
}
