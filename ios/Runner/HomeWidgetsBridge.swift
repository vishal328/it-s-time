// AN-02: the app's side of vibra/widgets on iPhone. Keeps the snapshot home_widgets.dart sends (and the
// avatars) in the App Group folder and asks WidgetKit to redraw the widgets (VibraWidgets/HomeWidgets).
import Flutter
import Foundation
import UIKit
import WidgetKit

enum HomeWidgetsBridge {
  static let snapshotFile = "widgets.json"

  static func register(_ messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "vibra/widgets", binaryMessenger: messenger).setMethodCallHandler { call, result in
      let args = call.arguments as? [String: Any] ?? [:]
      DispatchQueue.global(qos: .utility).async {
        switch call.method {
        case "update": update(args)
        case "clear": clear()
        default: break
        }
        DispatchQueue.main.async { result(nil) }
      }
    }
  }

  private static func update(_ args: [String: Any]) {
    guard let folder = VibraShared.folder else { return }
    let avatars = args["avatars"] as? [String: FlutterStandardTypedData] ?? [:]
    for (id, bytes) in avatars {
      try? bytes.data.write(to: folder.appendingPathComponent("w-\(id).png"), options: .atomic)
    }
    // Pictures of people no longer shown go.
    let keep = Set(avatars.keys.map { "w-\($0).png" })
    for name in (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
    where name.hasPrefix("w-") && !keep.contains(name) {
      try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
    }
    var snapshot = args
    snapshot.removeValue(forKey: "avatars")
    if let data = try? JSONSerialization.data(withJSONObject: snapshot) {
      try? data.write(to: folder.appendingPathComponent(snapshotFile), options: .atomic)
    }
    WidgetCenter.shared.reloadAllTimelines()
    AppShortcuts.update(snapshot["shortcuts"] as? [[String: Any]] ?? [])
  }

  private static func clear() {
    guard let folder = VibraShared.folder else { return }
    for name in (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
    where name.hasPrefix("w-") || name == snapshotFile {
      try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
    }
    WidgetCenter.shared.reloadAllTimelines()
    AppShortcuts.update([])
  }
}

/// AN-04: Home Screen quick actions (long-press the icon): Vibe Match, New post and the two most recent
/// chats, in the person's language. A tap opens vibra://app/<route>, which the app routes.
enum AppShortcuts {
  static func update(_ items: [[String: Any]]) {
    let shortcuts = items.compactMap { s -> UIApplicationShortcutItem? in
      guard let id = s["id"] as? String, let label = s["label"] as? String, let route = s["route"] as? String
      else { return nil }
      let symbol: String
      switch s["icon"] as? String {
      case "match": symbol = "sparkles"
      case "post": symbol = "plus"
      default: symbol = "bubble.left.fill"
      }
      return UIApplicationShortcutItem(
        type: "com.vibra.social.\(id)", localizedTitle: label, localizedSubtitle: nil,
        icon: UIApplicationShortcutIcon(systemImageName: symbol), userInfo: ["route": route as NSString])
    }
    DispatchQueue.main.async { UIApplication.shared.shortcutItems = shortcuts }
  }

  /// Opens a quick action's screen through the app's own link (once Flutter is up).
  static func perform(_ item: UIApplicationShortcutItem) -> Bool {
    guard let route = item.userInfo?["route"] as? String else { return false }
    let link = VibraShared.link(route)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { UIApplication.shared.open(link) }
    return true
  }
}
