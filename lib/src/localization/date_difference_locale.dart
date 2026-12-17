import 'package:flutter/foundation.dart';

import '../models/date_difference_enums.dart';
import 'numeral_formatter.dart';
import 'plural_rules.dart';

/// Localized singular, plural, short, and compact labels for a single calendar
/// or time unit (for example, year, month, day, hour, minute, or second).
@immutable
class UnitLabels {
  /// Creates a [UnitLabels] specification.
  ///
  /// If [other] is omitted, it defaults to [one] (suitable for languages that
  /// do not inflect unit words after numbers, such as Turkish or Japanese).
  const UnitLabels({
    required this.one,
    String? other,
    this.zero,
    this.two,
    this.few,
    this.many,
    this.shortOne,
    this.shortOther,
    required this.compact,
    this.omitNumberForOne = false,
    this.omitNumberForTwo = false,
  }) : other = other ?? one;

  /// Singular form (`PluralCategory.one`).
  final String one;

  /// Default plural / general form (`PluralCategory.other`).
  final String other;

  /// Optional zero form (`PluralCategory.zero`).
  final String? zero;

  /// Optional dual form (`PluralCategory.two`).
  final String? two;

  /// Optional small-plural form (`PluralCategory.few`).
  final String? few;

  /// Optional large-plural form (`PluralCategory.many`).
  final String? many;

  /// Optional abbreviated singular form for [DateDifferenceStyle.short].
  final String? shortOne;

  /// Optional abbreviated plural form for [DateDifferenceStyle.short].
  final String? shortOther;

  /// Compact symbol for [DateDifferenceStyle.compact] (for example, `'y'`,
  /// `'mo'`, `'d'`).
  final String compact;

  /// Whether the numeral should be omitted when `category == PluralCategory.one`
  /// in [DateDifferenceStyle.full] (useful for idiomatic singular nouns).
  final bool omitNumberForOne;

  /// Whether the numeral should be omitted when `category == PluralCategory.two`
  /// in [DateDifferenceStyle.full] (for example, Arabic `'يومان'` or Hebrew
  /// `'יומיים'`).
  final bool omitNumberForTwo;

  /// Resolves the full-style label for [category].
  String resolveFull(PluralCategory category) {
    return switch (category) {
      PluralCategory.zero => zero ?? other,
      PluralCategory.one => one,
      PluralCategory.two => two ?? few ?? other,
      PluralCategory.few => few ?? other,
      PluralCategory.many => many ?? other,
      PluralCategory.other => other,
    };
  }

  /// Resolves the short-style label for [category].
  String resolveShort(PluralCategory category) {
    if (category == PluralCategory.one) {
      return shortOne ?? shortOther ?? compact;
    }
    return shortOther ?? shortOne ?? compact;
  }

  /// Formats [count] with this unit using [formattedNumber], [category],
  /// [style], and [numberUnitSeparator].
  String formatUnit({
    required int count,
    required String formattedNumber,
    required PluralCategory category,
    required DateDifferenceStyle style,
    required String numberUnitSeparator,
  }) {
    if (style == DateDifferenceStyle.compact) {
      return '$formattedNumber$compact';
    }
    if (style == DateDifferenceStyle.short) {
      final label = resolveShort(category);
      return '$formattedNumber$numberUnitSeparator$label';
    }
    final label = resolveFull(category);
    if (count == 1 && omitNumberForOne) {
      return label;
    }
    if (count == 2 && omitNumberForTwo && two != null) {
      return label;
    }
    return '$formattedNumber$numberUnitSeparator$label';
  }

