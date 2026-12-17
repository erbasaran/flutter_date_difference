import 'dart:async';

import 'package:flutter/widgets.dart';

import '../calculator/date_difference_calculator.dart';
import '../flutter_date_difference_base.dart';
import '../formatter/date_difference_formatter.dart';
import '../locale_providers/locale_provider.dart' as locale_provider;
import '../localization/date_difference_locale.dart';
import '../localization/locale_registry.dart';
import '../models/date_difference.dart';
import '../models/date_difference_enums.dart';
import '../models/date_difference_options.dart';
import '../streams/date_difference_stream.dart';
import 'date_difference_scope.dart';

/// Builder callback invoked by [DateDifferenceBuilder] with both the
/// structured [DateDifference] and its localized [formatted] string.
typedef DateDifferenceWidgetBuilder = Widget Function(
  BuildContext context,
  DateDifference difference,
  String formatted,
);

/// A lifecycle-safe, adaptive live-updating widget that computes and formats
/// a date difference, elapsed time, remaining countdown, or relative timestamp.
///
/// When [reference] is `null` and [autoUpdate] is `true`, [DateDifferenceBuilder]
/// automatically schedules smart, battery-friendly refresh ticks:
/// - Every `1 second` for countdowns showing seconds or differences under 1 minute.
/// - Every `1 minute` for differences under 1 day.
/// - Every `1 hour` for differences of 1 day or more.
///
/// Locale resolution order:
/// 1. Explicit [locale] parameter.
/// 2. Explicit [language] parameter.
/// 3. Nearest ancestor [FlutterDateDifferenceScope].
/// 4. Ambient `Localizations.maybeLocaleOf(context)` (`MaterialApp.locale`).
/// 5. [FlutterDateDifference.defaultLanguage] or the platform locale.
class DateDifferenceBuilder extends StatefulWidget {
  /// Creates a [DateDifferenceBuilder].
  const DateDifferenceBuilder({
    super.key,
    required this.target,
    required this.builder,
    this.reference,
    this.mode = DateDifferenceMode.relative,
    this.language,
    this.locale,
    this.options,
    this.refreshInterval,
    this.autoUpdate = true,
    this.onComplete,
    this.clock,
  });

  /// The target timestamp being compared against [reference] (or current time).
  final DateTime target;

  /// Optional fixed reference timestamp. When `null`, live current time from
  /// [clock] (or `DateTime.now()`) is used.
  final DateTime? reference;

  /// Formatting mode (`difference`, `elapsed`, `remaining`, or `relative`).
  final DateDifferenceMode mode;

  /// Optional explicit BCP-47 language tag (for example, `'tr'`, `'en'`,
  /// `'de-DE'`).
  final String? language;

  /// Optional explicit [DateDifferenceLocale] overriding [language].
  final DateDifferenceLocale? locale;

  /// Optional formatting configuration. When `null`, inherits from the nearest
  /// [FlutterDateDifferenceScope] or [FlutterDateDifference.globalDefaultOptions].
  final DateDifferenceFormatOptions? options;

  /// Optional fixed refresh interval. When `null`, chooses an adaptive
  /// interval automatically based on the current difference and effective
  /// formatting options.
  final Duration? refreshInterval;

  /// Whether live ticking is enabled when [reference] is `null`.
  final bool autoUpdate;

  /// Invoked once when [mode] is [DateDifferenceMode.remaining] and the
  /// countdown reaches or passes [target].
  final VoidCallback? onComplete;

  /// Optional clock function returning the current [DateTime] (defaults to
  /// `DateTime.now`). Useful for deterministic testing.
  final DateTime Function()? clock;

  /// Builder invoked to construct the child widget tree.
  final DateDifferenceWidgetBuilder builder;

  @override
  State<DateDifferenceBuilder> createState() => _DateDifferenceBuilderState();
}

class _DateDifferenceBuilderState extends State<DateDifferenceBuilder> {
  Timer? _timer;
  bool _completedFired = false;
  DateDifferenceFormatOptions _effectiveOptions =
      DateDifferenceFormatOptions.standard;

  DateTime _currentReference() {
    if (widget.reference != null) {
      return widget.reference!;
    }
    return (widget.clock ?? DateTime.now)();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = FlutterDateDifferenceScope.maybeOf(context);
    final nextOptions = widget.options ??
        scope?.options ??
        FlutterDateDifference.globalDefaultOptions;
    final optionsChanged = nextOptions != _effectiveOptions;
    _effectiveOptions = nextOptions;
    if (_timer == null || optionsChanged) {
      _reschedule();
    }
  }

  @override
  void didUpdateWidget(covariant DateDifferenceBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    final scope = FlutterDateDifferenceScope.maybeOf(context);
    _effectiveOptions = widget.options ??
        scope?.options ??
        FlutterDateDifference.globalDefaultOptions;

    if (oldWidget.target != widget.target ||
        oldWidget.reference != widget.reference ||
        oldWidget.mode != widget.mode ||
        oldWidget.autoUpdate != widget.autoUpdate ||
        oldWidget.refreshInterval != widget.refreshInterval ||
        oldWidget.options != widget.options) {
      if (oldWidget.target != widget.target || oldWidget.mode != widget.mode) {
        _completedFired = false;
      }
      _reschedule();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  void _reschedule() {
    _timer?.cancel();
    _timer = null;
    _checkCompletionAndSchedule();
  }

  void _checkCompletionAndSchedule() {
    final diff = DateDifferenceCalculator.calculate(
      _currentReference(),
      widget.target,
    );

    if (widget.mode == DateDifferenceMode.remaining && !diff.isFuture) {
      if (!_completedFired) {
        _completedFired = true;
        if (widget.onComplete != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              widget.onComplete?.call();
            }
          });
        }
      }
      return;
    }

    if (widget.reference != null || !widget.autoUpdate) {
      return;
    }

    final delay = widget.refreshInterval ??
        DateDifferenceStream.adaptiveInterval(diff, _effectiveOptions);
    _timer = Timer(delay, () {
      if (!mounted) {
        return;
      }
      setState(() {});
      _checkCompletionAndSchedule();
    });
  }

  DateDifferenceLocale _resolveLocale(BuildContext context) {
    if (widget.locale != null) {
      return widget.locale!;
    }
    if (widget.language != null) {
      return LocaleRegistry.resolve(widget.language);
    }
    final scopeLocale = FlutterDateDifferenceScope.maybeOf(
      context,
    )?.resolvedLocale;
    if (scopeLocale != null) {
      return scopeLocale;
    }
    final contextLocale = Localizations.maybeLocaleOf(context);
    if (contextLocale != null) {
      return LocaleRegistry.resolve(contextLocale.toLanguageTag());
    }
    return LocaleRegistry.resolve(
      FlutterDateDifference.defaultLanguage ??
          locale_provider.getSystemLocale(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final diff = DateDifferenceCalculator.calculate(
      _currentReference(),
      widget.target,
    );
    final resolvedLocale = _resolveLocale(context);
    final formatted = DateDifferenceFormatter.format(
      diff: diff,
      locale: resolvedLocale,
      mode: widget.mode,
      options: _effectiveOptions,
    );
    return widget.builder(context, diff, formatted);
  }
}
