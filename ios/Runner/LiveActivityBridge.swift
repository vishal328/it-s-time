// AN-01: the app's side of vibra/live on iPhone. Starts, updates and ends Live Activities (Dynamic
// Island and lock screen) for what live_activities.dart decides; the extension VibraWidgets draws them.
import Flutter
import Foundation

#if canImport(ActivityKit)
  import ActivityKit
#endif

enum LiveActivityBridge {
  static func register(_ messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "vibra/live", binaryMessenger: messenger).setMethodCallHandler { call, result in
      guard let args = call.arguments as? [String: Any], let kind = args["kind"] as? String else {
        return result(FlutterMethodNotImplemented)
      }
      guard #available(iOS 16.2, *) else { return result(nil) }
      Task {
        switch call.method {
        case "show": await show(kind: kind, args: args)
        case "end": await end(kind: kind)
        default: break
        }
        DispatchQueue.main.async { result(nil) }
      }
    }
  }

  @available(iOS 16.2, *)
  private static func current(_ kind: String) -> Activity<VibraLiveAttributes>? {
    Activity<VibraLiveAttributes>.activities.first { $0.attributes.kind == kind }
  }

  @available(iOS 16.2, *)
  private static func show(kind: String, args: [String: Any]) async {
    guard ActivityAuthorizationInfo().areActivitiesEnabled else {
      NSLog("vibra/live: Live Activities are turned off for Vibra (Settings > Vibra)")
      return
    }
    var avatarFile: String?
    if let bytes = args["avatar"] as? FlutterStandardTypedData, let url = VibraShared.file("live-\(kind).png") {
      if (try? bytes.data.write(to: url, options: .atomic)) != nil { avatarFile = url.lastPathComponent }
    }
    func date(_ key: String) -> Date? {
      (args[key] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }
    }
    let endsAt = date("endsAt")
    let state = VibraLiveAttributes.ContentState(
      title: args["title"] as? String ?? "",
      body: args["body"] as? String ?? "",
      short: args["short"] as? String ?? "",
      endsAt: endsAt,
      endsLabel: args["endsLabel"] as? String,
      route: args["route"] as? String,
      avatarFile: avatarFile,
      startsAt: date("startsAt"),
      sendLabel: args["sendLabel"] as? String,
      openLabel: args["openLabel"] as? String)
    // A match stays for 30 minutes at most; a streak until its countdown ends.
    let stale = endsAt ?? Date().addingTimeInterval(30 * 60)
    let content = ActivityContent(state: state, staleDate: stale)
    if let activity = current(kind) {
      await activity.update(content)
    } else {
      // Only allowed while the app is on screen (live_activities.dart starts it then); say why if refused.
      do {
        _ = try Activity.request(attributes: VibraLiveAttributes(kind: kind), content: content, pushType: nil)
      } catch {
        NSLog("vibra/live: Live Activity '\(kind)' was not started: \(error)")
      }
    }
  }

  @available(iOS 16.2, *)
  private static func end(kind: String) async {
    for activity in Activity<VibraLiveAttributes>.activities where activity.attributes.kind == kind {
      await activity.end(nil, dismissalPolicy: .immediate)
    }
  }
}
