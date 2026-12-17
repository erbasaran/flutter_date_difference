import 'package:flutter_date_difference/flutter_date_difference.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(FlutterDateDifference.resetCustomLocales);

  group('52 built-in locales integrity', () {
    test('all 52 built-in locales are complete and format cleanly', () {
      final codes = FlutterDateDifference.supportedLanguages;
      expect(codes.length, 52);

      final now = DateTime(2026, 6, 15, 12);
      final past = DateTime(2024, 3, 10, 9, 30, 15);
      final future = DateTime(2027, 8, 20, 15, 45, 30);

      for (final code in codes) {
        final locale = FlutterDateDifference.resolveLocale(code);
        expect(locale.code, code);
        expect(locale.name, isNotEmpty);
        expect(locale.nativeName, isNotEmpty);
        expect(locale.now, isNotEmpty);
        expect(locale.justNow, isNotEmpty);
        expect(locale.expired, isNotEmpty);
        expect(locale.agoTemplate, contains('{value}'));
        expect(locale.inFutureTemplate, contains('{value}'));
        expect(locale.remainingTemplate, contains('{value}'));

        final dd = FlutterDateDifference(language: code);
        for (final style in DateDifferenceStyle.values) {
          final opts = DateDifferenceFormatOptions(
            style: style,
            includeWeeks: true,
            includeTime: true,
            includeSeconds: true,
          );
          expect(dd.calculate(past, future, options: opts), isNotEmpty);
          expect(dd.elapsed(past, now: now, options: opts), isNotEmpty);
          expect(dd.remaining(future, now: now, options: opts), isNotEmpty);
          expect(dd.relative(future, now: now, options: opts), isNotEmpty);
        }
      }
    });

    test('resolves BCP-47 tags, scripts, regions, and legacy aliases', () {
      expect(FlutterDateDifference.resolveLocale('en-US').code, 'en');
      expect(FlutterDateDifference.resolveLocale('tr_TR').code, 'tr');
      expect(FlutterDateDifference.resolveLocale('pt-BR').code, 'pt');
      expect(FlutterDateDifference.resolveLocale('zh-CN').code, 'zh');
      expect(FlutterDateDifference.resolveLocale('zh-Hans-SG').code, 'zh');
      expect(FlutterDateDifference.resolveLocale('zh-TW').code, 'zh_hant');
      expect(FlutterDateDifference.resolveLocale('zh_Hant_HK').code, 'zh_hant');
      expect(FlutterDateDifference.resolveLocale('nb-NO').code, 'no');
      expect(FlutterDateDifference.resolveLocale('tl-PH').code, 'fil');
      expect(FlutterDateDifference.resolveLocale('iw-IL').code, 'he');
      expect(FlutterDateDifference.resolveLocale('in-ID').code, 'id');
      expect(FlutterDateDifference.resolveLocale('unknown-ZZ').code, 'en');

      expect(FlutterDateDifference.isLanguageSupported('tr-TR'), isTrue);
      expect(FlutterDateDifference.isLanguageSupported('zh-TW'), isTrue);
      expect(FlutterDateDifference.isLanguageSupported('xx-YY'), isFalse);
    });
  });

  group('CLDR pluralization and native grammar', () {
    final base = DateTime(2025, 1, 1, 12);

    test('Russian pluralization and feminine accusative in relative mode', () {
      final ru = FlutterDateDifference(language: 'ru');
      expect(ru.calculate(base, DateTime(2026, 1, 1, 12)), '1 Год');
      expect(ru.calculate(base, DateTime(2027, 1, 1, 12)), '2 Года');
      expect(ru.calculate(base, DateTime(2030, 1, 1, 12)), '5 Лет');
      expect(ru.calculate(base, DateTime(2036, 1, 1, 12)), '11 Лет');
      expect(ru.calculate(base, DateTime(2046, 1, 1, 12)), '21 Год');
      expect(ru.calculate(base, DateTime(2047, 1, 1, 12)), '22 Года');

      expect(
        ru.elapsed(base.subtract(const Duration(minutes: 1)), now: base),
        '1 минуту назад',
      );
      expect(
        ru.relative(base.add(const Duration(minutes: 1)), now: base),
        'через 1 минуту',
      );
      expect(
        ru.remaining(base.add(const Duration(days: 5)), now: base),
        'осталось 5 дней',
      );
    });

    test('Polish, Czech, Slovenian, and Romanian plural rules', () {
      final pl = FlutterDateDifference(language: 'pl');
      expect(pl.calculate(base, DateTime(2026, 1, 1, 12)), '1 Rok');
      expect(pl.calculate(base, DateTime(2027, 1, 1, 12)), '2 Lata');
      expect(pl.calculate(base, DateTime(2030, 1, 1, 12)), '5 Lat');
      expect(
        pl.elapsed(base.subtract(const Duration(hours: 1)), now: base),
        '1 godzinę temu',
      );

      final cs = FlutterDateDifference(language: 'cs');
      expect(cs.calculate(base, DateTime(2026, 1, 1, 12)), '1 Rok');
      expect(cs.calculate(base, DateTime(2028, 1, 1, 12)), '3 Roky');
      expect(cs.calculate(base, DateTime(2030, 1, 1, 12)), '5 Let');
      expect(
        cs.elapsed(DateTime(2024, 1, 1, 12), now: base),
        'před 1 rokem',
      );
      expect(
        cs.relative(base.add(const Duration(hours: 1)), now: base),
        'za 1 hodinu',
      );

      final es = FlutterDateDifference(language: 'es');
      expect(
        es.remaining(base.add(const Duration(days: 1)), now: base),
        'queda 1 día',
      );
      expect(
        es.remaining(base.add(const Duration(days: 2)), now: base),
        'quedan 2 días',
      );

      final fr = FlutterDateDifference(language: 'fr');
      expect(
        fr.remaining(base.add(const Duration(days: 1)), now: base),
        'il reste 1 jour',
      );
      expect(
        fr.remaining(base.add(const Duration(days: 3)), now: base),
        'il reste 3 jours',
      );

      final it = FlutterDateDifference(language: 'it');
      expect(
        it.remaining(base.add(const Duration(days: 1)), now: base),
        'manca 1 giorno',
      );
      expect(
        it.remaining(base.add(const Duration(days: 2)), now: base),
        'mancano 2 giorni',
      );

      final pt = FlutterDateDifference(language: 'pt');
      expect(
        pt.remaining(base.add(const Duration(days: 1)), now: base),
        'falta 1 dia',
      );
      expect(
        pt.remaining(base.add(const Duration(days: 2)), now: base),
        'faltam 2 dias',
      );

      final sl = FlutterDateDifference(language: 'sl');
      expect(sl.calculate(base, DateTime(2026, 1, 1, 12)), '1 Leto');
      expect(sl.calculate(base, DateTime(2027, 1, 1, 12)), '2 Leti');
      expect(sl.calculate(base, DateTime(2028, 1, 1, 12)), '3 Leta');
      expect(sl.calculate(base, DateTime(2030, 1, 1, 12)), '5 Let');

      final ro = FlutterDateDifference(language: 'ro');
      expect(ro.calculate(base, DateTime(2026, 1, 1, 12)), '1 An');
      expect(ro.calculate(base, DateTime(2030, 1, 1, 12)), '5 Ani');
      expect(ro.calculate(base, DateTime(2045, 1, 1, 12)), '20 de ani');
    });

    test('Arabic pluralization, duals, and toggleable localized digits', () {
      final ar = FlutterDateDifference(language: 'ar');
      expect(ar.calculate(base, DateTime(2026, 1, 1, 12)), '١ سنة');
      expect(ar.calculate(base, DateTime(2027, 1, 1, 12)), 'سنتان');
      expect(ar.calculate(base, DateTime(2028, 1, 1, 12)), '٣ سنوات');
      expect(ar.calculate(base, DateTime(2040, 1, 1, 12)), '١٥ سنة');

      // Prepositional genitive dual ("منذ يومين" / "خلال يومين") vs nominative
      // dual ("يومان" / "متبقي يومان")
      expect(
        ar.elapsed(base.subtract(const Duration(days: 2)), now: base),
        'منذ يومين',
      );
      expect(
        ar.relative(base.add(const Duration(days: 2)), now: base),
        'خلال يومين',
      );
      expect(
        ar.remaining(base.add(const Duration(days: 2)), now: base),
        'متبقي يومان',
      );
      expect(
        ar.remaining(base.add(const Duration(days: 3)), now: base),
        'متبقي ٣ أيام',
      );

      expect(
        ar.calculate(
          base,
          DateTime(2028, 1, 1, 12),
          options: const DateDifferenceFormatOptions(useLocalizedDigits: false),
        ),
        '3 سنوات',
      );
    });

    test('German dative prepositions and preserved noun capitalization', () {
      final de = FlutterDateDifference(language: 'de');
      expect(de.calculate(base, DateTime(2025, 1, 3, 12)), '2 Tage');
      expect(
        de.elapsed(base.subtract(const Duration(days: 2)), now: base),
        'vor 2 Tagen',
      );
      expect(
        de.relative(base.add(const Duration(days: 2)), now: base),
        'in 2 Tagen',
      );
      expect(
        de.remaining(base.add(const Duration(days: 2)), now: base),
        'noch 2 Tage',
      );
    });

    test('Japanese, Chinese, Korean, Turkish, and Azerbaijani formatting', () {
      final ja = FlutterDateDifference(language: 'ja');
      expect(ja.calculate(base, DateTime(2025, 3, 1, 12)), '2か月');
      expect(ja.calculate(base, DateTime(2025, 1, 1, 15)), '3時間');
      expect(
        ja.remaining(base.add(const Duration(days: 5)), now: base),
        '残り5日',
      );

      final zh = FlutterDateDifference(language: 'zh');
      expect(zh.calculate(base, DateTime(2026, 3, 5, 12)), '1年2个月4天');
      final zhHant = FlutterDateDifference(language: 'zh-TW');
      expect(zhHant.calculate(base, DateTime(2026, 3, 5, 12)), '1年2個月4天');

      final az = FlutterDateDifference(language: 'az');
      expect(
        az.elapsed(DateTime(2024, 1, 1, 12), now: base),
        '1 il əvvəl',
      );

      final tr = FlutterDateDifference(language: 'tr');
      expect(
        tr.calculate(
          base,
          DateTime(2026, 3, 4, 12),
          options: DateDifferenceFormatOptions.natural,
        ),
        '1 Yıl, 2 Ay ve 3 Gün',
      );
    });

    test('NumeralFormatter supports all scripts including negatives', () {
      expect(NumeralFormatter.format(-42, NumeralSystem.arabicIndic), '-٤٢');
      expect(
        NumeralFormatter.format(123, NumeralSystem.easternArabicIndic),
        '۱۲۳',
      );
      expect(NumeralFormatter.format(50, NumeralSystem.devanagari), '५०');
      expect(NumeralFormatter.format(89, NumeralSystem.bengali), '৮৯');
      expect(NumeralFormatter.format(0, NumeralSystem.western), '0');
    });

    test('custom locale registration and override restoration', () {
      final baseEn = FlutterDateDifference.resolveLocale('en');
      FlutterDateDifference.registerLocale(
        baseEn.copyWith(
          code: 'en_pirate',
          name: 'Pirate',
          nativeName: 'Pirate',
          remainingTemplate: '{value} till landfall',
        ),
      );

      final pirate = FlutterDateDifference(language: 'en_pirate');
      expect(
        pirate.remaining(base.add(const Duration(days: 3)), now: base),
        '3 days till landfall',
      );

      FlutterDateDifference.unregisterLocale('en_pirate');
      expect(
        FlutterDateDifference.supportedLanguages.contains('en_pirate'),
        isFalse,
      );
      expect(FlutterDateDifference.resolveLocale('en_pirate').code, 'en');

      FlutterDateDifference.registerLocale(
        baseEn.copyWith(
          code: 'tlh',
          name: 'Klingon',
          nativeName: 'tlhIngan Hol',
        ),
      );
      expect(FlutterDateDifference.isLanguageSupported('tlh'), isTrue);
      FlutterDateDifference.unregisterLocale('tlh');
      expect(FlutterDateDifference.isLanguageSupported('tlh'), isFalse);
    });
  });
}
