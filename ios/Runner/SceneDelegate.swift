import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  // itstime:// links from Live Activities: cold start and while running.
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    if let url = connectionOptions.urlContexts.first?.url {
      LiveBridge.shared.open(url)
    }
    super.scene(scene, willConnectTo: session, options: connectionOptions)
  }

  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    if let url = URLContexts.first?.url {
      LiveBridge.shared.open(url)
    }
    super.scene(scene, openURLContexts: URLContexts)
  }
}
