import '../calculator/date_difference_calculator.dart';
import '../localization/date_difference_locale.dart';
import '../localization/numeral_formatter.dart';
import '../models/date_difference.dart';
import '../models/date_difference_enums.dart';
import '../models/date_difference_options.dart';

/// Stateless formatting engine converting [DateDifference] instances into
/// localized human-readable strings across all styles and display modes.
abstract final class DateDifferenceFormatter {
  static const List<DateDifferenceUnit> _allUnitsOrdered = <DateDifferenceUnit>[
    DateDifferenceUnit.year,
    DateDifferenceUnit.month,
    DateDifferenceUnit.week,
    DateDifferenceUnit.day,
    DateDifferenceUnit.hour,
    DateDifferenceUnit.minute,
    DateDifferenceUnit.second,
  ];

  /// Formats [diff] according to [locale], [mode], and [options].
  static String format({
    required DateDifference diff,
    required DateDifferenceLocale locale,
    required DateDifferenceMode mode,
    DateDifferenceFormatOptions options = DateDifferenceFormatOptions.standard,
  }) {
    final numeralSystem = _resolveNumeralSystem(locale, options);

    // Handle expired countdowns in remaining mode.
    if (mode == DateDifferenceMode.remaining && diff.isPast) {
      return _applyFinalCasing(
        options.expiredText ?? locale.expired,
        locale,
        options.casing,
      );
    }

    // Handle digital clock countdown style.
    if (options.style == DateDifferenceStyle.digital) {
      final digital = _formatDigital(diff, locale, options, numeralSystem);
      return _wrapModeTemplate(
        value: digital,
        diff: diff,
        locale: locale,
        mode: mode,
        isDigital: true,
      );
    }

    // Check just-now / now threshold.
    final threshold = options.justNowThreshold ??
        (options.includeSeconds ||
                (options.units?.contains(DateDifferenceUnit.second) ?? false)
            ? const Duration(seconds: 1)
            : const Duration(minutes: 1));

    if (!options.includeZeroUnits && diff.duration < threshold) {
      final nowText =
          mode == DateDifferenceMode.difference ? locale.now : locale.justNow;
      return _applyFinalCasing(nowText, locale, options.casing);
    }

    // Compute active unit values (with exact roll-up when explicit units set).
    final entries = _extractUnitEntries(diff, options);

    // Apply optional rounding + maxUnits truncation with carry propagation.
    final selected = _applyMaxUnitsAndRounding(diff, entries, options);

    if (selected.isEmpty) {
      final nowText =
          mode == DateDifferenceMode.difference ? locale.now : locale.justNow;
      return _applyFinalCasing(nowText, locale, options.casing);
    }

    // Handle natural relative day names ("Yesterday" / "Tomorrow") when enabled.
    if (options.useRelativeDayNames &&
        mode != DateDifferenceMode.difference &&
        options.units == null &&
        selected.length == 1 &&
        selected.first.unit == DateDifferenceUnit.day &&
        selected.first.value == 1) {
      if (diff.isPast &&
          (mode == DateDifferenceMode.elapsed ||
              mode == DateDifferenceMode.relative)) {
        return _applyFinalCasing(locale.yesterday, locale, options.casing);
      }
      if (diff.isFuture &&
          (mode == DateDifferenceMode.remaining ||
              mode == DateDifferenceMode.relative)) {
        return _applyFinalCasing(locale.tomorrow, locale, options.casing);
      }
    }

    final isPastRelative = mode == DateDifferenceMode.elapsed ||
        (mode == DateDifferenceMode.relative && diff.isPast);
    final isFutureRelative =
        mode == DateDifferenceMode.relative && diff.isFuture;

    final formattedParts = <String>[];
    for (final entry in selected) {
      final count = entry.value;
      final formattedNumber = NumeralFormatter.format(count, numeralSystem);
      final category = locale.pluralRule(count);
      final labels = locale.labelsFor(
        entry.unit,
        isPastRelative: isPastRelative,
        isFutureRelative: isFutureRelative,
      );
      var part = labels.formatUnit(
        count: count,
        formattedNumber: formattedNumber,
        category: category,
        style: options.style,
        numberUnitSeparator: locale.numberUnitSeparator,
      );
      final shouldLowercasePart = !locale.preserveNounCase &&
          options.style == DateDifferenceStyle.full &&
          ((mode != DateDifferenceMode.difference &&
                  options.casing == DateDifferenceCasing.localeDefault) ||
              options.casing == DateDifferenceCasing.sentence);
      if (shouldLowercasePart) {
        part = _lowercaseLocaleAware(part, locale.code);
      }
      formattedParts.add(part);
    }

    final isSingleUnitOfOne = selected.length == 1 && selected.first.value == 1;
    final joined = _joinParts(formattedParts, locale, options);
    final result = _wrapModeTemplate(
      value: joined,
      diff: diff,
      locale: locale,
      mode: mode,
      isDigital: false,
      isSingleUnitOfOne: isSingleUnitOfOne,
    );

    return _applyFinalCasing(result, locale, options.casing);
  }

