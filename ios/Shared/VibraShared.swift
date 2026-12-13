// Shared by the app (Runner) and its widget extension (VibraWidgets): the Live Activity's data (AN-01)
// and the App Group folder where the app leaves pictures and data for the extension (AN-01, AN-02).
import Foundation
import SwiftUI
import UIKit

#if canImport(ActivityKit)
  import ActivityKit
#endif

enum VibraShared {
  /// The App Group both targets belong to (also in Runner.entitlements and VibraWidgets.entitlements).
  static let appGroup = "group.com.vibra.social"

  static var folder: URL? {
    FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
  }

  /// A file in the shared folder.
  static func file(_ name: String) -> URL? { folder?.appendingPathComponent(name) }

  static func image(_ name: String?) -> UIImage? {
    guard let name, let url = file(name), let data = try? Data(contentsOf: url) else { return nil }
    return UIImage(data: data)
  }

  /// A tap target in the app: vibra://app/<route> (go_router opens it); the app's start without one.
  static func link(_ route: String?) -> URL {
    URL(string: "vibra://app\(route ?? "/")") ?? URL(string: "vibra://app/")!
  }

  // Brand colours (lib/core/theme/app_colors.dart).
  static let primary = Color(red: 0x89 / 255, green: 0x5C / 255, blue: 0xF6 / 255)
  static let lilac = Color(red: 0xB5 / 255, green: 0x7B / 255, blue: 0xF7 / 255)
  static let pink = Color(red: 0xF4 / 255, green: 0x72 / 255, blue: 0xB6 / 255)
  static let flame = Color(red: 0xF9 / 255, green: 0x73 / 255, blue: 0x16 / 255)
  static let night = Color(red: 0x15 / 255, green: 0x11 / 255, blue: 0x2A / 255)
  static let gradient = LinearGradient(
    stops: [.init(color: primary, location: 0), .init(color: lilac, location: 0.55), .init(color: pink, location: 1)],
    startPoint: .topLeading, endPoint: .bottomTrailing)
}

#if canImport(ActivityKit)
  /// AN-01: a live moment (streak countdown or a match). Words come from the app in the person's language.
  @available(iOS 16.1, *)
  struct VibraLiveAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
      var title: String
      var body: String
      /// The few characters in the compact Dynamic Island.
      var short: String
      /// A countdown to this time (the streak breaks then).
      var endsAt: Date?
      var endsLabel: String?
      var route: String?
      /// A picture in the App Group folder (the person's avatar).
      var avatarFile: String?
      /// Where the time-left bar starts (full); it empties until [endsAt].
      var startsAt: Date?
      /// The expanded island's buttons (streak): "Send a flame" (opens the chat with ?send=flame, which
      /// sends one) and "Open chat".
      var sendLabel: String?
      var openLabel: String?
    }

    /// "streak" or "match".
    var kind: String
  }
#endif
