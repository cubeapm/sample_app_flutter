import 'package:newrelic_mobile/loglevel.dart' as nr;
import 'package:newrelic_mobile/newrelic_mobile.dart';

enum LogLevel { debug, info, warning, error }

/// The app's logger: writes to the console (`flutter logs`, `adb logcat`) and
/// sends the log to New Relic with its level.
void log(String message, [LogLevel level = LogLevel.info]) {
  // ignore: avoid_print
  print('${level.name.toUpperCase()} $message');
  NewrelicMobile.instance.log(switch (level) {
    LogLevel.debug => nr.LogLevel.DEBUG,
    LogLevel.info => nr.LogLevel.INFO,
    LogLevel.warning => nr.LogLevel.WARN,
    LogLevel.error => nr.LogLevel.ERROR,
  }, message);
}
