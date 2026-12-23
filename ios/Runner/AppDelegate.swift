import Flutter
import UIKit

/// Hosts the Flutter app and does the two things Dart cannot do by itself (see
/// lib/host.dart): pass on requests to run a scenario, and crash the app natively.
@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  static let bundleId = "com.cubeapm.cubeshop.flutter"
  static let scheme = "cubeshop-flutter"

  /// The scenario ids in lib/scenarios.dart, except those that are Android only.
  static let scenarioIds = [
    "http-success", "http-not-found", "http-server-error", "http-slow", "http-timeout",
    "http-unreachable", "checkout-success", "checkout-failure", "sign-in", "logs",
    "handled-exception", "unhandled-error", "crash",
  ]

  private var channel: FlutterMethodChannel?
  /// The scenario the app was launched with, until Dart asks for it.
  var launchScenario: String?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "\(Self.bundleId)/host", binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "initialScenario":
        result(self?.launchScenario)
        self?.launchScenario = nil
      case "crash":
        result(nil)
        // Dispatched so the app crashes outside this handler.
        DispatchQueue.main.async { fatalError("Sample crash from the crash scenario") }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
    observeScenarioNotifications()
  }

  /// Runs a scenario in the running app.
  func runScenario(_ id: String) {
    channel?.invokeMethod("scenario", arguments: id)
  }

  /// The scenario id in cubeshop-flutter://scenario/<id>.
  static func scenarioId(in url: URL) -> String? {
    guard url.scheme == scheme, url.host == "scenario" else { return nil }
    return url.lastPathComponent
  }

  /// Lets scripts run scenarios on the simulator. Deep links make iOS ask "Open in
  /// CubeShop?" every time, so scripts post a Darwin notification instead:
  ///
  ///     xcrun simctl spawn booted notifyutil -p com.cubeapm.cubeshop.flutter.scenario.<id>
  ///
  /// (`make scenario-ios S=<id>` does this.)
  private func observeScenarioNotifications() {
    let center = CFNotificationCenterGetDarwinNotifyCenter()
    for id in Self.scenarioIds {
      CFNotificationCenterAddObserver(
        center, nil,
        { _, _, name, _, _ in
          guard let name = name?.rawValue as String? else { return }
          let id = String(name.dropFirst("\(AppDelegate.bundleId).scenario.".count))
          DispatchQueue.main.async {
            (UIApplication.shared.delegate as? AppDelegate)?.runScenario(id)
          }
        },
        "\(Self.bundleId).scenario.\(id)" as CFString, nil, .deliverImmediately)
    }
  }
}
