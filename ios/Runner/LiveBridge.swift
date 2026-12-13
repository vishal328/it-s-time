import Flutter
import UIKit

/// Channel "its_time/live": hands Flutter the commands queued by Live
/// Activity buttons (App Intents) and the itstime:// links that opened the
/// app. Native only says "something is waiting"; Flutter pulls it, so
/// nothing is lost while the engine is starting.
final class LiveBridge {
  static let shared = LiveBridge()

  private var channel: FlutterMethodChannel?
  private var pendingUrl: String?

  func attach(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "its_time/live", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "drainCommands":
        result(LiveCommands.drain())
      case "takeUrl":
        result(self?.pendingUrl)
        self?.pendingUrl = nil
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
    NotificationCenter.default.addObserver(
      forName: LiveCommands.didQueue, object: nil, queue: .main
    ) { [weak self] _ in
      self?.channel?.invokeMethod("commandsQueued", arguments: nil)
    }
  }

  /// Keeps an itstime:// link for Flutter. Returns false for other links.
  @discardableResult
  func open(_ url: URL) -> Bool {
    guard url.scheme == "itstime" else { return false }
    pendingUrl = url.absoluteString
    channel?.invokeMethod("urlWaiting", arguments: nil)
    return true
  }
}