  /// Returns a copy of these labels with selected fields overridden.
  UnitLabels copyWith({
    String? one,
    String? other,
    String? zero,
    String? two,
    String? few,
    String? many,
    String? shortOne,
    String? shortOther,
    String? compact,
    bool? omitNumberForOne,
    bool? omitNumberForTwo,
  }) {
    return UnitLabels(
      one: one ?? this.one,
      other: other ?? this.other,
      zero: zero ?? this.zero,
      two: two ?? this.two,
      few: few ?? this.few,
      many: many ?? this.many,
      shortOne: shortOne ?? this.shortOne,
      shortOther: shortOther ?? this.shortOther,
      compact: compact ?? this.compact,
      omitNumberForOne: omitNumberForOne ?? this.omitNumberForOne,
      omitNumberForTwo: omitNumberForTwo ?? this.omitNumberForTwo,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is UnitLabels &&
        other.one == one &&
        other.other == this.other &&
        other.zero == zero &&
        other.two == two &&
        other.few == few &&
        other.many == many &&
        other.shortOne == shortOne &&
        other.shortOther == shortOther &&
        other.compact == compact &&
        other.omitNumberForOne == omitNumberForOne &&
        other.omitNumberForTwo == omitNumberForTwo;
  }

  @override
  int get hashCode => Object.hash(
        one,
        other,
        zero,
        two,
        few,
        many,
        shortOne,
        shortOther,
        compact,
        omitNumberForOne,
        omitNumberForTwo,
      );

  @override
  String toString() =>
      'UnitLabels(one: $one, other: $other, compact: $compact)';
}

/// Complete localization definition for a language or regional script.
///
/// You can create custom instances or call [copyWith] on any built-in locale
/// and register them globally with `FlutterDateDifference.registerLocale`.
@immutable
class DateDifferenceLocale {
  /// Creates a [DateDifferenceLocale].
  const DateDifferenceLocale({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.now,
    required this.justNow,
    required this.expired,
    required this.today,
    required this.yesterday,
    required this.tomorrow,
    required this.agoTemplate,
    required this.inFutureTemplate,
    required this.remainingTemplate,
    this.remainingSingularTemplate,
    required this.conjunction,
    required this.year,
    required this.month,
    required this.week,
    required this.day,
    required this.hour,
    required this.minute,
    required this.second,
    this.pluralRule = PluralRules.oneOther,
    this.numeralSystem = NumeralSystem.western,
    this.useLocalizedDigitsByDefault = false,
    this.unitSeparator = ' ',
    this.numberUnitSeparator = ' ',
    this.listSeparator = ', ',
    this.preserveNounCase = false,
    this.isRtl = false,
    this.relativeUnitOverrides,
    this.pastUnitOverrides,
    this.futureUnitOverrides,
  });

  /// Canonical lowercase locale identifier (for example, `'en'`, `'tr'`,
  /// `'zh_hant'`).
  final String code;

  /// English name of the language (for example, `'Turkish'`).
  final String name;

  /// Native name of the language (for example, `'Türkçe'`).
  final String nativeName;

  /// Label used in standalone duration mode when the difference is below the
  /// minimum threshold (for example, `'Now'`, `'Şimdi'`).
  final String now;

  /// Label used in relative/elapsed mode for sub-threshold differences
  /// (for example, `'Just now'`, `'Az önce'`).
  final String justNow;

  /// Label used in remaining/countdown mode when the target time has already
  /// passed (for example, `'Expired'`, `'Süre doldu'`).
  final String expired;

  /// Relative label for the current calendar day (`'Today'`, `'Bugün'`).
  final String today;

  /// Relative label for one calendar day in the past (`'Yesterday'`, `'Dün'`).
  final String yesterday;

  /// Relative label for one calendar day in the future (`'Tomorrow'`,
  /// `'Yarın'`).
  final String tomorrow;

  /// Template for elapsed / past phrasing containing `{value}`
  /// (for example, `'{value} ago'`, `'{value} önce'`, `'vor {value}'`).
  final String agoTemplate;

  /// Template for relative future phrasing containing `{value}`
  /// (for example, `'in {value}'`, `'{value} sonra'`).
  final String inFutureTemplate;

  /// Template for remaining / countdown phrasing containing `{value}`
  /// (for example, `'{value} left'`, `'{value} kaldı'`, `'noch {value}'`).
  final String remainingTemplate;

  /// Optional singular verb-agreement template for remaining mode when only a
  /// single unit of count `1` is displayed (for example, Spanish
  /// `'queda {value}'` vs `'quedan {value}'`, Portuguese `'falta {value}'` vs
  /// `'faltam {value}'`, Italian `'manca {value}'` vs `'mancano {value}'`).
  final String? remainingSingularTemplate;

  /// Coordinating conjunction used when `useConjunction` is `true`
  /// (for example, `'and'`, `'ve'`, `'und'`, `'et'`).
  final String conjunction;

  /// Unit labels for years.
  final UnitLabels year;

  /// Unit labels for months.
  final UnitLabels month;

  /// Unit labels for weeks.
  final UnitLabels week;

