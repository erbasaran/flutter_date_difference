import '../flutter_date_difference_base.dart';
import '../formatter/date_difference_formatter.dart';
import '../locale_providers/locale_provider.dart' as locale_provider;
import '../localization/date_difference_locale.dart';
import '../localization/locale_registry.dart';
import '../models/date_difference.dart';
import '../models/date_difference_enums.dart';
import '../models/date_difference_options.dart';

/// Convenience extensions on [Duration] for localized human-readable and
/// digital countdown formatting.
extension FlutterDurationDifferenceExtension on Duration {
  /// Converts this [Duration] into a structured [DateDifference].
  DateDifference toDateDifference({DateTime? reference}) {
    return DateDifference.fromDuration(this, reference: reference);
  }

  /// Formats this [Duration] as a localized human-readable string.
  ///
  /// Example:
  /// ```dart
  /// const Duration(hours: 2, minutes: 35).formattedDifference(language: 'tr');
  /// // "2 Saat 35 Dakika"
  /// ```
  String formattedDifference({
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
    final diff = DateDifference.fromDuration(this);
    return DateDifferenceFormatter.format(
      diff: diff,
      locale: resolvedLocale,
      mode: mode,
      options: options ?? FlutterDateDifference.globalDefaultOptions,
    );
  }

  /// Formats this [Duration] in digital clock notation (for example,
  /// `"02:15:30"` or `"3d 02:15:30"`).
  String toDigitalCountdown({
    String? language,
    DateDifferenceLocale? locale,
    bool includeSeconds = true,
    bool? useLocalizedDigits,
  }) {
    return formattedDifference(
      language: language,
      locale: locale,
      options: DateDifferenceFormatOptions(
        style: DateDifferenceStyle.digital,
        includeTime: true,
        includeSeconds: includeSeconds,
        useLocalizedDigits: useLocalizedDigits,
      ),
    );
  }
}
