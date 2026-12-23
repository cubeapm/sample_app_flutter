enum LogLevel { debug, info, warning, error }

/// The app's logger: writes to the console (`flutter logs`, `adb logcat`).
void log(String message, [LogLevel level = LogLevel.info]) {
  // ignore: avoid_print
  print('${level.name.toUpperCase()} $message');
}
