import '../flutter_date_difference_base.dart';
import '../formatter/date_difference_formatter.dart';
import '../locale_providers/locale_provider.dart' as locale_provider;
import '../localization/date_difference_locale.dart';
import '../localization/locale_registry.dart';
import '../models/date_difference.dart';
import '../models/date_difference_enums.dart';
import '../models/date_difference_options.dart';

/// Direct localized formatting shortcuts on [DateDifference] instances.
extension DateDifferenceFormattingExtension on DateDifference {
  /// Formats this [DateDifference] using [language] or [locale], [mode], and
  /// [options].
  String format({
    String? language,
    DateDifferenceLocale? locale,
    DateDifferenceMode mode = DateDifferenceMode.difference,
    DateDifferenceFormatOptions? options,
  }) {
    final resolvedLocale = locale ??
        LocaleRegistry.resolve(
          language ??
              FlutterDateDifference.defaultLanguage ??
              locale_provider.getSystemLocale(),
        );
    return DateDifferenceFormatter.format(
      diff: this,
      locale: resolvedLocale,
      mode: mode,
      options: options ?? FlutterDateDifference.globalDefaultOptions,
    );
  }

  /// Formats this [DateDifference] as elapsed time (`"2 days ago"` /
  /// `"2 gün önce"`).
  String formatElapsed({
    String? language,
    DateDifferenceLocale? locale,
    DateDifferenceFormatOptions? options,
  }) {
    return format(
      language: language,
      locale: locale,
      mode: DateDifferenceMode.elapsed,
      options: options,
    );
  }

  /// Formats this [DateDifference] as remaining countdown time (`"2 days left"`
  /// / `"2 gün kaldı"`).
  String formatRemaining({
    String? language,
    DateDifferenceLocale? locale,
    DateDifferenceFormatOptions? options,
    String? expiredText,
  }) {
    var effectiveOptions =
        options ?? FlutterDateDifference.globalDefaultOptions;
    if (expiredText != null) {
      effectiveOptions = effectiveOptions.copyWith(expiredText: expiredText);
    }
    return format(
      language: language,
      locale: locale,
      mode: DateDifferenceMode.remaining,
      options: effectiveOptions,
    );
  }

  /// Formats this [DateDifference] bidirectionally (`"2 days ago"` /
  /// `"in 2 days"` / `"Just now"`).
  String formatRelative({
    String? language,
    DateDifferenceLocale? locale,
    DateDifferenceFormatOptions? options,
  }) {
    return format(
      language: language,
      locale: locale,
      mode: DateDifferenceMode.relative,
      options: options,
    );
  }
}
