/// Where the app reaches the sample backend. The iOS simulator shares your
/// Mac's network, and on Android `make run-android` forwards the device's port
/// 8000 to your machine (adb reverse), so localhost works on both. On an iOS
/// device, use your Mac's address on the local network.
const backendUrl = 'http://localhost:8000';

// New Relic settings, from .env (see .env.example). `make run-android` and
// `make run-ios` pass that file to the build with --dart-define-from-file.
const newRelicAndroidAppToken = String.fromEnvironment('NEW_RELIC_ANDROID_APP_TOKEN');
const newRelicIosAppToken = String.fromEnvironment('NEW_RELIC_IOS_APP_TOKEN');
const newRelicCollectorAddress = String.fromEnvironment('NEW_RELIC_COLLECTOR_ADDRESS');
