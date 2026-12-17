import 'package:flutter/widgets.dart';
import 'package:flutter_date_difference/flutter_date_difference.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {Locale? locale}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: locale == null
        ? child
        : Localizations(
            locale: locale,
            delegates: const <LocalizationsDelegate<dynamic>>[
              DefaultWidgetsLocalizations.delegate,
            ],
            child: child,
          ),
  );
}

void main() {
  group('DateDifferenceText and DateDifferenceBuilder widgets', () {
    testWidgets('DateDifferenceText.between renders static unsigned diff', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          DateDifferenceText.between(
            DateTime(2024),
            DateTime(2025, 3, 5),
            language: 'en',
          ),
        ),
      );

      expect(find.text('1 Year 2 Months 4 Days'), findsOneWidget);
    });

    testWidgets(
      'DateDifferenceText.remaining ticks live and fires onComplete once',
      (tester) async {
        var fakeNow = DateTime(2026, 1, 1, 12);
        final deadline = fakeNow.add(const Duration(seconds: 2));
        var completedCount = 0;

        await tester.pumpWidget(
          _wrap(
            DateDifferenceText.remaining(
              deadline,
              language: 'en',
              options: DateDifferenceFormatOptions.digitalCountdown,
              clock: () => fakeNow,
              onComplete: () => completedCount += 1,
            ),
          ),
        );

        expect(find.text('00:00:02'), findsOneWidget);
        expect(completedCount, 0);

        fakeNow = fakeNow.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('00:00:01'), findsOneWidget);
        expect(completedCount, 0);

        fakeNow = fakeNow.add(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(find.text('Expired'), findsOneWidget);
        expect(completedCount, 1);

        // No further callbacks or leaks after completion.
        await tester.pump(const Duration(seconds: 5));
        expect(completedCount, 1);
      },
    );

    testWidgets('picks up ambient Localizations locale automatically', (
      tester,
    ) async {
      final now = DateTime(2026, 6, 15, 12);
      final target = now.subtract(const Duration(days: 3));

      await tester.pumpWidget(
        _wrap(
          DateDifferenceText.elapsed(target, reference: now),
          locale: const Locale('tr'),
        ),
      );

      expect(find.text('3 gün önce'), findsOneWidget);
    });

    testWidgets('DateDifferenceBuilder exposes both structured diff and text', (
      tester,
    ) async {
      final from = DateTime(2026);
      final to = DateTime(2026, 1, 11);

      await tester.pumpWidget(
        _wrap(
          DateDifferenceBuilder(
            target: to,
            reference: from,
            mode: DateDifferenceMode.difference,
            language: 'de',
            builder: (context, diff, formatted) {
              return Text('$formatted (${diff.totalDays})');
            },
          ),
        ),
      );

      expect(find.text('10 Tage (10)'), findsOneWidget);
    });
  });
}