  /// Formats [date] relative to [reference] by comparing calendar dates
  /// `(year, month, day)` and ignoring time-of-day.
  ///
  /// - Same calendar day -> localized `"Today"` (for example, `'Bugün'`).
  /// - Previous calendar day -> localized `"Yesterday"` (`'Dün'`), or
  ///   [DateDifferenceFormatOptions.expiredText] / `locale.expired` when
  ///   [mode] is [DateDifferenceMode.remaining].
  /// - Next calendar day -> localized `"Tomorrow"` (`'Yarın'`).
  /// - Any other day delta -> formatted date difference wrapped according to
  ///   [mode] (for example, `'3 days ago'`, `'in 3 days'`, or `'3 days left'`).
  static String formatCalendarDay({
    required DateTime date,
    required DateTime reference,
    required DateDifferenceLocale locale,
    DateDifferenceMode mode = DateDifferenceMode.relative,
    DateDifferenceFormatOptions options = DateDifferenceFormatOptions.standard,
  }) {
    final dayDelta = DateDifferenceCalculator.calendarDaysBetween(
      reference,
      date,
    );

    if (dayDelta == 0) {
      return _applyFinalCasing(locale.today, locale, options.casing);
    }
    if (dayDelta == -1) {
      if (mode == DateDifferenceMode.remaining) {
        return _applyFinalCasing(
          options.expiredText ?? locale.expired,
          locale,
          options.casing,
        );
      }
      return _applyFinalCasing(locale.yesterday, locale, options.casing);
    }
    if (dayDelta == 1) {
      if (mode == DateDifferenceMode.elapsed) {
        return _applyFinalCasing(locale.today, locale, options.casing);
      }
      return _applyFinalCasing(locale.tomorrow, locale, options.casing);
    }

    final normalizedRef =
        reference.isUtc == date.isUtc ? reference : reference.toUtc();
    final normalizedDate = reference.isUtc == date.isUtc ? date : date.toUtc();
    final refMidnight = DateTime.utc(
      normalizedRef.year,
      normalizedRef.month,
      normalizedRef.day,
    );
    final dateMidnight = DateTime.utc(
      normalizedDate.year,
      normalizedDate.month,
      normalizedDate.day,
    );
    final dateOnlyDiff = DateDifferenceCalculator.calculate(
      refMidnight,
      dateMidnight,
    );
    return format(
      diff: dateOnlyDiff,
      locale: locale,
      mode: mode,
      options: options.copyWith(
        includeTime: false,
        includeSeconds: false,
        useRelativeDayNames: false,
      ),
    );
  }

  static NumeralSystem _resolveNumeralSystem(
    DateDifferenceLocale locale,
    DateDifferenceFormatOptions options,
  ) {
    final useLocalized =
        options.useLocalizedDigits ?? locale.useLocalizedDigitsByDefault;
    return useLocalized ? locale.numeralSystem : NumeralSystem.western;
  }

