import AppIntents
import SwiftUI
import WidgetKit

/// Design "Lock screen, Live Activity": padding 14 16, gap 10. The system
/// draws the frame (radius, blur) and the tint set on the configuration.
struct LockScreenCard: View {
  let data: LiveData

  private let muted = Color.scheme(0x475569, 0x94A3B8)
  private let strong = Color.scheme(0x0F172A, 0xFFFFFF)

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      header
      switch data.kind {
      case .trip: trip
      case .stopwatch: stopwatch
      case .nextAlarm, .ringing: alarm
      }
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 14)
  }

  /// Logo 20 (circle, on white), "It's Time · Location alarm" 13/700, "On".
  private var header: some View {
    HStack(spacing: 8) {
      Image("AppLogo")
        .resizable()
        .scaledToFit()
        .frame(width: 20, height: 20)
        .background(Color.white)
        .clipShape(Circle())
      Text(data.header)
        .font(.open(13, .bold))
        .foregroundColor(muted)
        .lineLimit(1)
      Spacer(minLength: 8)
      if data.kind == .trip {
        Text(data.onText)
          .font(.open(13, .heavy))
          .foregroundColor(.itsGreenDeep)
      }
    }
  }

  /// Title 18/800 over a muted line; the value 30/800 on the right.
  private func mainRow<Value: View>(
    title: String, subtitle: String, @ViewBuilder value: () -> Value
  ) -> some View {
    HStack(alignment: .bottom) {
      VStack(alignment: .leading, spacing: 0) {
        Text(title).font(.open(18, .heavy)).foregroundColor(strong)
        if !subtitle.isEmpty {
          Text(subtitle).font(.open(13)).foregroundColor(muted)
        }
      }
      .lineLimit(1)
      Spacer(minLength: 8)
      value()
    }
  }

  // MARK: On the way

  private var trip: some View {
    VStack(alignment: .leading, spacing: 10) {
      mainRow(title: data.placeName, subtitle: data.tripSubtitle) {
        Text(data.distanceText)
          .font(.open(30, .heavy))
          .foregroundColor(.itsPrimary)
          .lineLimit(1)
      }
      LockBar(progress: data.progress)
      HStack(spacing: 8) {
        Link(destination: URL(string: "itstime://location/\(data.text("alarmId"))")!) {
          LockButtonFace(title: data.openMapText, style: .plain)
        }
        if #available(iOS 17.0, *) {
          Button(intent: StopTrackingIntent(activity: data.key, alarmId: data.text("alarmId"))) {
            LockButtonFace(title: data.stopTrackingText, style: .danger)
          }
          .buttonStyle(.plain)
        } else {
          Link(destination: data.url) {
            LockButtonFace(title: data.stopTrackingText, style: .danger)
          }
        }
      }
    }
  }

  // MARK: Stopwatch

  private var stopwatch: some View {
    VStack(alignment: .leading, spacing: 10) {
      mainRow(title: data.running ? data.runningText : data.pausedText, subtitle: "") {
        StopwatchTime(data: data, size: 30, color: .itsOrangeDeep, compact: false)
          .multilineTextAlignment(.trailing)
          .frame(maxWidth: 170, alignment: .trailing)
      }
      if #available(iOS 17.0, *) {
        HStack(spacing: 8) {
          Button(intent: StopwatchLapIntent(activity: data.key)) {
            LockButtonFace(title: data.lapText, style: .plain)
          }
          .buttonStyle(.plain)
          .disabled(!data.running)
          if data.running {
            Button(intent: StopwatchPauseIntent(activity: data.key)) {
              LockButtonFace(title: data.pauseText, style: .primary)
            }
            .buttonStyle(.plain)
          } else {
            Button(intent: StopwatchResumeIntent(activity: data.key)) {
              LockButtonFace(title: data.resumeText, style: .primary)
            }
            .buttonStyle(.plain)
          }
        }
      }
    }
  }

  // MARK: Alarm

  private var alarm: some View {
    VStack(alignment: .leading, spacing: 10) {
      mainRow(title: data.label, subtitle: data.repeatText) {
        Text(data.timeFull)
          .font(.open(30, .heavy))
          .monospacedDigit()
          .foregroundColor(.itsPrimary)
          .lineLimit(1)
      }
      if #available(iOS 17.0, *) {
        if data.kind == .ringing {
          HStack(spacing: 8) {
            Button(intent: AlarmCommandIntent(activity: data.key, alarmId: data.alarmId,
                                              command: AlarmIntentKind.snooze.rawValue)) {
              LockButtonFace(title: data.snoozeText, style: .plain)
            }
            .buttonStyle(.plain)
            Button(intent: AlarmCommandIntent(activity: data.key, alarmId: data.alarmId,
                                              command: AlarmIntentKind.stop.rawValue)) {
              LockButtonFace(title: data.stopText, style: .primary)
            }
            .buttonStyle(.plain)
          }
        } else {
          Button(intent: AlarmCommandIntent(activity: data.key, alarmId: data.alarmId,
                                            command: AlarmIntentKind.skipToday.rawValue)) {
            LockButtonFace(title: data.turnOffText, style: .plain)
          }
          .buttonStyle(.plain)
        }
      }
    }
  }
}

/// 6 tall, radius 3: track light #E2E8F0 / dark white 15%, fill primary.
struct LockBar: View {
  let progress: Double

  var body: some View {
    GeometryReader { g in
      ZStack(alignment: .leading) {
        Capsule().fill(Color.scheme(0xE2E8F0, 0xFFFFFF, darkAlpha: 0.15))
        Capsule().fill(Color.itsPrimary).frame(width: max(6, g.size.width * progress))
      }
    }
    .frame(height: 6)
  }
}

/// Flex, height 38, radius 12, 14/800.
struct LockButtonFace: View {
  enum Style { case plain, primary, danger }

  let title: String
  let style: Style

  var body: some View {
    Text(title)
      .font(.open(14, .heavy))
      .lineLimit(1)
      .foregroundColor(foreground)
      .frame(maxWidth: .infinity)
      .frame(height: 38)
      .background(background)
      .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
  }

  private var foreground: Color {
    switch style {
    case .plain: return .scheme(0x0F172A, 0xFFFFFF)
    case .primary, .danger: return .white
    }
  }

  private var background: Color {
    switch style {
    case .plain: return .scheme(0xEEF2F7, 0xFFFFFF, darkAlpha: 0.12)
    case .primary: return .itsPrimary
    case .danger: return .itsRed
    }
  }
}
