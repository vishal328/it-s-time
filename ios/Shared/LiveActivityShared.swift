// Shared by the Runner app and the ItsTimeWidgets extension (both targets
// compile this file).
//
// The `live_activities` Flutter plugin starts, updates and ends the Live
// Activities. Their data rides in the App Group's UserDefaults under
// "<attributes id>_<key>"; the ContentState only carries a changing
// `updateId` so ActivityKit redraws.
//
// Buttons inside an activity are App Intents (iOS 17+). They run in the
// app's process, possibly with no Flutter engine running, so they:
//   1. change the activity's data and redraw it right away,
//   2. queue a command in the App Group ("live_commands") with its time,
//   3. post `LiveCommands.didQueue`; the app forwards that to Flutter,
//      which applies the queue (also on every launch and resume).

import Foundation

#if canImport(ActivityKit)
import ActivityKit
#endif
#if canImport(AppIntents)
import AppIntents
#endif

enum LiveShared {
  static let appGroup = "group.com.its.time"
  static let commandsKey = "live_commands"

  static var defaults: UserDefaults? { UserDefaults(suiteName: appGroup) }
}

/// Must match the plugin's struct name and shape exactly: ActivityKit finds
/// activities by this type's name.
@available(iOS 16.1, *)
struct LiveActivitiesAppAttributes: ActivityAttributes, Identifiable {
  public typealias LiveDeliveryData = ContentState

  public struct ContentState: Codable, Hashable {
    var appGroupId: String?
    var updateId: Double?
  }

  var id = UUID()
}

@available(iOS 16.1, *)
extension LiveActivitiesAppAttributes {
  func prefixedKey(_ key: String) -> String { "\(id)_\(key)" }
}

/// Commands queued for Flutter, and the activity changes they make.
enum LiveCommands {
  static let didQueue = Notification.Name("ItsTimeLiveCommandQueued")

  /// Appends {"type", "id", "at"} to the queue.
  static func queue(_ type: String, id: String, at: Date = Date()) {
    guard let d = LiveShared.defaults else { return }
    var list = d.array(forKey: LiveShared.commandsKey) as? [[String: Any]] ?? []
    list.append(["type": type, "id": id, "at": at.timeIntervalSince1970])
    d.set(list, forKey: LiveShared.commandsKey)
    NotificationCenter.default.post(name: didQueue, object: nil)
  }

  /// Returns and clears the queue.
  static func drain() -> [[String: Any]] {
    guard let d = LiveShared.defaults else { return [] }
    let list = d.array(forKey: LiveShared.commandsKey) as? [[String: Any]] ?? []
    d.removeObject(forKey: LiveShared.commandsKey)
    return list
  }

  #if canImport(ActivityKit)
  @available(iOS 16.2, *)
  static func activity(_ key: String) -> Activity<LiveActivitiesAppAttributes>? {
    Activity<LiveActivitiesAppAttributes>.activities.first {
      $0.attributes.id.uuidString == key
    }
  }

  @available(iOS 16.2, *)
  static func redraw(_ activity: Activity<LiveActivitiesAppAttributes>) async {
    let state = LiveActivitiesAppAttributes.ContentState(
      appGroupId: LiveShared.appGroup,
      updateId: Date().timeIntervalSince1970
    )
    await activity.update(ActivityContent(state: state, staleDate: nil))
  }

  @available(iOS 16.2, *)
  static func end(_ key: String) async {
    guard let a = activity(key) else { return }
    await a.end(nil, dismissalPolicy: .immediate)
  }

  /// Stopwatch Lap / Pause / Resume, the same way the app does them.
  @available(iOS 16.2, *)
  static func stopwatch(_ type: String, key: String) async {
    let now = Date()
    guard let a = activity(key), let d = LiveShared.defaults else {
      queue(type, id: "", at: now)
      return
    }
    let k = a.attributes
    let running = d.bool(forKey: k.prefixedKey("running"))
    let start = d.double(forKey: k.prefixedKey("startEpoch"))
    switch type {
    case "stopwatch.lap" where running:
      d.set(d.integer(forKey: k.prefixedKey("lap")) + 1, forKey: k.prefixedKey("lap"))
    case "stopwatch.pause" where running:
      let ms = Int((now.timeIntervalSince1970 - start) * 1000)
      d.set(false, forKey: k.prefixedKey("running"))
      d.set(ms, forKey: k.prefixedKey("elapsedMs"))
    case "stopwatch.resume" where !running:
      let ms = Double(d.integer(forKey: k.prefixedKey("elapsedMs")))
      d.set(true, forKey: k.prefixedKey("running"))
      d.set(now.timeIntervalSince1970 - ms / 1000, forKey: k.prefixedKey("startEpoch"))
    default:
      return
    }
    queue(type, id: "", at: now)
    await redraw(a)
  }
  #endif
}

#if canImport(AppIntents) && canImport(ActivityKit)

@available(iOS 17.0, *)
struct StopwatchLapIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Lap"
  static var isDiscoverable = false

  @Parameter(title: "Activity") var activity: String

  init() {}
  init(activity: String) { self.activity = activity }

  func perform() async throws -> some IntentResult {
    await LiveCommands.stopwatch("stopwatch.lap", key: activity)
    return .result()
  }
}

@available(iOS 17.0, *)
struct StopwatchPauseIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Pause"
  static var isDiscoverable = false

  @Parameter(title: "Activity") var activity: String

  init() {}
  init(activity: String) { self.activity = activity }

  func perform() async throws -> some IntentResult {
    await LiveCommands.stopwatch("stopwatch.pause", key: activity)
    return .result()
  }
}

@available(iOS 17.0, *)
struct StopwatchResumeIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Resume"
  static var isDiscoverable = false

  @Parameter(title: "Activity") var activity: String

  init() {}
  init(activity: String) { self.activity = activity }

  func perform() async throws -> some IntentResult {
    await LiveCommands.stopwatch("stopwatch.resume", key: activity)
    return .result()
  }
}

/// Switches the location alarm off; the activity ends at once.
@available(iOS 17.0, *)
struct StopTrackingIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Stop tracking"
  static var isDiscoverable = false

  @Parameter(title: "Activity") var activity: String
  @Parameter(title: "Location alarm") var alarmId: String

  init() {}
  init(activity: String, alarmId: String) {
    self.activity = activity
    self.alarmId = alarmId
  }

  func perform() async throws -> some IntentResult {
    LiveCommands.queue("location.stop", id: alarmId)
    await LiveCommands.end(activity)
    return .result()
  }
}

/// Alarm Stop / Snooze / Turn off for today: queued for the app, which
/// owns the alarm schedule; the activity ends at once.
@available(iOS 17.0, *)
struct AlarmCommandIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Alarm"
  static var isDiscoverable = false

  @Parameter(title: "Activity") var activity: String
  @Parameter(title: "Alarm") var alarmId: String
  /// "alarm.stop", "alarm.snooze" or "alarm.skipToday".
  @Parameter(title: "Command") var command: String

  init() {}
  init(activity: String, alarmId: String, command: String) {
    self.activity = activity
    self.alarmId = alarmId
    self.command = command
  }

  func perform() async throws -> some IntentResult {
    LiveCommands.queue(command, id: alarmId)
    await LiveCommands.end(activity)
    return .result()
  }
}

#endif