  static String _formatDigital(
    DateDifference diff,
    DateDifferenceLocale locale,
    DateDifferenceFormatOptions options,
    NumeralSystem numeralSystem,
  ) {
    // Support MM:SS mode when units explicitly excludes hour/day/month/year.
    final explicit = options.units;
    if (explicit != null &&
        !explicit.contains(DateDifferenceUnit.year) &&
        !explicit.contains(DateDifferenceUnit.month) &&
        !explicit.contains(DateDifferenceUnit.week) &&
        !explicit.contains(DateDifferenceUnit.day) &&
        !explicit.contains(DateDifferenceUnit.hour)) {
      final totalMinutes = diff.duration.inMinutes;
      final seconds = diff.duration.inSeconds % 60;
      final mm = totalMinutes.toString().padLeft(2, '0');
      final ss = seconds.toString().padLeft(2, '0');
      return NumeralFormatter.formatDigits('$mm:$ss', numeralSystem);
    }

    final includeDate = diff.years > 0 || diff.months > 0 || diff.days > 0;
    final prefixParts = <String>[];

    if (includeDate) {
      if (explicit != null &&
          !explicit.contains(DateDifferenceUnit.year) &&
          !explicit.contains(DateDifferenceUnit.month)) {
        final totalDays = diff.totalDays;
        if (totalDays > 0) {
          final numStr = NumeralFormatter.format(totalDays, numeralSystem);
          prefixParts.add('$numStr${locale.day.compact}');
        }
      } else {
        if (diff.years > 0) {
          final numStr = NumeralFormatter.format(diff.years, numeralSystem);
          prefixParts.add('$numStr${locale.year.compact}');
        }
        if (diff.months > 0) {
          final numStr = NumeralFormatter.format(diff.months, numeralSystem);
          prefixParts.add('$numStr${locale.month.compact}');
        }
        if (diff.days > 0) {
          if (options.includeWeeks && diff.weeks > 0) {
            final weekNum = NumeralFormatter.format(diff.weeks, numeralSystem);
            prefixParts.add('$weekNum${locale.week.compact}');
            if (diff.daysWithoutWeeks > 0) {
              final dayNum = NumeralFormatter.format(
                diff.daysWithoutWeeks,
                numeralSystem,
              );
              prefixParts.add('$dayNum${locale.day.compact}');
            }
          } else {
            final numStr = NumeralFormatter.format(diff.days, numeralSystem);
            prefixParts.add('$numStr${locale.day.compact}');
          }
        }
      }
    }

    final hh = diff.hours.toString().padLeft(2, '0');
    final mm = diff.minutes.toString().padLeft(2, '0');
    final ss = diff.seconds.toString().padLeft(2, '0');
    final clockRaw = options.includeSeconds ? '$hh:$mm:$ss' : '$hh:$mm';
    final clock = NumeralFormatter.formatDigits(clockRaw, numeralSystem);

    if (prefixParts.isEmpty) {
      return clock;
    }
    return '${prefixParts.join(' ')} $clock';
  }

