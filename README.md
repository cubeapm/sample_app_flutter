# New Relic Instrumentation

This branch contains code for New Relic instrumentation: the [New Relic Flutter agent](https://docs.newrelic.com/docs/mobile-monitoring/new-relic-mobile-flutter/monitor-your-flutter-application/) (`newrelic_mobile`) in the app, and the [New Relic Node.js agent](https://docs.newrelic.com/docs/apm/agents/nodejs-agent/getting-started/introduction-new-relic-nodejs/) in the backend, both sending data to CubeAPM. The Flutter agent wraps the New Relic Android and iOS agents, so the app reports both Dart and native data.

CubeAPM works with New Relic agents as described in [using CubeAPM with New Relic agents](https://docs.cubeapm.com/instrumentation#using-cubeapm-with-new-relic-agents).

## Configuration

1. In CubeAPM, open **Mobile > Settings > Apps** and click **Add App** twice: once for the Android build and once for the iOS build, as New Relic recommends. For each, enter a name (the service name the app's data is stored under, e.g. `CubeShop Android` and `CubeShop iOS`) and an environment, and paste a new CubeAPM license key. Each app needs a license key of its own.
2. Copy [.env.example](.env.example) to `.env` and set:
   - `NEW_RELIC_ANDROID_APP_TOKEN` and `NEW_RELIC_IOS_APP_TOKEN`: the license keys from step 1.
   - `NEW_RELIC_COLLECTOR_ADDRESS`: the domain name of your CubeAPM server, e.g. `cubeapm.example.com`. The agent sends data to `https://<address>:443`.
3. In [docker-compose.yml](docker-compose.yml), set `NEW_RELIC_HOST` to the same domain name, then run `make backend` again.
4. Install the new dependency with `make deps`.
5. Run `make run-android` or `make run-ios`.

[lib/main.dart](lib/main.dart) starts the agent with the token for the platform it runs on. `.env` is read when the app is built (`--dart-define-from-file=.env`, which the `make` targets add), so after changing it, rebuild the app. With `flutter run`, pass the flag yourself: `flutter run --dart-define-from-file=.env`.

On Android, the agent also needs its Gradle plugin, added in [android/build.gradle.kts](android/build.gradle.kts) and applied in [android/app/build.gradle.kts](android/app/build.gradle.kts). Keep the plugin's version the same as the Android agent that `newrelic_mobile` uses (see its [changelog](https://pub.dev/packages/newrelic_mobile/changelog)). On iOS, Flutter adds the agent through Swift Package Manager; there is nothing to set up.

For testing, **ngrok** can be used to obtain `NEW_RELIC_COLLECTOR_ADDRESS` with HTTPS support. Run `ngrok http 3130` to create a tunnel and use the domain name provided by ngrok for both `NEW_RELIC_COLLECTOR_ADDRESS` and `NEW_RELIC_HOST`.

## What gets sent

| Data               | How                                                                                                                                                                                              |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Network requests   | Automatic: the agent instruments `dart:io`'s `HttpClient`, which the `http` and `dio` packages use too. Failed requests (`http-timeout`, `http-unreachable`) are sent too.                       |
| Distributed traces | Automatic: the agent adds `traceparent` and `newrelic` headers to requests, so a checkout shows the app's request, the backend's `/checkout` and its call to `/payments/authorize` in one trace. |
| Handled errors     | `NewrelicMobile.instance.recordError()` in [shop.dart](lib/shop.dart) (failed checkout) and [scenarios.dart](lib/scenarios.dart), with attributes of their own and the Dart stack trace.          |
| Unhandled errors   | Automatic: `NewrelicMobile.instance.start()` runs the app in a zone that reports uncaught Dart errors (`unhandled-error` scenario). The app keeps running.                                       |
| Crashes            | Automatic: the native agents report crashes in native code (`crash` scenario). The report is sent when the app is launched again.                                                                |
| ANRs               | Automatic, Android only (`anr` scenario). The report is sent when the app is launched again.                                                                                                     |
| Logs               | `NewrelicMobile.instance.log()` in [log.dart](lib/log.dart), the app's logger. `logAttributes()` sends a log with attributes of its own (`logs` scenario).                                       |
| User id            | `NewrelicMobile.instance.setUserId()` on sign-in and sign-out. Changing the user starts a new session.                                                                                           |
| Custom events      | `NewrelicMobile.instance.recordCustomEvent('Purchase', ...)` after a successful checkout.                                                                                                        |
| Breadcrumbs        | `NewrelicMobile.instance.recordBreadcrumb('addToCart', ...)`. `NewRelicNavigationObserver` in [main.dart](lib/main.dart) also records one for each route pushed or popped.                       |
| Sessions           | Automatic. A session ends when the app goes to the background.                                                                                                                                   |

## Things to know

- The agent sends data once a minute, and when the app goes to the background. Send the app to the background (`make background-android` or `make background-ios`) and wait about a minute before closing it; closing it earlier loses the requests not sent yet.
- The agent can send every `print()` line as an info log (`printStatementAsEventsEnabled`, on by default). This app turns it off in [main.dart](lib/main.dart) and sends its logs from [log.dart](lib/log.dart) instead, so that each log keeps its level.
- An uncaught Dart error is not a crash: it is reported as a handled exception, and the app keeps running. Only a crash in native code ends the app and shows under crashes.
- Dart errors are named differently on the two platforms: Android reports the Dart error's type in the message, and iOS uses the whole message as the name.
- The license keys are built into the app, as New Relic's application tokens are. Use license keys for this app only.

## Troubleshooting

If the app does not show up in CubeAPM, check the agent's logs:

```shell
# Android
adb logcat -s newrelic
# iOS simulator
xcrun simctl spawn booted log stream --predicate 'eventMessage BEGINSWITH "NewRelic"'
```

For more detail, pass `logLevel: LogLevel.DEBUG` (from `package:newrelic_mobile/loglevel.dart`) to `Config()` in [lib/main.dart](lib/main.dart).

For the backend, uncomment `NEW_RELIC_LOG=stdout` in [docker-compose.yml](docker-compose.yml) and run `docker compose logs backend`.

---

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
