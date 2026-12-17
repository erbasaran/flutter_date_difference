import 'dart:io' as io;

/// Reads the system locale from `dart:io` [io.Platform.localeName].
String getSystemLocale() {
  try {
    return io.Platform.localeName;
  } on Object {
    return 'en';
  }
}