  /// Unit labels for days.
  final UnitLabels day;

  /// Unit labels for hours.
  final UnitLabels hour;

  /// Unit labels for minutes.
  final UnitLabels minute;

  /// Unit labels for seconds.
  final UnitLabels second;

  /// CLDR cardinal plural resolver for this locale.
  final PluralResolver pluralRule;

  /// Native numeral script for this locale (defaults to Western `0–9`).
  final NumeralSystem numeralSystem;

  /// Whether this locale uses [numeralSystem] digits when
  /// `DateDifferenceFormatOptions.useLocalizedDigits` is `null`.
  final bool useLocalizedDigitsByDefault;

  /// Default separator inserted between formatted units (for example, `' '`).
  final String unitSeparator;

  /// Separator inserted between the number and unit label in full/short styles
  /// (for example, `' '` in English, `''` in Japanese/Chinese).
  final String numberUnitSeparator;

  /// Separator inserted between non-final items when `useConjunction` is
  /// `true` (for example, `', '` or `'、'`).
  final String listSeparator;

  /// Whether unit nouns must retain their capitalized initial letter inside
  /// relative sentences (for example, `true` in German).
  final bool preserveNounCase;

  /// Whether this locale is written right-to-left (Arabic, Persian, Hebrew,
  /// Urdu).
  final bool isRtl;

  /// Optional per-unit grammatical overrides shared by both `agoTemplate` and
  /// `inFutureTemplate` (for example, German dative `'Jahren'/'Tagen'`,
  /// Arabic genitive dual `'يومين'`, or Russian accusative `'минуту'`).
  final Map<DateDifferenceUnit, UnitLabels>? relativeUnitOverrides;

  /// Optional per-unit grammatical overrides applied specifically inside
  /// `agoTemplate` (for example, Czech/Slovak instrumental `'rokem'/'dny'`
  /// after `'před'`/`'pred'`).
  final Map<DateDifferenceUnit, UnitLabels>? pastUnitOverrides;

  /// Optional per-unit grammatical overrides applied specifically inside
  /// `inFutureTemplate` (for example, Czech/Slovak accusative `'hodinu'`
  /// after `'za'`/`'o'`).
  final Map<DateDifferenceUnit, UnitLabels>? futureUnitOverrides;

  /// Returns the [UnitLabels] for [unit], selecting grammatical overrides when
  /// formatting inside past (`agoTemplate`) or future (`inFutureTemplate`)
  /// prepositional templates.
  UnitLabels labelsFor(
    DateDifferenceUnit unit, {
    bool forPrepositionalRelative = false,
    bool isPastRelative = false,
    bool isFutureRelative = false,
  }) {
    if (isPastRelative) {
      final past = pastUnitOverrides?[unit];
      if (past != null) {
        return past;
      }
    }
    if (isFutureRelative) {
      final future = futureUnitOverrides?[unit];
      if (future != null) {
        return future;
      }
    }
    if (forPrepositionalRelative || isPastRelative || isFutureRelative) {
      final shared = relativeUnitOverrides?[unit];
      if (shared != null) {
        return shared;
      }
    }
    return switch (unit) {
      DateDifferenceUnit.year => year,
      DateDifferenceUnit.month => month,
      DateDifferenceUnit.week => week,
      DateDifferenceUnit.day => day,
      DateDifferenceUnit.hour => hour,
      DateDifferenceUnit.minute => minute,
      DateDifferenceUnit.second => second,
    };
  }

