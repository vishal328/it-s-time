// AN-02: the app's side of vibra/widgets on iPhone. Keeps the snapshot home_widgets.dart sends (and the
// avatars) in the App Group folder and asks WidgetKit to redraw the widgets (VibraWidgets/HomeWidgets).
import Flutter
import Foundation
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
  }

  private static func clear() {
    guard let folder = VibraShared.folder else { return }
    for name in (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
    where name.hasPrefix("w-") || name == snapshotFile {
      try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
    }
    WidgetCenter.shared.reloadAllTimelines()
  }
}
