## 2.0.0

### Major Modernization & Architecture Overhaul
- **Dart 3 & Flutter 3 Support**: Updated SDK constraints to Dart `>=3.5.0 <4.0.0` and Flutter `>=3.24.0` with strict static analysis and modern `flutter_lints`.
- **Zero External Dependencies & Full WASM Support**: Removed unused `universal_io` dependency and deprecated `dart:html` import; replaced with WASM-safe `dart:ui` / `dart:io` conditional locale detection (also fixes broken web conditional import path from v1.0.2).
- **Instance-Scoped State**: Eliminated global mutable static state so multiple `FlutterDateDifference` instances can safely run with different languages and custom texts concurrently.

### Exact Calendar Math Fixes
- Replaced iterative `while (true)` loop with an exact $O(1)$ anchor-date calendar algorithm.
- Fixed Gregorian leap year calculation for century years (`1900`, `2100`, `2000`, `2400`).
- Fixed end-of-month rollover bugs (`Jan 31 -> Feb 28/29`, `Mar 31 -> Apr 30`, `Feb 29 -> Feb 28`).
- Fixed invalid month rollover when `oldDate.month + monthCount == 12`.
- Fixed time-of-day truncation bug on differences of 28+ days.
- Added mixed UTC/local timestamp normalization and DST-safe calendar boundaries.

### New Features
- **Elapsed Time (`elapsed`)**: Localized "time ago" formatting (for example, `"3 hours ago"`, `"3 saat önce"`, `"vor 3 Tagen"`).
- **Remaining Time / Countdowns (`remaining`)**: Localized "time left" & expired deadline formatting (for example, `"2 days left"`, `"2 gün kaldı"`, `"noch 2 Tage"`, `"残り2日"`).
- **Bidirectional Relative Time (`relative`)**: Automatic past/future/present phrasing with optional `"Yesterday"` / `"Tomorrow"` support.
- **Structured `DateDifference` Model**: Immutable `Comparable` result with exact calendar components, `signedDuration`, `isSameDay`, totals (`totalDays`, `totalHours`, etc.), direct `.format()` extensions, and `toIso8601Duration()`.
- **Calendar Day Labels (`calendarDay`) & Raw `Duration` Support (`formatDuration`)**: Date-only `"Today"` / `"Yesterday"` / `"Tomorrow"` comparisons and direct `Duration` extensions (`.formattedDifference()`, `.toDigitalCountdown()`, `.toDateDifference()`).
- **Reactive Streams (`watch` & `watchDifference`)**: Cold adaptive-interval streams with `pause`/`resume`/`cancel` safety and automatic countdown completion for BLoC, Riverpod, and ViewModels.
- **Rich Formatting Options (`DateDifferenceFormatOptions`)**: `full`, `short`, `compact`, and `digital` (`02:15:30`) styles, `maxUnits`, rounding with carry-up, `includeWeeks`, `includeTime`, `includeSeconds`, explicit `units` roll-up, localized conjunctions, casing controls, and toggleable localized numeral scripts.
- **Built-in Country Public Holiday Calendars (`HolidayCalendar` & `HolidayCalendars`)**: 38 built-in national holiday calendars (`TR`, `US`, `GB`/`UK`, `DE`, `FR`, `ES`, `IT`, `NL`, `JP`, `SA`, `AE`, `EG`, etc.) with exact Gregorian/Orthodox Easter Computus, Nth-weekday rules, cascading weekend observation rules, official country weekend schedules (including Fri–Sat for `SA` and `EG`), and one-liner layering of variable religious/lunar/company holidays via `withCustomHolidays`, `withExtraHolidays`, `withoutDates`, and per-call `country:`/`calendar:` parameters.
- **Real-World Date Utilities**: `age`, `ageInYears`, `businessDays`, `isBusinessDay`, `addBusinessDays`, `holidaysForYear`, `holidayOn`, `isHoliday`, `nextHoliday`, `progress`, `calendarDaysBetween`, and `nextAnniversary`.
- **`DateTime` Extensions**: Zero-overhead `.dateDifference()`, `.formattedDifference()`, `.timeAgo()`, `.timeRemaining()`, `.relativeTime()`, `.calendarDay()`, `.ageInYears()`, `.businessDaysUntil()`, `.isBusinessDay()`, `.addBusinessDays()`, `.nextAnniversary()`.
- **Live Flutter Widgets & Scope**: `FlutterDateDifferenceScope`, `FlutterDateDifference.of(context)`, `DateDifferenceBuilder`, and `DateDifferenceText` (`.elapsed`, `.remaining`, `.relative`, `.between`) with adaptive battery-friendly timers, ambient `Localizations` integration, and `onComplete` callbacks.
- **App-Wide Optional Defaults**: `setDefaultLanguage`, `setDefaultOptions`, `resetDefaults`, and `copyWith` while preserving strict per-instance isolation.

### Localization Expansion (11 -> 52 Languages)
- Expanded from 11 to **52 built-in languages** with full BCP-47 tag and alias resolution (`zh-TW`, `zh-Hant`, `pt-BR`, `en-US`, `nb`, `tl`, `iw`, etc.).
- Implemented Unicode CLDR pluralization rules (including Arabic dual/few/many, Slavic one/few/many, Hebrew dual, Slovenian dual, Romanian, Lithuanian, Latvian).
- Added native grammatical refinements: Arabic genitive duals after prepositions (`منذ يومين` vs standalone `يومان`), Czech instrumental past (`před 1 rokem`) & accusative future (`za 1 hodinu`), Spanish/Portuguese/Italian/Greek/Bulgarian/Catalan singular vs plural remaining verbs (`queda 1 día` / `quedan 2 días`), invariant French `il reste {value}`, German dative prepositions (`vor 2 Tagen`), Japanese duration units (`時間`, `か月`), and Russian accusative feminine singulars (`1 минуту назад`).
- Added `FlutterDateDifference.registerLocale` for custom languages and global overrides.

## 1.0.2

- Added support for web.
- Added languages: Portuguese (`pt`), Spanish (`es`), Russian (`ru`), Japanese (`ja`), Hindi (`hi`).

## 1.0.1

- Description edited.
- Added documentation comments.
- Formatted for Dart.

## 1.0.0

- Initial version.
