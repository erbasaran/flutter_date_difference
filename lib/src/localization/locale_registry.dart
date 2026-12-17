import 'date_difference_locale.dart';
import 'locales/asian_african_locales.dart';
import 'locales/european_locales.dart';
import 'locales/slavic_baltic_locales.dart';
import 'locales/turkic_middle_east_locales.dart';

/// Central registry for built-in and user-registered [DateDifferenceLocale]s
/// with intelligent BCP-47 tag normalization and fallback resolution.
abstract final class LocaleRegistry {
  static final Map<String, DateDifferenceLocale> _builtIn = Map<String,
      DateDifferenceLocale>.unmodifiable(<String, DateDifferenceLocale>{
    ...europeanLocales,
    ...slavicBalticLocales,
    ...turkicMiddleEastLocales,
    ...asianAfricanLocales,
  });

  static final Map<String, DateDifferenceLocale> _custom =
      <String, DateDifferenceLocale>{};

  static const Map<String, String> _aliases = <String, String>{
    'zh_tw': 'zh_hant',
    'zh_hk': 'zh_hant',
    'zh_mo': 'zh_hant',
    'zh_hant_tw': 'zh_hant',
    'zh_hant_hk': 'zh_hant',
    'zh_hant_mo': 'zh_hant',
    'zh_cn': 'zh',
    'zh_sg': 'zh',
    'zh_hans': 'zh',
    'zh_hans_cn': 'zh',
    'zh_hans_sg': 'zh',
    'nb': 'no',
    'nn': 'no',
    'tl': 'fil',
    'iw': 'he',
    'in': 'id',
    'bs': 'hr',
    'me': 'hr',
    'prs': 'fa',
  };

  /// The default fallback English locale.
  static DateDifferenceLocale get fallbackLocale => _builtIn['en']!;

  /// Returns an unmodifiable sorted list of all supported canonical locale
  /// codes (built-in and custom registered).
  static List<String> get supportedCodes {
    final codes = <String>{..._builtIn.keys, ..._custom.keys}.toList()..sort();
    return List<String>.unmodifiable(codes);
  }

  /// Returns an unmodifiable map of all active locales (custom locales
  /// override built-in locales with the same code).
  static Map<String, DateDifferenceLocale> get allLocales {
    return Map<String, DateDifferenceLocale>.unmodifiable(
      <String, DateDifferenceLocale>{..._builtIn, ..._custom},
    );
  }

  /// Normalizes any BCP-47 / POSIX locale tag (for example, `'zh-Hant-TW'`,
  /// `'tr_TR'`, `'pt-BR'`, `' EN '`) to lowercase underscore format.
  static String normalizeCode(String languageTag) {
    return languageTag
        .trim()
        .toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(RegExp(r'\s+'), '');
  }

  /// Resolves [languageTag] to the best matching [DateDifferenceLocale],
  /// falling back to English (`'en'`) when no match is found.
  ///
  /// Resolution order:
  /// 1. Exact custom locale match on normalized tag.
  /// 2. Exact built-in match on normalized tag.
  /// 3. Alias lookup (for example, `'zh-TW'` -> `'zh_hant'`, `'nb'` -> `'no'`).
  /// 4. Script+language prefix (`'zh_hant_tw'` -> `'zh_hant'`).
  /// 5. Primary language subtag (`'tr_TR'` -> `'tr'`, `'en_GB'` -> `'en'`).
  /// 6. English fallback (`'en'`).
  static DateDifferenceLocale resolve(String? languageTag) {
    return tryResolve(languageTag) ?? fallbackLocale;
  }

  /// Attempts to resolve [languageTag] to a [DateDifferenceLocale], returning
  /// `null` if no supported match exists.
  static DateDifferenceLocale? tryResolve(String? languageTag) {
    if (languageTag == null) {
      return null;
    }
    final normalized = normalizeCode(languageTag);
    if (normalized.isEmpty) {
      return null;
    }

    final exact = _lookupExact(normalized);
    if (exact != null) {
      return exact;
    }

    final aliasTarget = _aliases[normalized];
    if (aliasTarget != null) {
      final aliased = _lookupExact(aliasTarget);
      if (aliased != null) {
        return aliased;
      }
    }

    final parts = normalized.split('_').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      final twoPart = '${parts[0]}_${parts[1]}';
      final twoPartExact = _lookupExact(twoPart);
      if (twoPartExact != null) {
        return twoPartExact;
      }
      final twoPartAlias = _aliases[twoPart];
      if (twoPartAlias != null) {
        final aliased = _lookupExact(twoPartAlias);
        if (aliased != null) {
          return aliased;
        }
      }
    }

    if (parts.isNotEmpty) {
      final primary = parts.first;
      final primaryExact = _lookupExact(primary);
      if (primaryExact != null) {
        return primaryExact;
      }
      final primaryAlias = _aliases[primary];
      if (primaryAlias != null) {
        final aliased = _lookupExact(primaryAlias);
        if (aliased != null) {
          return aliased;
        }
      }
    }

    return null;
  }

  /// Returns `true` if [languageTag] resolves to any built-in or registered
  /// locale.
  static bool isSupported(String languageTag) =>
      tryResolve(languageTag) != null;

  /// Registers a custom [locale] globally (or overrides an existing built-in
  /// locale with the same normalized [DateDifferenceLocale.code]).
  static void register(DateDifferenceLocale locale) {
    final code = normalizeCode(locale.code);
    if (code.isEmpty) {
      throw ArgumentError.value(
        locale.code,
        'locale.code',
        'Locale code must not be empty.',
      );
    }
    _custom[code] = locale;
  }

  /// Removes a previously registered custom locale for [code].
  ///
  /// Built-in locales cannot be removed; unregistering an override restores
  /// the built-in locale.
  static void unregister(String code) {
    _custom.remove(normalizeCode(code));
  }

  /// Clears all user-registered custom locales, restoring the built-in set.
  static void resetCustomLocales() {
    _custom.clear();
  }

  static DateDifferenceLocale? _lookupExact(String normalizedCode) {
    return _custom[normalizedCode] ?? _builtIn[normalizedCode];
  }
}
