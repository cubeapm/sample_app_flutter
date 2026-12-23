# Flutter Instrumentation

This is a sample app to demonstrate how to instrument a Flutter app with **New Relic**, sending the data to [CubeAPM](https://cubeapm.com). The same code runs on Android and iOS. It is a small shop, CubeShop, that talks to a bundled backend, plus a Scenarios screen that triggers each case mobile monitoring should show: slow and failed requests, handled errors, crashes, logs, and more.

The code is organized into multiple branches. The main branch has the app without any instrumentation. Other branches then build upon the main branch to add specific instrumentations as below:

| Branch                                                                    | Instrumentation | Code changes for instrumentation                                                              |
| ------------------------------------------------------------------------- | --------------- | --------------------------------------------------------------------------------------------- |
| [main](https://github.com/cubeapm/sample_app_flutter/tree/main)           | None            | -                                                                                             |
| [newrelic](https://github.com/cubeapm/sample_app_flutter/tree/newrelic)   | New Relic       | [main...newrelic](https://github.com/cubeapm/sample_app_flutter/compare/main...newrelic)      |

# Setup

You need:

- A Flutter development environment for Android, iOS, or both: see [Install Flutter](https://docs.flutter.dev/get-started/install). In short, Flutter 3.47 or later, JDK 17 or later and the Android SDK for Android, and a Mac with Xcode for iOS. `flutter doctor` tells you what is missing.
- [Docker](https://docs.docker.com/get-docker/) to run the backend.

Clone this repository and go to the project directory. Then run the following commands:

```shell
# Start the backend on port 8000
make backend

# Install Dart dependencies
make deps

# Android: start an emulator (or connect a device), then
make run-android

# iOS: builds, installs and launches on the simulator
make run-ios
```

`make run-android` builds a release build. It also runs `adb reverse tcp:8000 tcp:8000`, which lets the app reach the backend at `http://localhost:8000` on both emulators and USB devices. `make run-ios` builds a debug build, as Flutter has no release builds for the iOS simulator.

To develop with hot reload instead, run `flutter run`.

To use another iOS simulator, add `DEVICE="iPhone 16"` (any name from `xcrun simctl list devices available`) to the `make` commands.

Run `make help` to list all the commands.

## Running on an iOS device

The iOS simulator reaches the backend at `http://localhost:8000`. On a device, set `backendUrl` in [lib/config.dart](lib/config.dart) to your Mac's address on the local network, set up code signing for your team in Xcode (open `ios/Runner.xcworkspace`), and run `flutter run --release`.

# What is in the app

| Screen    | What it does                                                                     |
| --------- | -------------------------------------------------------------------------------- |
| Shop      | Lists products (`GET /products`). Tap one to open it (`GET /products/{id}`).     |
| Cart      | Checks out (`POST /checkout`). The backend then calls its own payments endpoint. |
| Account   | Signs in with any username.                                                      |
| Scenarios | Runs each scenario below.                                                        |

## Scenarios

Every scenario can be run from the Scenarios screen, with a deep link `cubeshop-flutter://scenario/<id>`, or from the command line:

```shell
make scenario-android S=http-server-error
# which runs
adb shell am start -a android.intent.action.VIEW -d "cubeshop-flutter://scenario/http-server-error" com.cubeapm.cubeshop.flutter

make scenario-ios S=http-server-error
# which runs (simulator only)
xcrun simctl spawn booted notifyutil -p com.cubeapm.cubeshop.flutter.scenario.http-server-error
```

On iOS, `make scenario-ios` posts a notification that the app listens for. Opening the deep link itself (`xcrun simctl openurl booted cubeshop-flutter://scenario/<id>`) also works, but iOS first asks "Open in CubeShop?" every time.

| Id                  | What happens                                                                                                                                             |
| ------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `http-success`      | `GET /products` returns 200.                                                                                                                             |
| `http-not-found`    | `GET /products/999` returns 404.                                                                                                                         |
| `http-server-error` | `GET /status/500` returns 500.                                                                                                                           |
| `http-slow`         | `GET /delay/3000` returns 200 after 3 seconds.                                                                                                           |
| `http-timeout`      | `GET /delay/15000`; the app gives up after 5 seconds.                                                                                                    |
| `http-unreachable`  | `GET https://unreachable.invalid/` fails to resolve the host.                                                                                            |
| `checkout-success`  | Buys Espresso Beans. The backend calls its payments endpoint, then returns 200.                                                                          |
| `checkout-failure`  | Buys the sold-out Limited Edition Mug. The backend returns 409 and the app handles it.                                                                   |
| `sign-in`           | Signs in as `demo-user`.                                                                                                                                 |
| `logs`              | Writes one log at each level: debug, info, warning, error.                                                                                               |
| `handled-exception` | Catches a `FormatException` from `int.parse`.                                                                                                            |
| `unhandled-error`   | Throws an uncaught Dart error. Flutter reports it and keeps the app running.                                                                             |
| `crash`             | Crashes the app in native code: an exception on the main thread on Android, `fatalError` on iOS.                                                         |
| `anr`               | Android only. Blocks the main thread for 30 seconds. Touch the screen during that time to get the ANR dialog, then choose Close app. `make anr` does all of this. |

An uncaught error in Dart code does not end a Flutter app, so there are two scenarios: `unhandled-error` for Dart, and `crash`, which goes through the app's native side ([MainActivity.kt](android/app/src/main/kotlin/com/cubeapm/cubeshop/flutter/MainActivity.kt), [AppDelegate.swift](ios/Runner/AppDelegate.swift)) to end the process the way a bug in a plugin's native code would.

# Backend

The [backend](backend/server.js) is a small Express app, started by `make backend` (`docker compose up`). Besides the shop API it has endpoints that return a chosen outcome, which the scenarios use:

| Endpoint             | Response                              |
| -------------------- | ------------------------------------- |
| `GET /status/{code}` | Responds with that status code.       |
| `GET /delay/{ms}`    | Responds with 200 after that many ms. |

To run it without Docker: `cd backend && npm install && npm start`.

# Project layout

```
lib/
  main.dart                     Tabs and deep link handling
  config.dart                   backendUrl
  api.dart                      HTTP client for the backend (dart:io HttpClient)
  shop.dart                     Signed-in user, cart, checkout
  scenarios.dart                The scenarios and what each one does
  host.dart                     Channel to the native side: deep links, crash, ANR
  log.dart                      The app's logger
  screens/                      Screens
android/                        Android project
  app/src/main/kotlin/.../MainActivity.kt   Deep links, native crash and ANR
ios/                            iOS project
  Runner/AppDelegate.swift      Runs scenarios from scripts, native crash
  Runner/SceneDelegate.swift    Deep links
backend/                        Express backend
```

# Contributing

Please feel free to raise PR for any enhancements - additional scenarios, library version updates, documentation updates, etc.
