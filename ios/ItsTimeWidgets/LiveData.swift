import ActivityKit
import SwiftUI

/// One activity's data, read from the App Group (written by Flutter's
/// `LiveActivityService`, or by an App Intent). All words come from the
/// app, already translated.
struct LiveData {
  enum Kind: String {
    case nextAlarm, ringing, stopwatch, trip
  }

  let kind: Kind
  /// The activity's attributes id, for App Intents.
  let key: String
  private let read: (String) -> Any?

  init(_ attributes: LiveActivitiesAppAttributes) {
    let d = LiveShared.defaults
    read = { d?.object(forKey: attributes.prefixedKey($0)) }
    key = attributes.id.uuidString
    kind = Kind(rawValue: d?.string(forKey: attributes.prefixedKey("kind")) ?? "") ?? .trip
  }

  func text(_ k: String) -> String { read(k) as? String ?? "" }
  func number(_ k: String) -> Double { (read(k) as? NSNumber)?.doubleValue ?? 0 }
  func flag(_ k: String) -> Bool { (read(k) as? NSNumber)?.boolValue ?? false }

  // Common
  var header: String { text("header") }
  var appName: String { text("appName") }

  // Alarm (next / ringing)
  var alarmId: String { text("alarmId") }
  var label: String { text("label") }
  var timeShort: String { text("timeShort") }
  var timeFull: String { text("timeFull") }
  var repeatText: String { text("repeatText") }
  var alarmKindLabel: String { text("kindLabel") }
  var snoozeText: String { text("snoozeText") }
  var stopText: String { text("stopText") }
  var turnOffText: String { text("turnOffText") }

  // Stopwatch
  var running: Bool { flag("running") }
  var startDate: Date { Date(timeIntervalSince1970: number("startEpoch")) }
  var elapsedMs: Int { Int(number("elapsedMs")) }
  var lap: Int { Int(number("lap")) }
  var stopwatchTitle: String { text("stopwatchTitle") }
  var lapFormat: String { text("lapFormat") }
  var runningText: String { text("runningText") }
  var pausedText: String { text("pausedText") }
  var lapText: String { text("lapText") }
  var pauseText: String { text("pauseText") }
  var resumeText: String { text("resumeText") }

  /// "Stopwatch · Lap 4".
  var stopwatchLapLine: String {
    "\(stopwatchTitle) · \(lapFormat.replacingOccurrences(of: "{n}", with: "\(lap)"))"
  }

  /// Paused time: "01:24.37" (hundredths only while paused).
  var pausedTime: String {
    let cs = elapsedMs / 10
    let h = cs / 360_000, m = (cs / 6000) % 60, s = (cs / 100) % 60, c = cs % 100
    let rest = String(format: "%02d:%02d.%02d", m, s, c)
    return h > 0 ? "\(h):\(rest)" : rest
  }

  // Trip
  var placeName: String { text("placeName") }
  var distanceText: String { text("distanceText") }
  var etaText: String { text("etaText") }
  var progress: Double { min(max(number("progress"), 0), 1) }
  var ringsAwayText: String { text("ringsAwayText") }
  var tripSubtitle: String { text("subtitle") }
  var tripKindLabel: String { text("kindLabel") }
  var onText: String { text("onText") }
  var openMapText: String { text("openMapText") }
  var stopTrackingText: String { text("stopTrackingText") }

  var color: Color {
    switch kind {
    case .nextAlarm: return .itsSky
    case .ringing: return .itsPrimary
    case .stopwatch: return .itsOrange
    case .trip: return .itsGreen
    }
  }

  var icon: String {
    switch kind {
    case .nextAlarm, .ringing: return "alarm"
    case .stopwatch: return "timer"
    case .trip: return "pin"
    }
  }

  /// Tap on the activity (outside buttons).
  var url: URL {
    switch kind {
    case .trip: return URL(string: "itstime://location")!
    case .stopwatch: return URL(string: "itstime://stopwatch")!
    case .nextAlarm, .ringing: return URL(string: "itstime://alarms")!
    }
  }
}

extension Color {
  init(hex: UInt32, alpha: Double = 1) {
    self.init(
      .sRGB,
      red: Double((hex >> 16) & 0xFF) / 255,
      green: Double((hex >> 8) & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255,
      opacity: alpha
    )
  }

  static let itsSky = Color(hex: 0x38BDF8)
  static let itsPrimary = Color(hex: 0x2563EB)
  static let itsOrange = Color(hex: 0xFB923C)
  static let itsOrangeDeep = Color(hex: 0xF97316)
  static let itsGreen = Color(hex: 0x4ADE80)
  static let itsGreenDeep = Color(hex: 0x16A34A)
  static let itsGrey = Color(hex: 0x94A3B8)
  static let itsButtonDark = Color(hex: 0x1F2937)
  static let itsRed = Color(hex: 0xDC2626)

  /// Light / dark pair for the lock screen.
  static func scheme(_ light: UInt32, _ dark: UInt32, lightAlpha: Double = 1, darkAlpha: Double = 1) -> Color {
    Color(UIColor { t in
      t.userInterfaceStyle == .dark
        ? UIColor(Color(hex: dark, alpha: darkAlpha))
        : UIColor(Color(hex: light, alpha: lightAlpha))
    })
  }
}

/// Open Sans (bundled in the extension), SF if it is missing.
extension Font {
  static func open(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    let name: String
    switch weight {
    case .heavy, .black: name = "OpenSans-ExtraBold"
    case .bold: name = "OpenSans-Bold"
    case .semibold: name = "OpenSans-SemiBold"
    case .medium: name = "OpenSans-Medium"
    default: name = "OpenSans-Regular"
    }
    if UIFont(name: name, size: size) != nil {
      return .custom(name, fixedSize: size)
    }
    return .system(size: size, weight: weight)
  }
}

/// An icon from the asset catalog (the app's line icons, template images).
struct LineIcon: View {
  let name: String
  let size: CGFloat
  var color: Color = .white

  var body: some View {
    Image(name)
      .renderingMode(.template)
      .resizable()
      .scaledToFit()
      .frame(width: size, height: size)
      .foregroundColor(color)
  }
}