  static List<_UnitEntry> _extractUnitEntries(
    DateDifference diff,
    DateDifferenceFormatOptions options,
  ) {
    if (options.units != null) {
      return _extractExplicitUnits(diff, options.units!);
    }

    final hasDatePart = diff.years > 0 || diff.months > 0 || diff.days > 0;
    final activeUnits = <DateDifferenceUnit>[];

    if (hasDatePart || options.includeZeroUnits) {
      activeUnits.add(DateDifferenceUnit.year);
      activeUnits.add(DateDifferenceUnit.month);
      if (options.includeWeeks) {
        activeUnits.add(DateDifferenceUnit.week);
      }
      activeUnits.add(DateDifferenceUnit.day);
      if (options.includeTime) {
        activeUnits.add(DateDifferenceUnit.hour);
        activeUnits.add(DateDifferenceUnit.minute);
        if (options.includeSeconds) {
          activeUnits.add(DateDifferenceUnit.second);
        }
      }
    } else {
      activeUnits.add(DateDifferenceUnit.hour);
      activeUnits.add(DateDifferenceUnit.minute);
      if (options.includeSeconds) {
        activeUnits.add(DateDifferenceUnit.second);
      }
    }

    final values = <DateDifferenceUnit, int>{
      DateDifferenceUnit.year: diff.years,
      DateDifferenceUnit.month: diff.months,
      DateDifferenceUnit.week: options.includeWeeks ? diff.weeks : 0,
      DateDifferenceUnit.day:
          options.includeWeeks ? diff.daysWithoutWeeks : diff.days,
      DateDifferenceUnit.hour: diff.hours,
      DateDifferenceUnit.minute: diff.minutes,
      DateDifferenceUnit.second: diff.seconds,
    };

    return <_UnitEntry>[
      for (final unit in activeUnits)
        _UnitEntry(unit: unit, value: values[unit] ?? 0),
    ];
  }

  static List<_UnitEntry> _extractExplicitUnits(
    DateDifference diff,
    Set<DateDifferenceUnit> allowed,
  ) {
    if (allowed.isEmpty) {
      return const <_UnitEntry>[];
    }

    final hasYear = allowed.contains(DateDifferenceUnit.year);
    final hasMonth = allowed.contains(DateDifferenceUnit.month);
    final hasWeek = allowed.contains(DateDifferenceUnit.week);
    final hasDay = allowed.contains(DateDifferenceUnit.day);
    final hasHour = allowed.contains(DateDifferenceUnit.hour);
    final hasMinute = allowed.contains(DateDifferenceUnit.minute);
    final hasSecond = allowed.contains(DateDifferenceUnit.second);

    final counts = <DateDifferenceUnit, int>{};
    var remainingSeconds = 0;

    if (hasYear && hasMonth) {
      counts[DateDifferenceUnit.year] = diff.years;
      counts[DateDifferenceUnit.month] = diff.months;
      remainingSeconds = diff.days * Duration.secondsPerDay +
          diff.hours * Duration.secondsPerHour +
          diff.minutes * Duration.secondsPerMinute +
          diff.seconds;
    } else if (!hasYear && hasMonth) {
      counts[DateDifferenceUnit.month] = diff.years * 12 + diff.months;
      remainingSeconds = diff.days * Duration.secondsPerDay +
          diff.hours * Duration.secondsPerHour +
          diff.minutes * Duration.secondsPerMinute +
          diff.seconds;
    } else if (hasYear && !hasMonth) {
      counts[DateDifferenceUnit.year] = diff.years;
      final normalizedFrom =
          diff.from.isUtc == diff.to.isUtc ? diff.from : diff.from.toUtc();
      final normalizedTo =
          diff.from.isUtc == diff.to.isUtc ? diff.to : diff.to.toUtc();
      final earlier = diff.isPast ? normalizedTo : normalizedFrom;
      final later = diff.isPast ? normalizedFrom : normalizedTo;
      final anchor = DateDifferenceCalculator.addMonthsClamped(
        DateTime.utc(
          earlier.year,
          earlier.month,
          earlier.day,
          earlier.hour,
          earlier.minute,
          earlier.second,
          earlier.millisecond,
          earlier.microsecond,
        ),
        diff.years * 12,
      );
      final laterUtc = DateTime.utc(
        later.year,
        later.month,
        later.day,
        later.hour,
        later.minute,
        later.second,
        later.millisecond,
        later.microsecond,
      );
      remainingSeconds = laterUtc.difference(anchor).inSeconds;
    } else {
      remainingSeconds = diff.duration.inSeconds;
    }

    if (hasWeek) {
      const secondsPerWeek = 7 * Duration.secondsPerDay;
      counts[DateDifferenceUnit.week] = remainingSeconds ~/ secondsPerWeek;
      remainingSeconds %= secondsPerWeek;
    }
    if (hasDay) {
      counts[DateDifferenceUnit.day] =
          remainingSeconds ~/ Duration.secondsPerDay;
      remainingSeconds %= Duration.secondsPerDay;
    }
    if (hasHour) {
      counts[DateDifferenceUnit.hour] =
          remainingSeconds ~/ Duration.secondsPerHour;
      remainingSeconds %= Duration.secondsPerHour;
    }
    if (hasMinute) {
      counts[DateDifferenceUnit.minute] =
          remainingSeconds ~/ Duration.secondsPerMinute;
      remainingSeconds %= Duration.secondsPerMinute;
    }
    if (hasSecond) {
      counts[DateDifferenceUnit.second] = remainingSeconds;
    }

    return <_UnitEntry>[
      for (final unit in _allUnitsOrdered)
        if (allowed.contains(unit))
          _UnitEntry(unit: unit, value: counts[unit] ?? 0),
    ];
  }

