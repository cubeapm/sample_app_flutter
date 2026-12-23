# Notes for coding agents

This file is for automated agents driving the sample app. See README.md for the full description.

## Run the app

```shell
make backend      # backend on localhost:8000; check with: curl localhost:8000/health
make deps         # flutter pub get
make run-android  # needs ANDROID_HOME, JDK 17+, a booted emulator or USB device (adb devices)
make run-ios      # macOS with Xcode; DEVICE="<simulator name>", default iPhone 17
```

`make run-android` builds a release build and `make run-ios` a debug build (Flutter has no release builds for the iOS simulator). Neither needs the `flutter run` tool to stay attached. If `xcodebuild` says it requires Xcode but the active developer directory is the Command Line Tools, prefix the commands with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.

## Run scenarios without the UI

```shell
make scenario-android S=<id>
make scenario-ios S=<id>
make anr          # Android only: runs the anr scenario and closes the app from the ANR dialog
```

Ids are listed in README.md (section Scenarios). On iOS, do not use `xcrun simctl openurl` from scripts: iOS asks "Open in CubeShop?" before every deep link.

The backend logs every request it receives (`docker compose logs backend`). On Android, the app's console output is also in `adb logcat -s flutter`. On the iOS simulator: `xcrun simctl spawn booted log stream --predicate 'process == "Runner"'`.

`crash` ends the process. Launch the app again: `adb shell am start -n com.cubeapm.cubeshop.flutter/.MainActivity` or `xcrun simctl launch "iPhone 17" com.cubeapm.cubeshop.flutter`. `unhandled-error` does not end it.

## Checks

```shell
dart format --output=none --set-exit-if-changed lib test && flutter analyze && flutter test
```

## UI automation

Controls have test ids (Android resource ids, iOS accessibility identifiers): `tab-products`, `tab-cart`, `tab-account`, `tab-scenarios`, `product-<id>`, `back`, `add-to-cart`, `checkout`, `checkout-status`, `username`, `sign-in`, `sign-out`, `scenario-<id>`, `deep-link-result`.
