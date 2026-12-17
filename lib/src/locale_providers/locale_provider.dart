import 'locale_provider_stub.dart'
    if (dart.library.ui) 'locale_provider_ui.dart'
    if (dart.library.io) 'locale_provider_io.dart' as provider;

/// Returns the current system locale tag (for example, `'en-US'` or `'tr_TR'`)
/// in a cross-platform, Web/WASM-compatible way.
String getSystemLocale() => provider.getSystemLocale();