  static List<_UnitEntry> _applyMaxUnitsAndRounding(
    DateDifference diff,
    List<_UnitEntry> entries,
    DateDifferenceFormatOptions options,
  ) {
    if (options.includeZeroUnits) {
      if (options.maxUnits != null && entries.length > options.maxUnits!) {
        return entries.sublist(0, options.maxUnits!);
      }
      return entries;
    }

    final nonZeroIndices = <int>[];
    for (var i = 0; i < entries.length; i++) {
      if (entries[i].value > 0) {
        nonZeroIndices.add(i);
      }
    }

    if (nonZeroIndices.isEmpty) {
      return const <_UnitEntry>[];
    }

    final maxUnits = options.maxUnits;
    if (maxUnits == null) {
      return <_UnitEntry>[for (final idx in nonZeroIndices) entries[idx]];
    }

    // Even when nonZeroIndices.length <= maxUnits, if rounding is enabled and
    // finer sub-units exist on `diff` (for example, `1 day 18 hours` with
    // `maxUnits: 1, round: true`), evaluate rounding cleanly.
    if (!options.round) {
      final takeCount =
          nonZeroIndices.length < maxUnits ? nonZeroIndices.length : maxUnits;
      return <_UnitEntry>[
        for (var i = 0; i < takeCount; i++) entries[nonZeroIndices[i]],
      ];
    }

    final hasWeeks = options.includeWeeks ||
        (options.units?.contains(DateDifferenceUnit.week) ?? false);

    // Build full hierarchy for accurate rounding and carry-up (e.g. 23h 45m ->
    // 1d, 11mo 20d -> 1y, 59m 40s -> 1h).
    final fullHierarchy = options.units != null
        ? <DateDifferenceUnit>[for (final e in entries) e.unit]
        : <DateDifferenceUnit>[
            DateDifferenceUnit.year,
            DateDifferenceUnit.month,
            if (hasWeeks) DateDifferenceUnit.week,
            DateDifferenceUnit.day,
            DateDifferenceUnit.hour,
            DateDifferenceUnit.minute,
            DateDifferenceUnit.second,
          ];

    final fullValues = <DateDifferenceUnit, int>{
      if (options.units != null)
        for (final e in entries) e.unit: e.value
      else ...<DateDifferenceUnit, int>{
        DateDifferenceUnit.year: diff.years,
        DateDifferenceUnit.month: diff.months,
        if (hasWeeks) DateDifferenceUnit.week: diff.weeks,
        DateDifferenceUnit.day: hasWeeks ? diff.daysWithoutWeeks : diff.days,
        DateDifferenceUnit.hour: diff.hours,
        DateDifferenceUnit.minute: diff.minutes,
        DateDifferenceUnit.second: diff.seconds,
      },
    };

    final displayCutoffIndex = nonZeroIndices[nonZeroIndices.length < maxUnits
        ? nonZeroIndices.length - 1
        : maxUnits - 1];
    final cutoffUnit = entries[displayCutoffIndex].unit;
    final fullCutoffIndex = fullHierarchy.indexOf(cutoffUnit);

    if (fullCutoffIndex != -1 && fullCutoffIndex + 1 < fullHierarchy.length) {
      final trailing = <_UnitEntry>[
        for (var i = fullCutoffIndex + 1; i < fullHierarchy.length; i++)
          _UnitEntry(
            unit: fullHierarchy[i],
            value: fullValues[fullHierarchy[i]] ?? 0,
          ),
      ];
      final fraction = _remainderFractionOfUnit(cutoffUnit, trailing);
      if (fraction >= 0.5) {
        _incrementWithCarry(
          fullValues,
          fullHierarchy,
          fullCutoffIndex,
          hasWeeks,
        );
      }
      // Zero out units strictly below cutoff after rounding.
      for (var i = fullCutoffIndex + 1; i < fullHierarchy.length; i++) {
        fullValues[fullHierarchy[i]] = 0;
      }
    }

    final updated = <_UnitEntry>[
      for (final unit in fullHierarchy)
        if ((fullValues[unit] ?? 0) > 0)
          _UnitEntry(unit: unit, value: fullValues[unit]!),
    ];

    if (updated.length > maxUnits) {
      return updated.sublist(0, maxUnits);
    }
    return updated;
  }

