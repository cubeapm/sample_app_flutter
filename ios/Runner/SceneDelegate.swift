import Flutter
import UIKit

/// Receives the deep link cubeshop-flutter://scenario/<id> and hands it to AppDelegate.
class SceneDelegate: FlutterSceneDelegate {
  private var app: AppDelegate? { UIApplication.shared.delegate as? AppDelegate }

  // The app was launched with the link.
  override func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    if let url = connectionOptions.urlContexts.first?.url {
      app?.launchScenario = AppDelegate.scenarioId(in: url)
    }
  }

  // The link was opened while the app is running.
  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    super.scene(scene, openURLContexts: URLContexts)
    if let url = URLContexts.first?.url, let id = AppDelegate.scenarioId(in: url) {
      app?.runScenario(id)
    }
  }
}
