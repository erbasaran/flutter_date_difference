/// The temporal direction from a reference date to a target date.
enum DateDifferenceDirection {
  /// The target date occurs before the reference date.
  past,

  /// The target date occurs at the exact same instant as the reference date.
  present,

  /// The target date occurs after the reference date.
  future,
}

/// Calendar and time units supported when calculating or formatting
/// date differences.
enum DateDifferenceUnit {
  /// Calendar years.
  year,

  /// Calendar months.
  month,

  /// Seven-day weeks (derived from remaining calendar days when enabled).
  week,

  /// Calendar days.
  day,

  /// Hours (0–23).
  hour,

  /// Minutes (0–59).
  minute,

  /// Seconds (0–59).
  second,
}

/// Visual verbosity and layout style for formatted date differences.
enum DateDifferenceStyle {
  /// Full localized unit words (for example, `"2 Years 3 Months 5 Days"`).
  full,

  /// Abbreviated localized unit words (for example, `"2 yrs 3 mos 5 days"`).
  short,

  /// Minimal compact symbols (for example, `"2y 3m 5d"`).
  compact,

  /// Digital clock notation for countdowns and timers
  /// (for example, `"02:15:30"` or `"3d 02:15:30"`).
  digital,
}

/// Text casing behavior applied to formatted output.
enum DateDifferenceCasing {
  /// Uses the natural default casing for each locale and formatting mode.
  ///
  /// For standalone duration formatting, preserves the locale's unit casing
  /// (for example, `"2 Days"`). For relative/elapsed/remaining sentences,
  /// adapts casing to natural sentence rules while preserving required noun
  /// capitalization in languages such as German.
  localeDefault,

  /// Converts the output to lowercase (preserving locale-specific rules).
  lower,

  /// Capitalizes only the first character of the formatted result.
  sentence,

  /// Keeps each unit label in its capitalized/title form.
  title,
}

/// High-level semantic display mode for date difference widgets and formatters.
enum DateDifferenceMode {
  /// Plain unsigned duration between two dates (for example, `"2 Days"`).
  difference,

  /// Elapsed time since a past date (for example, `"2 days ago"`).
  elapsed,

  /// Remaining time until a future deadline (for example, `"2 days left"`).
  remaining,

  /// Bidirectional relative phrasing (past: `"2 days ago"`,
  /// future: `"in 2 days"`, present: `"Just now"`).
  relative,
}