  /// Returns a copy of this locale with selected fields replaced.
  DateDifferenceLocale copyWith({
    String? code,
    String? name,
    String? nativeName,
    String? now,
    String? justNow,
    String? expired,
    String? today,
    String? yesterday,
    String? tomorrow,
    String? agoTemplate,
    String? inFutureTemplate,
    String? remainingTemplate,
    String? remainingSingularTemplate,
    bool clearRemainingSingularTemplate = false,
    String? conjunction,
    UnitLabels? year,
    UnitLabels? month,
    UnitLabels? week,
    UnitLabels? day,
    UnitLabels? hour,
    UnitLabels? minute,
    UnitLabels? second,
    PluralResolver? pluralRule,
    NumeralSystem? numeralSystem,
    bool? useLocalizedDigitsByDefault,
    String? unitSeparator,
    String? numberUnitSeparator,
    String? listSeparator,
    bool? preserveNounCase,
    bool? isRtl,
    Map<DateDifferenceUnit, UnitLabels>? relativeUnitOverrides,
    Map<DateDifferenceUnit, UnitLabels>? pastUnitOverrides,
    Map<DateDifferenceUnit, UnitLabels>? futureUnitOverrides,
  }) {
    return DateDifferenceLocale(
      code: code ?? this.code,
      name: name ?? this.name,
      nativeName: nativeName ?? this.nativeName,
      now: now ?? this.now,
      justNow: justNow ?? this.justNow,
      expired: expired ?? this.expired,
      today: today ?? this.today,
      yesterday: yesterday ?? this.yesterday,
      tomorrow: tomorrow ?? this.tomorrow,
      agoTemplate: agoTemplate ?? this.agoTemplate,
      inFutureTemplate: inFutureTemplate ?? this.inFutureTemplate,
      remainingTemplate: remainingTemplate ?? this.remainingTemplate,
      remainingSingularTemplate: clearRemainingSingularTemplate
          ? null
          : (remainingSingularTemplate ?? this.remainingSingularTemplate),
      conjunction: conjunction ?? this.conjunction,
      year: year ?? this.year,
      month: month ?? this.month,
      week: week ?? this.week,
      day: day ?? this.day,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      second: second ?? this.second,
      pluralRule: pluralRule ?? this.pluralRule,
      numeralSystem: numeralSystem ?? this.numeralSystem,
      useLocalizedDigitsByDefault:
          useLocalizedDigitsByDefault ?? this.useLocalizedDigitsByDefault,
      unitSeparator: unitSeparator ?? this.unitSeparator,
      numberUnitSeparator: numberUnitSeparator ?? this.numberUnitSeparator,
      listSeparator: listSeparator ?? this.listSeparator,
      preserveNounCase: preserveNounCase ?? this.preserveNounCase,
      isRtl: isRtl ?? this.isRtl,
      relativeUnitOverrides:
          relativeUnitOverrides ?? this.relativeUnitOverrides,
      pastUnitOverrides: pastUnitOverrides ?? this.pastUnitOverrides,
      futureUnitOverrides: futureUnitOverrides ?? this.futureUnitOverrides,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is DateDifferenceLocale &&
        other.code == code &&
        other.name == name &&
        other.nativeName == nativeName &&
        other.now == now &&
        other.justNow == justNow &&
        other.expired == expired &&
        other.today == today &&
        other.yesterday == yesterday &&
        other.tomorrow == tomorrow &&
        other.agoTemplate == agoTemplate &&
        other.inFutureTemplate == inFutureTemplate &&
        other.remainingTemplate == remainingTemplate &&
        other.remainingSingularTemplate == remainingSingularTemplate &&
        other.conjunction == conjunction &&
        other.year == year &&
        other.month == month &&
        other.week == week &&
        other.day == day &&
        other.hour == hour &&
        other.minute == minute &&
        other.second == second &&
        other.pluralRule == pluralRule &&
        other.numeralSystem == numeralSystem &&
        other.useLocalizedDigitsByDefault == useLocalizedDigitsByDefault &&
        other.unitSeparator == unitSeparator &&
        other.numberUnitSeparator == numberUnitSeparator &&
        other.listSeparator == listSeparator &&
        other.preserveNounCase == preserveNounCase &&
        other.isRtl == isRtl &&
        mapEquals(other.relativeUnitOverrides, relativeUnitOverrides) &&
        mapEquals(other.pastUnitOverrides, pastUnitOverrides) &&
        mapEquals(other.futureUnitOverrides, futureUnitOverrides);
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
        code,
        name,
        nativeName,
        now,
        justNow,
        expired,
        today,
        yesterday,
        tomorrow,
        agoTemplate,
        inFutureTemplate,
        remainingTemplate,
        remainingSingularTemplate,
        conjunction,
        year,
        month,
        week,
        day,
        hour,
        minute,
        second,
        pluralRule,
        numeralSystem,
        useLocalizedDigitsByDefault,
        unitSeparator,
        numberUnitSeparator,
        listSeparator,
        preserveNounCase,
        isRtl,
      ]);

  @override
  String toString() =>
      'DateDifferenceLocale(code: $code, name: $name, nativeName: $nativeName)';
}
