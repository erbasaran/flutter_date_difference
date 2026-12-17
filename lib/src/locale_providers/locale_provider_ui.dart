import 'dart:ui' as ui;

/// Reads the system locale from Flutter's [ui.PlatformDispatcher].
///
/// Works seamlessly across Android, iOS, Web (JS & WASM), Windows, macOS,
/// and Linux with zero third-party dependencies.
String getSystemLocale() {
  try {
    final locale = ui.PlatformDispatcher.instance.locale;
    return locale.toLanguageTag();
  } on Object {
    return 'en';
  }
}
