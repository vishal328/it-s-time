import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  /// AN-04: the app was opened from a quick action.
  override func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    if let item = connectionOptions.shortcutItem { _ = AppShortcuts.perform(item) }
  }

  /// AN-04: a quick action while the app was in the background.
  override func windowScene(
    _ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem,
    completionHandler: @escaping (Bool) -> Void
  ) {
    completionHandler(AppShortcuts.perform(shortcutItem))
  }
}
