/// Supported numeral scripts for formatting integer values in date
/// differences.
enum NumeralSystem {
  /// Standard Western Arabic / ASCII digits (`0–9`).
  western,

  /// Eastern Arabic / Arabic-Indic digits (`٠–٩`), used in Arabic.
  arabicIndic,

  /// Extended Arabic-Indic digits (`۰–۹`), used in Persian and Urdu.
  easternArabicIndic,

  /// Devanagari digits (`०–९`), used in Hindi.
  devanagari,

  /// Bengali digits (`০–৯`), used in Bengali.
  bengali,
}

/// Converts integers and numeric strings into localized digit scripts.
abstract final class NumeralFormatter {
  static const List<String> _arabicIndicDigits = <String>[
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  static const List<String> _easternArabicIndicDigits = <String>[
    '۰',
    '۱',
    '۲',
    '۳',
    '۴',
    '۵',
    '۶',
    '۷',
    '۸',
    '۹',
  ];

  static const List<String> _devanagariDigits = <String>[
    '०',
    '१',
    '२',
    '३',
    '४',
    '५',
    '६',
    '७',
    '८',
    '९',
  ];

  static const List<String> _bengaliDigits = <String>[
    '০',
    '১',
    '২',
    '৩',
    '৪',
    '৫',
    '৬',
    '৭',
    '৮',
    '৯',
  ];

  /// Formats [number] using [system].
  ///
  /// Safely preserves negative signs and zero values.
  static String format(int number, NumeralSystem system) {
    return formatDigits(number.toString(), system);
  }

  /// Replaces ASCII digits `0–9` inside [input] with the corresponding digits
  /// of [system], leaving non-digit characters untouched.
  static String formatDigits(String input, NumeralSystem system) {
    if (system == NumeralSystem.western) {
      return input;
    }
    final digits = switch (system) {
      NumeralSystem.western => null,
      NumeralSystem.arabicIndic => _arabicIndicDigits,
      NumeralSystem.easternArabicIndic => _easternArabicIndicDigits,
      NumeralSystem.devanagari => _devanagariDigits,
      NumeralSystem.bengali => _bengaliDigits,
    };
    if (digits == null) {
      return input;
    }

    final buffer = StringBuffer();
    for (final codeUnit in input.codeUnits) {
      if (codeUnit >= 0x30 && codeUnit <= 0x39) {
        buffer.write(digits[codeUnit - 0x30]);
      } else {
        buffer.writeCharCode(codeUnit);
      }
    }
    return buffer.toString();
  }
}
