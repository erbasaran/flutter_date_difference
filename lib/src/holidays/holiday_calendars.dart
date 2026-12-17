import 'countries/americas_apac_mena_holidays.dart';
import 'countries/europe_holidays.dart';
import 'holiday_calendar.dart';

/// Central registry of 38 built-in national statutory [HolidayCalendar]s with
/// ISO-3166-1 alpha-2 code lookup, BCP-47 region extraction (`'tr-TR'` ->
/// `'TR'`, `'en-US'` -> `'US'`), common alias support (`'UK'` -> `'GB'`), and
/// custom calendar registration.
abstract final class HolidayCalendars {
  static final Map<String, HolidayCalendar> _builtIn =
      Map<String, HolidayCalendar>.unmodifiable(<String, HolidayCalendar>{
    ...europeHolidayCalendars,
    ...americasApacMenaHolidayCalendars,
  });

  static final Map<String, HolidayCalendar> _custom =
      <String, HolidayCalendar>{};

  static const Map<String, String> _aliases = <String, String>{
    'UK': 'GB',
    'TUR': 'TR',
    'USA': 'US',
    'DEU': 'DE',
    'FRA': 'FR',
    'GBR': 'GB',
    'ESP': 'ES',
    'ITA': 'IT',
    'NLD': 'NL',
    'PRT': 'PT',
    'BEL': 'BE',
    'AUT': 'AT',
    'CHE': 'CH',
    'POL': 'PL',
    'SWE': 'SE',
    'NOR': 'NO',
    'DNK': 'DK',
    'FIN': 'FI',
    'CZE': 'CZ',
    'HUN': 'HU',
    'ROU': 'RO',
    'GRC': 'GR',
    'UKR': 'UA',
    'RUS': 'RU',
    'AZE': 'AZ',
    'CAN': 'CA',
    'BRA': 'BR',
    'MEX': 'MX',
    'AUS': 'AU',
    'NZL': 'NZ',
    'JPN': 'JP',
    'KOR': 'KR',
    'CHN': 'CN',
    'IND': 'IN',
    'SAU': 'SA',
    'ARE': 'AE',
    'UAE': 'AE',
    'EGY': 'EG',
    'IDN': 'ID',
    'ZAF': 'ZA',
  };

  /// Returns an unmodifiable sorted list of all supported canonical country
  /// codes (built-in and custom registered).
  static List<String> get supportedCountries {
    final codes = <String>{..._builtIn.keys, ..._custom.keys}.toList()..sort();
    return List<String>.unmodifiable(codes);
  }

  /// Returns an unmodifiable map of all active [HolidayCalendar]s keyed by
  /// uppercase country code.
  static Map<String, HolidayCalendar> get all {
    return Map<String, HolidayCalendar>.unmodifiable(
      <String, HolidayCalendar>{..._builtIn, ..._custom},
    );
  }

  /// Looks up a [HolidayCalendar] by ISO alpha-2/alpha-3 code, common alias
  /// (`'UK'`, `'UAE'`), or BCP-47 locale tag (`'tr-TR'`, `'en_US'`, `'de-DE'`).
  ///
  /// Returns `null` if no matching calendar is registered.
  static HolidayCalendar? of(String countryOrLocaleTag) {
    final raw = countryOrLocaleTag.trim().toUpperCase().replaceAll('-', '_');
    if (raw.isEmpty) {
      return null;
    }

    final exact = _lookupCode(raw);
    if (exact != null) {
      return exact;
    }

    // Extract region subtag from BCP-47 tags like `en_US`, `tr_TR`, `zh_Hans_CN`.
    final parts = raw.split('_').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      final region = parts.last;
      final byRegion = _lookupCode(region);
      if (byRegion != null) {
        return byRegion;
      }
    }

    return null;
  }

  /// Returns `true` if [countryOrLocaleTag] resolves to a supported calendar.
  static bool isSupported(String countryOrLocaleTag) =>
      of(countryOrLocaleTag) != null;

  /// Registers a custom [HolidayCalendar] globally (or overrides a built-in
  /// country calendar with the same normalized [HolidayCalendar.countryCode]).
  static void register(HolidayCalendar calendar) {
    final code = calendar.countryCode.trim().toUpperCase();
    if (code.isEmpty) {
      throw ArgumentError.value(
        calendar.countryCode,
        'calendar.countryCode',
        'Country code must not be empty.',
      );
    }
    _custom[code] = calendar;
  }

  /// Removes a previously registered custom calendar for [countryCode].
  ///
  /// Unregistering an override restores the built-in calendar.
  static void unregister(String countryCode) {
    _custom.remove(countryCode.trim().toUpperCase());
  }

  /// Resets all user-registered custom calendars, restoring the built-in set.
  static void resetCustomCalendars() {
    _custom.clear();
  }

  static HolidayCalendar? _lookupCode(String code) {
    final direct = _custom[code] ?? _builtIn[code];
    if (direct != null) {
      return direct;
    }
    final aliased = _aliases[code];
    if (aliased != null) {
      return _custom[aliased] ?? _builtIn[aliased];
    }
    return null;
  }
}
