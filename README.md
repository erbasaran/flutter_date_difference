# flutter_date_difference

[![pub package](https://img.shields.io/pub/v/flutter_date_difference.svg)](https://pub.dev/packages/flutter_date_difference)
[![Documentation](https://img.shields.io/badge/docs-interactive%20playground-0969da.svg)](https://erbasaran.github.io/flutter_date_difference/)
[![License: BSD-2-Clause](https://img.shields.io/badge/license-BSD--2--Clause-blue.svg)](LICENSE)

A zero-dependency, production-ready Flutter & Dart package for calculating and formatting **exact calendar date differences**, **elapsed time ("time ago")**, **remaining countdowns ("time left")**, **bidirectional relative timestamps**, **ages**, **business days**, and **interval progress** — complete with **52 built-in languages**, **CLDR pluralization**, **38 country holiday calendars**, **DateTime extensions**, and **live auto-updating Flutter widgets**.

> **Full Documentation & Interactive Playground:** [erbasaran.github.io/flutter_date_difference](https://erbasaran.github.io/flutter_date_difference/)  
> Quick links: [Live Playground](https://erbasaran.github.io/flutter_date_difference/#playground) · [API & Formatting Modes](https://erbasaran.github.io/flutter_date_difference/#modes) · [Options & Presets](https://erbasaran.github.io/flutter_date_difference/#options) · [52 Languages Explorer](https://erbasaran.github.io/flutter_date_difference/#languages) · [38 Holiday Calendars](https://erbasaran.github.io/flutter_date_difference/#holidays)

---

## Features

- **Exact `O(1)` Calendar Math** — Accurate Gregorian leap-year rules (including 100/400 century years), clamped month-end transitions (`Jan 31 -> Feb 28/29`, `Feb 29 -> Feb 28`), DST-safe wall-clock day boundaries, and mixed UTC/local normalization.
- **4 Semantic Display Modes**
  - **Date Difference** (`calculate`): `"3 Years 2 Months 2 Days"` / `"3 Yıl 2 Ay 2 Gün"`
  - **Elapsed Time / Time Ago** (`elapsed` / `.timeAgo()`): `"3 hours ago"` / `"3 saat önce"` / `"vor 3 Stunden"`
  - **Remaining Time / Countdown** (`remaining` / `.timeRemaining()`): `"2 days left"` / `"2 gün kaldı"` / `"noch 2 Tage"` / `"残り2日"`
  - **Bidirectional Relative** (`relative` / `.relativeTime()`): past `"2 days ago"`, future `"in 2 days"`, present `"Just now"`, plus optional `"Yesterday"` / `"Tomorrow"`
- **52 Built-in Languages with Native CLDR Grammar** — Proper grammatical singular/dual/few/many/other rules for Slavic (Russian, Ukrainian, Polish, Czech, Slovak, Croatian, Serbian, Slovenian), Arabic (nominative `يومان` vs prepositional `منذ يومين`), Hebrew, Baltic, Romanian, German dative prepositions, Spanish/Portuguese/Italian/Greek/Bulgarian singular/plural verb agreement, CJK durations, and toggleable localized numeral scripts (`٠-٩`, `۰-۹`, `०-९`, `০-৯`).
- **Rich Formatting Options & Presets** — `full`, `short`, `compact`, and `digital` (`"02:15:30"` / `"3d 02:15:30"`) styles, `maxUnits`, `round` with carry-up, `includeWeeks`, `includeTime`, `includeSeconds`, explicit `units` roll-up, natural conjunctions (`"1 Year, 2 Months and 3 Days"`), `calendarDay` (`"Today"` / `"Yesterday"` / `"Tomorrow"`), raw `Duration` formatting, and locale-aware casing.
- **38 Built-in Country Public Holiday Calendars & Working Days** — Ready-to-use national fixed & algorithmic movable holidays (including Gregorian/Orthodox Easter, Nth-weekday holidays, weekend substitution/observed rules, and country-specific weekends such as Fri–Sat for Saudi Arabia & Egypt), plus one-liner layering for variable lunar/religious/company holidays (`withCustomHolidays`, `withExtraHolidays`).
- **Real-World Date Utilities & Reactive Streams** — Structured `Comparable` `DateDifference` model (with `.format()` and `P1Y2M3DT4H` ISO-8601 output), `watch()` / `watchDifference()` streams for BLoC/Riverpod, exact `age` & `ageInYears`, `businessDays` / `isBusinessDay` / `addBusinessDays`, `progress(start, end)`, and `nextAnniversary`.
- **Idiomatic Flutter Widgets & Scope** — `FlutterDateDifferenceScope` (`InheritedWidget`), `FlutterDateDifference.of(context)`, `DateDifferenceBuilder`, and `DateDifferenceText` with adaptive battery-friendly timers, ambient `Localizations` integration, and `onComplete` callbacks.
- **Zero External Dependencies & Full Platform Support** — Works on Android, iOS, Web (JS & **WASM**), macOS, Windows, and Linux.
- **Instance-Safe & Extensible** — No global mutable state collisions; register custom locales or override any built-in language with `FlutterDateDifference.registerLocale`.

---

## Installation

Install with the Flutter CLI:

```bash
flutter pub add flutter_date_difference
```

Or add `flutter_date_difference` to your `pubspec.yaml`:

```yaml
dependencies:
  flutter_date_difference: ^2.0.0
```

Then run `flutter pub get`.

---

## Quick Start

### 1. Date Difference Between Two Dates

```dart
import 'package:flutter_date_difference/flutter_date_difference.dart';

final diff = FlutterDateDifference(language: 'en');

print(diff.calculate(DateTime(2023, 1, 1), DateTime(2023, 1, 2)));
// 1 Day

print(diff.calculate(DateTime(2023, 1, 1), DateTime(2025, 4, 1)));
// 2 Years 3 Months

print(diff.calculate(DateTime(2023, 1, 1), DateTime(2026, 5, 28)));
// 3 Years 4 Months 27 Days

// Natural prose with conjunctions
print(diff.calculate(
  DateTime(2023, 1, 1),
  DateTime(2026, 5, 28),
  options: DateDifferenceFormatOptions.natural,
));
// 3 Years, 4 Months and 27 Days
```

### 2. Elapsed Time ("Time Ago" / Geçen Süre)

```dart
final tr = FlutterDateDifference(language: 'tr');
final en = FlutterDateDifference(language: 'en');
final de = FlutterDateDifference(language: 'de');

final threeHoursAgo = DateTime.now().subtract(const Duration(hours: 3));
final twoDaysAgo = DateTime.now().subtract(const Duration(days: 2));

print(en.elapsed(threeHoursAgo)); // 3 hours ago
print(tr.elapsed(threeHoursAgo)); // 3 saat önce
print(de.elapsed(twoDaysAgo));    // vor 2 Tagen

// Social-feed style with rounded largest unit & "Yesterday"
final yesterday = DateTime.now().subtract(const Duration(days: 1));
print(tr.elapsed(yesterday, options: DateDifferenceFormatOptions.social)); // Dün
```

### 3. Remaining Time / Countdown (Kalan Süre)

```dart
final deadline = DateTime.now().add(
  const Duration(days: 2, hours: 5, minutes: 30, seconds: 15),
);

final en = FlutterDateDifference(language: 'en');
final tr = FlutterDateDifference(language: 'tr');

print(en.remaining(deadline));
// 2 days left

print(tr.remaining(deadline, options: DateDifferenceFormatOptions.countdown));
// 2 gün 5 saat 30 dakika 15 saniye kaldı

print(en.remaining(deadline, options: DateDifferenceFormatOptions.digitalCountdown));
// 2d 05:30:15

// Expired deadlines
final past = DateTime.now().subtract(const Duration(minutes: 5));
print(tr.remaining(past)); // Süre doldu
print(tr.remaining(past, expiredText: 'Kampanya bitti')); // Kampanya bitti
```

### 4. Bidirectional Relative Time

```dart
final en = FlutterDateDifference(language: 'en');
final tr = FlutterDateDifference(language: 'tr');

final past = DateTime.now().subtract(const Duration(days: 4));
final future = DateTime.now().add(const Duration(days: 4));

print(en.relative(past));   // 4 days ago
print(en.relative(future)); // in 4 days

print(tr.relative(past));   // 4 gün önce
print(tr.relative(future)); // 4 gün sonra
```

### 5. Structured `DateDifference` Breakdown

```dart
final result = FlutterDateDifference.between(
  DateTime(2024, 1, 31, 10, 0),
  DateTime(2025, 3, 15, 14, 30, 45),
);

print(result.years);               // 1
print(result.months);              // 1
print(result.days);                // 15
print(result.hours);               // 4
print(result.minutes);             // 30
print(result.seconds);             // 45
print(result.totalDays);           // 409
print(result.isFuture);            // true
print(result.toIso8601Duration()); // P1Y1M15DT4H30M45S
```

### 6. Formatting Styles & Custom Units

```dart
final start = DateTime(2024, 1, 1, 10, 0, 0);
final end = DateTime(2024, 3, 20, 14, 35, 10);
final dd = FlutterDateDifference(language: 'en');

// Short & compact
dd.calculate(start, end, options: DateDifferenceFormatOptions.short);
// "2 mos 19 days"

dd.calculate(start, end, options: DateDifferenceFormatOptions.compact);
// "2mo 19d"

// Include weeks
dd.calculate(start, end, options: const DateDifferenceFormatOptions(includeWeeks: true));
// "2 Months 2 Weeks 5 Days"

// Roll up into specific units only (e.g. total days + hours)
dd.calculate(
  start,
  end,
  options: const DateDifferenceFormatOptions(
    units: {DateDifferenceUnit.day, DateDifferenceUnit.hour},
  ),
);
// "79 Days 4 Hours"
```

> Explore all 8 built-in presets (`standard`, `detailed`, `short`, `compact`, `countdown`, `digitalCountdown`, `social`, `natural`) and test combinations live in the [Interactive Playground](https://erbasaran.github.io/flutter_date_difference/#playground) or [Options Reference](https://erbasaran.github.io/flutter_date_difference/#options).

### 7. `DateTime` Extensions

```dart
final createdAt = DateTime.now().subtract(const Duration(minutes: 42));
final deadline = DateTime.now().add(const Duration(days: 3));
final birthday = DateTime(1995, 6, 15);

print(createdAt.timeAgo(language: 'tr'));          // 42 dakika önce
print(deadline.timeRemaining(language: 'en'));     // 3 days left
print(deadline.relativeTime(language: 'de'));      // in 3 Tagen
print(birthday.ageInYears());                      // exact completed age
print(DateTime(2026, 1, 5).businessDaysUntil(DateTime(2026, 1, 16))); // 9
```

### 8. Age, Business Days, Country Public Holidays, Progress & Anniversaries

```dart
final dd = FlutterDateDifference(language: 'tr');

// Age calculation (handles Feb 29 leap-day birthdays)
print(dd.age(DateTime(1995, 5, 15)));
print(dd.ageInYears(DateTime(1995, 5, 15)));

// One-liner working days using a built-in country calendar (Turkey's fixed
// national holidays + weekends automatically applied!) + manual variable days
final workingDays = dd.businessDays(
  DateTime(2026, 3, 1),
  DateTime(2026, 4, 30),
  country: 'TR',
  holidays: [
    DateTime(2026, 3, 20), // Ramazan Bayramı 1. Gün (variable lunar holiday)
    DateTime(2026, 3, 21),
    DateTime(2026, 3, 22),
  ],
  inclusive: true,
);

// Or compose a reusable country + custom calendar once and reuse everywhere
final tr2026 = HolidayCalendars.of('TR')!.withCustomHolidays([
  PublicHoliday(
    date: DateTime(2026, 3, 20),
    name: 'Eid al-Fitr Day 1',
    localName: 'Ramazan Bayramı 1. Gün',
  ),
]);

print(tr2026.isHoliday(DateTime(2026, 4, 23)));            // true
print(tr2026.holidayOn(DateTime(2026, 4, 23))?.localName); // Ulusal Egemenlik ve Çocuk Bayramı
print(tr2026.addBusinessDays(DateTime(2026, 4, 22), 1));   // 2026-04-24 (skips Apr 23!)
print(tr2026.nextHoliday(from: DateTime(2026, 4, 1)));     // PublicHoliday(2026-04-23: ...)

// DateTime extensions also accept `country` or `calendar` directly
DateTime(2026, 4, 22).addBusinessDays(1, country: 'TR');   // 2026-04-24
DateTime(2026, 4, 23).isPublicHoliday(country: 'TR');      // true
DateTime(2026, 1, 4).isBusinessDay(country: 'SA');         // true (Sun is workday in SA; Fri-Sat weekend!)

// Progress ratio (0.0 .. 1.0) for subscriptions or countdown bars
final progress = dd.progress(DateTime(2026, 1, 1), DateTime(2026, 12, 31));

// Next upcoming birthday / anniversary
final nextBirthday = dd.nextAnniversary(DateTime(1995, 5, 15));
```

#### Built-in Country Holiday Calendars (38 Countries)

Each calendar provides statutory fixed holidays, deterministic movable holidays (Gregorian/Orthodox Easter, Nth-weekday rules, weekend observation rules), and that country's official weekend schedule:

- **Europe & Caucasus (23)**: `AT`, `AZ`, `BE`, `CH`, `CZ`, `DE`, `DK`, `ES`, `FI`, `FR`, `GB` (`UK`), `GR`, `HU`, `IT`, `NL`, `NO`, `PL`, `PT`, `RO`, `RU`, `SE`, `TR`, `UA`
- **Americas, Asia-Pacific & MENA (15)**: `AE` (`UAE`), `AU`, `BR`, `CA`, `CN`, `EG`, `ID`, `IN`, `JP`, `KR`, `MX`, `NZ`, `SA`, `US`, `ZA`

> **Note on Lunar / Religious Variable Holidays**: Countries with `hasVariableReligiousOrLunarHolidays == true` (such as `TR`, `SA`, `AE`, `EG`, `AZ`, `CN`, `KR`, `IN`, `ID`, `NZ`) include all fixed national statutory holidays automatically, while variable lunar/religious dates (such as Ramazan/Kurban Bayramı, Lunar New Year, Diwali, or Matariki) are intentionally added explicitly via `withCustomHolidays(...)`, `withExtraHolidays(...)`, or `holidays: [...]` so dates are always 100% accurate to official announcements. You can also register any additional country with `HolidayCalendars.register(...)`.
>
> Browse resolved 2025–2028 holiday schedules and calculate working days interactively in the [38 Country Holiday Calendars Explorer](https://erbasaran.github.io/flutter_date_difference/#holidays).

### 9. Calendar Day Labels & Raw `Duration` Formatting

```dart
final tr = FlutterDateDifference(language: 'tr');

// Date-only comparison (ignores time-of-day — ideal for chat headers & due dates)
print(tr.calendarDay(DateTime.now()));                                 // Bugün
print(tr.calendarDay(DateTime.now().subtract(const Duration(days: 1)))); // Dün
print(tr.calendarDay(DateTime.now().add(const Duration(days: 1))));      // Yarın

// Format raw Duration directly
print(const Duration(hours: 2, minutes: 35).formattedDifference(language: 'tr'));
// 2 Saat 35 Dakika

print(const Duration(minutes: 4, seconds: 9).toDigitalCountdown());
// 00:04:09
```

### 10. Reactive Streams (BLoC / Riverpod / ViewModels)

```dart
final tr = FlutterDateDifference(language: 'tr');

// Emits formatted countdown updates and closes automatically when expired
final Stream<String> countdownStream = tr.watch(
  saleEndsAt,
  mode: DateDifferenceMode.remaining,
  options: DateDifferenceFormatOptions.digitalCountdown,
);

// Or observe structured DateDifference snapshots directly
final Stream<DateDifference> diffStream = FlutterDateDifference.watchDifference(
  saleEndsAt,
  stopAtZero: true,
);
```

### 11. Live Auto-Updating Flutter Widgets & App-Wide Scope

```dart
// Configure once at the root of your app (optional — otherwise uses MaterialApp.locale)
FlutterDateDifferenceScope(
  language: 'tr',
  options: DateDifferenceFormatOptions.social,
  child: MyApp(),
);

// Inside any descendant build():
final dd = FlutterDateDifference.of(context);
Text(dd.elapsed(post.createdAt));

// Automatically ticks and inherits scope / ambient Locale
DateDifferenceText.elapsed(post.createdAt)

// Live countdown with completion callback
DateDifferenceText.remaining(
  offerEndsAt,
  options: DateDifferenceFormatOptions.digitalCountdown,
  onComplete: () => debugPrint('Countdown completed!'),
)

// Full custom widget layout with DateDifferenceBuilder
DateDifferenceBuilder(
  target: offerEndsAt,
  mode: DateDifferenceMode.remaining,
  options: DateDifferenceFormatOptions.countdown,
  builder: (context, diff, formatted) {
    return Chip(
      avatar: const Icon(Icons.timer_outlined),
      label: Text(formatted),
    );
  },
)
```

> Prefer configuring app-wide defaults outside the widget tree? Call `FlutterDateDifference.setDefaultLanguage('tr')` and `FlutterDateDifference.setDefaultOptions(...)` in `main()`.

---

## Customization & Custom Locales

### Override Words Per Instance

```dart
final dd = FlutterDateDifference(language: 'en');
dd.setTexts(
  now: 'Right now',
  year: 'Yr',
  yearPlural: 'Yrs',
  day: 'Day',
  dayPlural: 'Days',
  remainingTemplate: '{value} to go',
);
```

### Register a Custom Language Globally

```dart
final base = FlutterDateDifference.resolveLocale('en');
FlutterDateDifference.registerLocale(
  base.copyWith(
    code: 'en_pirate',
    name: 'Pirate English',
    nativeName: 'Pirate',
    justNow: 'Just a moment ago, matey',
    remainingTemplate: '{value} till landfall',
  ),
);

final pirate = FlutterDateDifference(language: 'en_pirate');
```

### Control Localized Numerals (Arabic, Persian, Hindi, Bengali)

```dart
final ar = FlutterDateDifference(language: 'ar');

// Uses Eastern Arabic numerals by default: "٣ أيام"
print(ar.calculate(DateTime(2025, 1, 1), DateTime(2025, 1, 4)));

// Switch to Western digits (0-9): "3 أيام"
print(ar.calculate(
  DateTime(2025, 1, 1),
  DateTime(2025, 1, 4),
  options: const DateDifferenceFormatOptions(useLocalizedDigits: false),
));
```

---

## Supported Languages (52 Built-in)

BCP-47 tags and regional variants (such as `en-US`, `tr_TR`, `pt-BR`, `zh-TW`, `zh-Hant`, `nb-NO`, `tl-PH`) are resolved automatically. Search and preview live formatted phrases across all 52 languages in the [Languages Explorer](https://erbasaran.github.io/flutter_date_difference/#languages).

| Code | Language | Native Name | Code | Language | Native Name |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `af` | Afrikaans | Afrikaans | `lt` | Lithuanian | Lietuvių |
| `ar` | Arabic | العربية | `lv` | Latvian | Latviešu |
| `az` | Azerbaijani | Azərbaycan dili | `ms` | Malay | Bahasa Melayu |
| `bg` | Bulgarian | Български | `nl` | Dutch | Nederlands |
| `bn` | Bengali | বাংলা | `no` | Norwegian (`nb`, `nn`) | Norsk |
| `ca` | Catalan | Català | `pl` | Polish | Polski |
| `cs` | Czech | Čeština | `pt` | Portuguese | Português |
| `da` | Danish | Dansk | `ro` | Romanian | Română |
| `de` | German | Deutsch | `ru` | Russian | Русский |
| `el` | Greek | Ελληνικά | `sk` | Slovak | Slovenčina |
| `en` | English (default) | English | `sl` | Slovenian | Slovenščina |
| `es` | Spanish | Español | `sq` | Albanian | Shqip |
| `et` | Estonian | Eesti | `sr` | Serbian | Српски |
| `fa` | Persian | فارسی | `sv` | Swedish | Svenska |
| `fi` | Finnish | Suomi | `sw` | Swahili | Kiswahili |
| `fil` | Filipino (`tl`) | Filipino | `ta` | Tamil | தமிழ் |
| `fr` | French | Français | `te` | Telugu | తెలుగు |
| `he` | Hebrew (`iw`) | עברית | `th` | Thai | ไทย |
| `hi` | Hindi | हिन्दी | `tr` | Turkish | Türkçe |
| `hr` | Croatian (`bs`, `me`) | Hrvatski | `uk` | Ukrainian | Українська |
| `hu` | Hungarian | Magyar | `ur` | Urdu | اردو |
| `id` | Indonesian (`in`) | Bahasa Indonesia | `uz` | Uzbek | Oʻzbekcha |
| `it` | Italian | Italiano | `vi` | Vietnamese | Tiếng Việt |
| `ja` | Japanese | 日本語 | `zh` | Chinese (Simplified) | 简体中文 |
| `ka` | Georgian | ქართული | `zh_hant` | Chinese (Traditional) | 繁體中文 |
| `kk` | Kazakh | Қазақша | | | |
| `ko` | Korean | 한국어 | | | |

---

## Migrating from v1.x to v2.0.0

Existing `FlutterDateDifference`, `calculate(date1, date2)`, `setLanguage(language: ...)`, and `setTexts(...)` calls remain source-compatible!

Key changes to be aware of:
- Minimum SDK updated to Dart `>=3.5.0 <4.0.0` and Flutter `>=3.24.0`.
- Removed unused `universal_io` dependency and deprecated `dart:html` usage (now 100% Web & WASM compatible).
- Language & custom text state is now **instance-scoped** instead of global static state (multiple `FlutterDateDifference` instances with different languages no longer overwrite each other).
- Calendar math bugs (leap century years, month-end clamping, time-of-day truncation, DST transitions) have been fixed with exact `O(1)` arithmetic.
- Russian, Arabic, Japanese, and other locales now follow proper native CLDR pluralization and duration grammar.

---

## Documentation & Resources

- **Interactive Documentation & Playground:** [https://erbasaran.github.io/flutter_date_difference/](https://erbasaran.github.io/flutter_date_difference/)
- **Live Playground:** [https://erbasaran.github.io/flutter_date_difference/#playground](https://erbasaran.github.io/flutter_date_difference/#playground)
- **52 CLDR Languages Explorer:** [https://erbasaran.github.io/flutter_date_difference/#languages](https://erbasaran.github.io/flutter_date_difference/#languages)
- **38 Country Holiday Calendars:** [https://erbasaran.github.io/flutter_date_difference/#holidays](https://erbasaran.github.io/flutter_date_difference/#holidays)
- **Package on pub.dev:** [https://pub.dev/packages/flutter_date_difference](https://pub.dev/packages/flutter_date_difference)
- **Source & Issues:** [https://github.com/erbasaran/flutter_date_difference](https://github.com/erbasaran/flutter_date_difference)

---

## License

BSD 2-Clause License — see [LICENSE](LICENSE).