  static double _remainderFractionOfUnit(
    DateDifferenceUnit unit,
    List<_UnitEntry> trailing,
  ) {
    var approxSeconds = 0.0;
    for (final entry in trailing) {
      approxSeconds += entry.value * _approxSecondsPerUnit(entry.unit);
    }
    final unitSeconds = _approxSecondsPerUnit(unit);
    if (unitSeconds <= 0) {
      return 0;
    }
    return approxSeconds / unitSeconds;
  }

  static double _approxSecondsPerUnit(DateDifferenceUnit unit) {
    return switch (unit) {
      DateDifferenceUnit.year => 365.2425 * Duration.secondsPerDay,
      DateDifferenceUnit.month => 30.436875 * Duration.secondsPerDay,
      DateDifferenceUnit.week => 7.0 * Duration.secondsPerDay,
      DateDifferenceUnit.day => Duration.secondsPerDay.toDouble(),
      DateDifferenceUnit.hour => Duration.secondsPerHour.toDouble(),
      DateDifferenceUnit.minute => Duration.secondsPerMinute.toDouble(),
      DateDifferenceUnit.second => 1.0,
    };
  }

  static void _incrementWithCarry(
    Map<DateDifferenceUnit, int> values,
    List<DateDifferenceUnit> order,
    int index,
    bool hasWeeks,
  ) {
    var currentIndex = index;
    while (currentIndex >= 0) {
      final unit = order[currentIndex];
      final nextValue = (values[unit] ?? 0) + 1;
      final rollover = _rolloverLimit(unit, hasWeeks);

      if (rollover != null && nextValue >= rollover && currentIndex > 0) {
        final parentUnit = order[currentIndex - 1];
        if (_canCarryInto(unit, parentUnit, hasWeeks)) {
          values[unit] = 0;
          currentIndex -= 1;
          continue;
        }
      }

      values[unit] = nextValue;
      break;
    }
  }

  static int? _rolloverLimit(DateDifferenceUnit unit, bool hasWeeks) {
    return switch (unit) {
      DateDifferenceUnit.second => 60,
      DateDifferenceUnit.minute => 60,
      DateDifferenceUnit.hour => 24,
      DateDifferenceUnit.day => hasWeeks ? 7 : null,
      DateDifferenceUnit.month => 12,
      DateDifferenceUnit.week || DateDifferenceUnit.year => null,
    };
  }

