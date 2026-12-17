import 'dart:async';

import '../calculator/date_difference_calculator.dart';
import '../formatter/date_difference_formatter.dart';
import '../localization/date_difference_locale.dart';
import '../models/date_difference.dart';
import '../models/date_difference_enums.dart';
import '../models/date_difference_options.dart';

/// Reactive, adaptive-interval stream utilities for observing live date
/// differences and formatted timestamps inside BLoC, Riverpod, ViewModels, or
/// custom state controllers.
abstract final class DateDifferenceStream {
  /// Returns a battery-friendly refresh interval appropriate for [diff] and
  /// [options].
  ///
  /// - `1 second` when seconds/digital clock are displayed or the difference
  ///   is shorter than 1 minute.
  /// - `1 minute` when the difference is shorter than 1 day.
  /// - `1 hour` when the difference is 1 day or longer.
  static Duration adaptiveInterval(
    DateDifference diff,
    DateDifferenceFormatOptions options,
  ) {
    final showsSeconds = options.includeSeconds ||
        options.style == DateDifferenceStyle.digital ||
        (options.units?.contains(DateDifferenceUnit.second) ?? false);
    if (showsSeconds || diff.duration < const Duration(minutes: 1)) {
      return const Duration(seconds: 1);
    }
    if (diff.duration < const Duration(days: 1)) {
      return const Duration(minutes: 1);
    }
    return const Duration(hours: 1);
  }

  /// Creates a cold [Stream] emitting live [DateDifference] snapshots from
  /// current time (via [clock] or `DateTime.now`) to [target].
  ///
  /// - Emits the initial [DateDifference] immediately when subscribed.
  /// - Supports `pause`, `resume`, and `cancel` cleanly without timer leaks.
  /// - When [stopAtZero] is `true` and [target] is no longer in the future,
  ///   emits the final snapshot and closes the stream automatically.
  static Stream<DateDifference> watchDifference(
    DateTime target, {
    Duration? interval,
    DateDifferenceFormatOptions options = DateDifferenceFormatOptions.standard,
    bool stopAtZero = false,
    DateTime Function()? clock,
  }) {
    late StreamController<DateDifference> controller;
    Timer? timer;

    void cancelTimer() {
      timer?.cancel();
      timer = null;
    }

    void emitAndSchedule() {
      if (controller.isClosed || controller.isPaused) {
        return;
      }
      final now = (clock ?? DateTime.now)();
      final diff = DateDifferenceCalculator.calculate(now, target);
      controller.add(diff);

      if (stopAtZero && !diff.isFuture) {
        cancelTimer();
        unawaited(controller.close());
        return;
      }

      final delay = interval ?? adaptiveInterval(diff, options);
      cancelTimer();
      timer = Timer(delay, emitAndSchedule);
    }

    controller = StreamController<DateDifference>(
      onListen: emitAndSchedule,
      onPause: cancelTimer,
      onResume: emitAndSchedule,
      onCancel: cancelTimer,
    );

    return controller.stream;
  }

  /// Creates a cold [Stream] emitting localized formatted strings for [target]
  /// in [mode].
  ///
  /// When [distinct] is `true` (default), suppresses consecutive duplicate
  /// string emissions to avoid unnecessary UI rebuilds.
  static Stream<String> watchFormatted({
    required DateTime target,
    required DateDifferenceLocale locale,
    DateDifferenceMode mode = DateDifferenceMode.relative,
    DateDifferenceFormatOptions options = DateDifferenceFormatOptions.standard,
    Duration? interval,
    DateTime Function()? clock,
    bool distinct = true,
  }) {
    final stream = watchDifference(
      target,
      interval: interval,
      options: options,
      stopAtZero: mode == DateDifferenceMode.remaining,
      clock: clock,
    ).map(
      (diff) => DateDifferenceFormatter.format(
        diff: diff,
        locale: locale,
        mode: mode,
        options: options,
      ),
    );
    return distinct ? stream.distinct() : stream;
  }
}
