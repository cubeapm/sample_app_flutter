/// Where the app reaches the sample backend. The iOS simulator shares your
/// Mac's network, and on Android `make run-android` forwards the device's port
/// 8000 to your machine (adb reverse), so localhost works on both. On an iOS
/// device, use your Mac's address on the local network.
const backendUrl = 'http://localhost:8000';