  static bool _canCarryInto(
    DateDifferenceUnit child,
    DateDifferenceUnit parent,
    bool hasWeeks,
  ) {
    return switch (child) {
      DateDifferenceUnit.second => parent == DateDifferenceUnit.minute,
      DateDifferenceUnit.minute => parent == DateDifferenceUnit.hour,
      DateDifferenceUnit.hour => parent == DateDifferenceUnit.day,
      DateDifferenceUnit.day => hasWeeks && parent == DateDifferenceUnit.week,
      DateDifferenceUnit.month => parent == DateDifferenceUnit.year,
      DateDifferenceUnit.week || DateDifferenceUnit.year => false,
    };
  }

  static String _joinParts(
    List<String> parts,
    DateDifferenceLocale locale,
    DateDifferenceFormatOptions options,
  ) {
    if (parts.isEmpty) {
      return '';
    }
    if (parts.length == 1) {
      return parts.first;
    }

    final defaultSep = options.style == DateDifferenceStyle.compact
        ? ' '
        : locale.unitSeparator;
    final middleSep = options.separator ??
        (options.useConjunction ? locale.listSeparator : defaultSep);

    final String finalSep;
    if (options.lastSeparator != null) {
      finalSep = options.lastSeparator!;
    } else if (options.useConjunction) {
      if (locale.unitSeparator.isEmpty) {
        finalSep = locale.conjunction;
      } else if (locale.conjunction.endsWith('-')) {
        finalSep = ' ${locale.conjunction}';
      } else {
        finalSep = ' ${locale.conjunction} ';
      }
    } else {
      finalSep = middleSep;
    }

    if (parts.length == 2) {
      return '${parts[0]}$finalSep${parts[1]}';
    }

    final leading = parts.sublist(0, parts.length - 1).join(middleSep);
    return '$leading$finalSep${parts.last}';
  }

  static String _wrapModeTemplate({
    required String value,
    required DateDifference diff,
    required DateDifferenceLocale locale,
    required DateDifferenceMode mode,
    required bool isDigital,
    bool isSingleUnitOfOne = false,
  }) {
    if (mode == DateDifferenceMode.difference) {
      return value;
    }
    if (isDigital && mode == DateDifferenceMode.remaining) {
      return value;
    }
    if (mode == DateDifferenceMode.elapsed) {
      return locale.agoTemplate.replaceAll('{value}', value);
    }
    if (mode == DateDifferenceMode.remaining) {
      final template =
          (isSingleUnitOfOne && locale.remainingSingularTemplate != null)
              ? locale.remainingSingularTemplate!
              : locale.remainingTemplate;
      return template.replaceAll('{value}', value);
    }
    // DateDifferenceMode.relative
    if (diff.isPast) {
      return locale.agoTemplate.replaceAll('{value}', value);
    }
    if (diff.isFuture) {
      return locale.inFutureTemplate.replaceAll('{value}', value);
    }
    return locale.justNow;
  }

  static String _applyFinalCasing(
    String text,
    DateDifferenceLocale locale,
    DateDifferenceCasing casing,
  ) {
    if (text.isEmpty) {
      return text;
    }
    return switch (casing) {
      DateDifferenceCasing.localeDefault || DateDifferenceCasing.title => text,
      DateDifferenceCasing.lower => _lowercaseLocaleAware(text, locale.code),
      DateDifferenceCasing.sentence => _capitalizeFirstLocaleAware(
          text,
          locale.code,
        ),
    };
  }

  static String _lowercaseLocaleAware(String input, String localeCode) {
    if (localeCode == 'tr' || localeCode == 'az') {
      return input.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
    }
    return input.toLowerCase();
  }

  static String _capitalizeFirstLocaleAware(String input, String localeCode) {
    if (input.isEmpty) {
      return input;
    }
    final first = input[0];
    final rest = input.substring(1);
    final upperFirst = (localeCode == 'tr' || localeCode == 'az')
        ? (first == 'i'
            ? 'İ'
            : first == 'ı'
                ? 'I'
                : first.toUpperCase())
        : first.toUpperCase();
    return '$upperFirst$rest';
  }
}

class _UnitEntry {
  const _UnitEntry({required this.unit, required this.value});

  final DateDifferenceUnit unit;
  final int value;
}
