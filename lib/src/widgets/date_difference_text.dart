import 'package:flutter/widgets.dart';

import '../localization/date_difference_locale.dart';
import '../models/date_difference_enums.dart';
import '../models/date_difference_options.dart';
import 'date_difference_builder.dart';

/// A drop-in live-updating [Text] widget displaying localized date
/// differences, elapsed times ("time ago"), remaining countdowns ("time left"),
/// or bidirectional relative timestamps.
///
/// Automatically inherits configuration from the nearest
/// `FlutterDateDifferenceScope` or ambient `Localizations.maybeLocaleOf(context)`
/// when neither [language] nor [locale] is specified.
///
/// ### Examples
/// ```dart
/// DateDifferenceText.elapsed(post.createdAt)
/// DateDifferenceText.remaining(
///   saleEndsAt,
///   options: DateDifferenceFormatOptions.digitalCountdown,
///   onComplete: () => debugPrint('Sale ended'),
/// )
/// DateDifferenceText.between(startDate, endDate, language: 'tr')
/// ```
class DateDifferenceText extends StatelessWidget {
  /// Creates a [DateDifferenceText] widget with configurable [mode].
  const DateDifferenceText(
    this.target, {
    super.key,
    this.reference,
    this.mode = DateDifferenceMode.relative,
    this.language,
    this.locale,
    this.options,
    this.refreshInterval,
    this.autoUpdate = true,
    this.onComplete,
    this.clock,
    this.style,
    this.textAlign,
    this.textDirection,
    this.softWrap,
    this.overflow,
    this.maxLines,
    this.semanticsLabel,
  });

  /// Creates a live-updating "time ago" text widget for elapsed time since
  /// [since].
  const DateDifferenceText.elapsed(
    DateTime since, {
    super.key,
    this.reference,
    this.language,
    this.locale,
    this.options,
    this.refreshInterval,
    this.autoUpdate = true,
    this.clock,
    this.style,
    this.textAlign,
    this.textDirection,
    this.softWrap,
    this.overflow,
    this.maxLines,
    this.semanticsLabel,
  })  : target = since,
        mode = DateDifferenceMode.elapsed,
        onComplete = null;

  /// Creates a live-updating countdown text widget showing remaining time until
  /// [deadline].
  const DateDifferenceText.remaining(
    DateTime deadline, {
    super.key,
    this.reference,
    this.language,
    this.locale,
    this.options,
    this.refreshInterval,
    this.autoUpdate = true,
    this.onComplete,
    this.clock,
    this.style,
    this.textAlign,
    this.textDirection,
    this.softWrap,
    this.overflow,
    this.maxLines,
    this.semanticsLabel,
  })  : target = deadline,
        mode = DateDifferenceMode.remaining;

  /// Creates a live-updating bidirectional relative timestamp widget
  /// (past: `"2 days ago"`, future: `"in 2 days"`, present: `"Just now"`).
  const DateDifferenceText.relative(
    this.target, {
    super.key,
    this.reference,
    this.language,
    this.locale,
    this.options,
    this.refreshInterval,
    this.autoUpdate = true,
    this.clock,
    this.style,
    this.textAlign,
    this.textDirection,
    this.softWrap,
    this.overflow,
    this.maxLines,
    this.semanticsLabel,
  })  : mode = DateDifferenceMode.relative,
        onComplete = null;

  /// Creates a static text widget displaying the unsigned difference between
  /// [from] and [to].
  const DateDifferenceText.between(
    DateTime from,
    DateTime to, {
    super.key,
    this.language,
    this.locale,
    this.options,
    this.style,
    this.textAlign,
    this.textDirection,
    this.softWrap,
    this.overflow,
    this.maxLines,
    this.semanticsLabel,
  })  : reference = from,
        target = to,
        mode = DateDifferenceMode.difference,
        refreshInterval = null,
        autoUpdate = false,
        onComplete = null,
        clock = null;

  /// Target timestamp.
  final DateTime target;

  /// Optional fixed reference timestamp (`null` tracks live current time).
  final DateTime? reference;

  /// Semantic display mode.
  final DateDifferenceMode mode;

  /// Optional explicit language code (for example, `'en'`, `'tr'`, `'de'`).
  final String? language;

  /// Optional explicit [DateDifferenceLocale].
  final DateDifferenceLocale? locale;

  /// Optional formatting options overriding the ancestor scope or global
  /// defaults.
  final DateDifferenceFormatOptions? options;

  /// Optional fixed refresh interval.
  final Duration? refreshInterval;

  /// Whether to auto-update live when [reference] is `null`.
  final bool autoUpdate;

  /// Optional callback invoked once when a remaining countdown finishes.
  final VoidCallback? onComplete;

  /// Optional injectable clock for deterministic testing.
  final DateTime Function()? clock;

  /// Text style passed to the underlying [Text] widget.
  final TextStyle? style;

  /// Text alignment passed to the underlying [Text] widget.
  final TextAlign? textAlign;

  /// Optional text direction override passed to the underlying [Text] widget.
  final TextDirection? textDirection;

  /// Whether text should break at soft line breaks.
  final bool? softWrap;

  /// How visual overflow should be handled.
  final TextOverflow? overflow;

  /// Maximum number of lines for the text to span.
  final int? maxLines;

  /// Optional semantic label for accessibility.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return DateDifferenceBuilder(
      target: target,
      reference: reference,
      mode: mode,
      language: language,
      locale: locale,
      options: options,
      refreshInterval: refreshInterval,
      autoUpdate: autoUpdate,
      onComplete: onComplete,
      clock: clock,
      builder: (context, _, formatted) {
        return Text(
          formatted,
          style: style,
          textAlign: textAlign,
          textDirection: textDirection,
          softWrap: softWrap,
          overflow: overflow,
          maxLines: maxLines,
          semanticsLabel: semanticsLabel,
        );
      },
    );
  }
}
