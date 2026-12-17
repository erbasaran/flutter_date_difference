/// Unicode CLDR cardinal plural categories used to select grammatically
/// accurate unit labels across world languages.
enum PluralCategory {
  /// Used for `0` in languages with a distinct zero form (for example, Arabic,
  /// Latvian).
  zero,

  /// Singular form (for example, `1` in English, or `1, 21, 31...` in Russian).
  one,

  /// Dual form (for example, `2` in Arabic, Hebrew, and Slovenian).
  two,

  /// Small-plural form (for example, `2–4` in Czech/Polish/Russian, `3–10` in
  /// Arabic).
  few,

  /// Large-plural form (for example, `5–20` in Russian/Polish, `11–99` in
  /// Arabic).
  many,

  /// General fallback plural category.
  other,
}

/// Function signature resolving a non-negative integer count to its CLDR
/// [PluralCategory].
typedef PluralResolver = PluralCategory Function(int count);

/// Built-in CLDR-compliant cardinal plural rule resolvers covering major
/// language families.
abstract final class PluralRules {
  /// Always returns [PluralCategory.other].
  ///
  /// Used by languages that do not inflect unit nouns after numerals, such as
  /// Turkish, Japanese, Chinese, Korean, Vietnamese, Thai, Indonesian, Malay,
  /// Persian, Azerbaijani, Kazakh, Uzbek, Georgian, and Hungarian.
  static PluralCategory otherOnly(int count) => PluralCategory.other;

  /// Returns [PluralCategory.one] when `count == 1`, otherwise
  /// [PluralCategory.other].
  ///
  /// Used by English, German, Dutch, Spanish, Italian, Swedish, Norwegian,
  /// Danish, Finnish, Estonian, Greek, Bulgarian, Catalan, Albanian, Swahili,
  /// Afrikaans, Filipino, Bengali, Tamil, Telugu, and Urdu.
  static PluralCategory oneOther(int count) {
    return count.abs() == 1 ? PluralCategory.one : PluralCategory.other;
  }

  /// Returns [PluralCategory.one] when `count == 0` or `count == 1`, otherwise
  /// [PluralCategory.other].
  ///
  /// Used by French, Portuguese, and Hindi.
  static PluralCategory oneOtherZeroIsOne(int count) {
    final n = count.abs();
    return (n == 0 || n == 1) ? PluralCategory.one : PluralCategory.other;
  }

  /// East & South Slavic plural rule (Russian, Ukrainian, Croatian, Serbian).
  static PluralCategory eastSlavic(int count) {
    final n = count.abs();
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) {
      return PluralCategory.one;
    }
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return PluralCategory.few;
    }
    return PluralCategory.many;
  }

  /// Polish cardinal plural rule.
  static PluralCategory polish(int count) {
    final n = count.abs();
    if (n == 1) {
      return PluralCategory.one;
    }
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return PluralCategory.few;
    }
    return PluralCategory.many;
  }

  /// Czech and Slovak cardinal plural rule.
  static PluralCategory czechSlovak(int count) {
    final n = count.abs();
    if (n == 1) {
      return PluralCategory.one;
    }
    if (n >= 2 && n <= 4) {
      return PluralCategory.few;
    }
    return PluralCategory.other;
  }

  /// Slovenian cardinal plural rule (`one`, `two`, `few`, `other`).
  static PluralCategory slovenian(int count) {
    final mod100 = count.abs() % 100;
    if (mod100 == 1) {
      return PluralCategory.one;
    }
    if (mod100 == 2) {
      return PluralCategory.two;
    }
    if (mod100 == 3 || mod100 == 4) {
      return PluralCategory.few;
    }
    return PluralCategory.other;
  }

  /// Arabic cardinal plural rule (`zero`, `one`, `two`, `few`, `many`,
  /// `other`).
  static PluralCategory arabic(int count) {
    final n = count.abs();
    if (n == 0) {
      return PluralCategory.zero;
    }
    if (n == 1) {
      return PluralCategory.one;
    }
    if (n == 2) {
      return PluralCategory.two;
    }
    final mod100 = n % 100;
    if (mod100 >= 3 && mod100 <= 10) {
      return PluralCategory.few;
    }
    if (mod100 >= 11 && mod100 <= 99) {
      return PluralCategory.many;
    }
    return PluralCategory.other;
  }

  /// Hebrew cardinal plural rule (`one`, `two`, `other`).
  static PluralCategory hebrew(int count) {
    final n = count.abs();
    if (n == 1) {
      return PluralCategory.one;
    }
    if (n == 2) {
      return PluralCategory.two;
    }
    return PluralCategory.other;
  }

  /// Romanian cardinal plural rule (`one`, `few`, `other`).
  static PluralCategory romanian(int count) {
    final n = count.abs();
    if (n == 1) {
      return PluralCategory.one;
    }
    final mod100 = n % 100;
    if (n == 0 || (mod100 >= 1 && mod100 <= 19)) {
      return PluralCategory.few;
    }
    return PluralCategory.other;
  }

  /// Lithuanian cardinal plural rule (`one`, `few`, `other`).
  static PluralCategory lithuanian(int count) {
    final n = count.abs();
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod10 == 1 && (mod100 < 11 || mod100 > 19)) {
      return PluralCategory.one;
    }
    if (mod10 >= 2 && mod10 <= 9 && (mod100 < 11 || mod100 > 19)) {
      return PluralCategory.few;
    }
    return PluralCategory.other;
  }

  /// Latvian cardinal plural rule (`zero`, `one`, `other`).
  static PluralCategory latvian(int count) {
    final n = count.abs();
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod10 == 0 || (mod100 >= 11 && mod100 <= 19)) {
      return PluralCategory.zero;
    }
    if (mod10 == 1 && mod100 != 11) {
      return PluralCategory.one;
    }
    return PluralCategory.other;
  }
}
