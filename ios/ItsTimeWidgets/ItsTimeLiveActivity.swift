import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// Design "Dynamic Island states" and "Lock screen, Live Activity".
struct ItsTimeLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: LiveActivitiesAppAttributes.self) { context in
      LockScreenCard(data: LiveData(context.attributes))
        .activityBackgroundTint(Color.scheme(0xFFFFFF, 0x0F172A, lightAlpha: 0.82, darkAlpha: 0.72))
        .activitySystemActionForegroundColor(.itsPrimary)
        .widgetURL(LiveData(context.attributes).url)
    } dynamicIsland: { context in
      let data = LiveData(context.attributes)
      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          ExpandedLeading(data: data)
        }
        DynamicIslandExpandedRegion(.trailing) {
          ExpandedTrailing(data: data)
        }
        DynamicIslandExpandedRegion(.bottom) {
          ExpandedBottom(data: data)
        }
      } compactLeading: {
        LineIcon(name: data.icon, size: 18, color: data.color)
      } compactTrailing: {
        CompactTrailing(data: data)
      } minimal: {
        LineIcon(name: data.icon, size: 16, color: data.color)
      }
      .widgetURL(data.url)
      .keylineTint(data.color)
    }
  }
}

// MARK: - Compact

/// Value 15/800 in the activity colour; on the way: "1.2 km" 14/800 and a
/// ring 18.
struct CompactTrailing: View {
  let data: LiveData

  var body: some View {
    switch data.kind {
    case .trip:
      HStack(spacing: 6) {
        Text(data.distanceText)
          .font(.open(14, .heavy))
          .foregroundColor(data.color)
        ProgressRing(progress: data.progress, size: 18, line: 3, color: data.color)
      }
    case .stopwatch:
      StopwatchTime(data: data, size: 15, color: data.color, compact: true)
    case .nextAlarm, .ringing:
      Text(data.timeShort)
        .font(.open(15, .heavy))
        .monospacedDigit()
        .foregroundColor(data.color)
    }
  }
}

/// Ring: track white 20%, arc in [color], round cap, from 12 o'clock.
struct ProgressRing: View {
  let progress: Double
  let size: CGFloat
  let line: CGFloat
  let color: Color

  var body: some View {
    ZStack {
      Circle().stroke(Color.white.opacity(0.2), lineWidth: line)
      Circle()
        .trim(from: 0, to: progress)
        .stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .round))
        .rotationEffect(.degrees(-90))
    }
    .frame(width: size - line, height: size - line)
    .frame(width: size, height: size)
  }
}

/// Running: iOS ticks it (`Text(timerInterval:)`, seconds only). Paused:
/// the exact time with hundredths.
struct StopwatchTime: View {
  let data: LiveData
  let size: CGFloat
  let color: Color
  var compact = false

  var body: some View {
    Group {
      if data.running {
        Text(timerInterval: data.startDate...Date.distantFuture, countsDown: false)
          .multilineTextAlignment(compact ? .trailing : .leading)
          .frame(maxWidth: compact ? 56 : .infinity, alignment: compact ? .trailing : .leading)
      } else {
        Text(compact ? String(data.pausedTime.prefix(data.pausedTime.count - 3)) : data.pausedTime)
      }
    }
    .font(.open(size, .heavy))
    .monospacedDigit()
    .foregroundColor(color)
    .lineLimit(1)
  }
}

// MARK: - Expanded

/// Circle 44 with the icon, then two lines of text.
struct ExpandedLeading: View {
  let data: LiveData

  var body: some View {
    switch data.kind {
    case .stopwatch:
      VStack(alignment: .leading, spacing: 0) {
        Text(data.stopwatchLapLine)
          .font(.open(13))
          .foregroundColor(.itsGrey)
        StopwatchTime(data: data, size: 34, color: .itsOrange)
          .lineSpacing(0)
      }
      .padding(.leading, 6)
      .dynamicIsland(verticalPlacement: .belowIfTooWide)
    case .trip:
      HStack(spacing: 12) {
        ZStack {
          Circle().fill(Color.itsGreen.opacity(0.18))
          LineIcon(name: "pin", size: 22, color: .itsGreen)
        }
        .frame(width: 44, height: 44)
        VStack(alignment: .leading, spacing: 0) {
          Text(data.tripKindLabel).font(.open(13)).foregroundColor(.itsGrey)
          Text(data.placeName).font(.open(17, .heavy)).foregroundColor(.white)
        }
        .lineLimit(1)
      }
      .padding(.leading, 6)
      .dynamicIsland(verticalPlacement: .belowIfTooWide)
    case .ringing, .nextAlarm:
      HStack(spacing: 12) {
        ZStack {
          Circle().fill(Color.itsPrimary)
          LineIcon(name: "alarm", size: 24, color: .white)
        }
        .frame(width: 44, height: 44)
        VStack(alignment: .leading, spacing: 0) {
          Text(data.alarmKindLabel).font(.open(13)).foregroundColor(.itsGrey)
          Text(data.label).font(.open(18, .heavy)).foregroundColor(.white)
        }
        .lineLimit(1)
      }
      .padding(.leading, 6)
      .dynamicIsland(verticalPlacement: .belowIfTooWide)
    }
  }
}

struct ExpandedTrailing: View {
  let data: LiveData

  var body: some View {
    switch data.kind {
    case .stopwatch:
      HStack(spacing: 8) {
        IslandRoundButton(icon: "flag", background: .itsButtonDark, iconColor: .white,
                          intent: .lap, data: data)
        if data.running {
          IslandRoundButton(icon: "pause", background: .itsOrange, iconColor: .black,
                            intent: .pause, data: data)
        } else {
          IslandRoundButton(icon: "play", background: .itsOrange, iconColor: .black,
                            intent: .resume, data: data)
        }
      }
      .padding(.trailing, 6)
      .frame(maxHeight: .infinity)
    case .trip:
      VStack(alignment: .trailing, spacing: 0) {
        Text(data.distanceText).font(.open(22, .heavy)).foregroundColor(.itsGreen)
        if !data.etaText.isEmpty {
          Text(data.etaText).font(.open(12)).foregroundColor(.itsGrey)
        }
      }
      .lineLimit(1)
      .padding(.trailing, 6)
    case .ringing, .nextAlarm:
      Text(data.timeShort)
        .font(.open(30, .heavy))
        .monospacedDigit()
        .foregroundColor(.white)
        .padding(.trailing, 6)
    }
  }
}

struct ExpandedBottom: View {
  let data: LiveData

  var body: some View {
    switch data.kind {
    case .stopwatch:
      EmptyView()
    case .trip:
      VStack(alignment: .leading, spacing: 10) {
        TripBar(progress: data.progress)
        Text(data.ringsAwayText).font(.open(12)).foregroundColor(.itsGrey)
      }
      .padding(.horizontal, 6)
    case .ringing, .nextAlarm:
      HStack(spacing: 10) {
        IslandPillButton(icon: "snooze", title: data.snoozeText, background: .itsButtonDark,
                         intent: AlarmIntentKind.snooze, data: data)
        IslandPillButton(icon: "check", title: data.stopText, background: .itsPrimary,
                         intent: AlarmIntentKind.stop, data: data)
      }
      .padding(.horizontal, 6)
    }
  }
}

/// 6 tall, radius 3, track white 15%, fill green, 14 white knob.
struct TripBar: View {
  let progress: Double

  var body: some View {
    GeometryReader { g in
      let x = g.size.width * progress
      ZStack(alignment: .leading) {
        Capsule().fill(Color.white.opacity(0.15)).frame(height: 6)
        Capsule().fill(Color.itsGreen).frame(width: max(6, x), height: 6)
        Circle().fill(Color.white).frame(width: 14, height: 14)
          .offset(x: min(max(0, x - 7), g.size.width - 14))
      }
      .frame(maxHeight: .infinity)
    }
    .frame(height: 14)
  }
}

enum StopwatchIntentKind { case lap, pause, resume }
enum AlarmIntentKind: String {
  case stop = "alarm.stop"
  case snooze = "alarm.snooze"
  case skipToday = "alarm.skipToday"
}

/// 48 × 44, radius 22 (design), the icon 18.
struct IslandRoundButton: View {
  let icon: String
  let background: Color
  let iconColor: Color
  let intent: StopwatchIntentKind
  let data: LiveData

  var face: some View {
    LineIcon(name: icon, size: 18, color: iconColor)
      .frame(width: 48, height: 44)
      .background(background)
      .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
  }

  var body: some View {
    if #available(iOS 17.0, *) {
      switch intent {
      case .lap:
        Button(intent: StopwatchLapIntent(activity: data.key)) { face }.buttonStyle(.plain)
      case .pause:
        Button(intent: StopwatchPauseIntent(activity: data.key)) { face }.buttonStyle(.plain)
      case .resume:
        Button(intent: StopwatchResumeIntent(activity: data.key)) { face }.buttonStyle(.plain)
      }
    } else {
      Link(destination: data.url) { face }
    }
  }
}

/// Height 44, radius 22, icon 18 + 15/800 white.
struct IslandPillButton: View {
  let icon: String
  let title: String
  let background: Color
  let intent: AlarmIntentKind
  let data: LiveData

  var face: some View {
    HStack(spacing: 6) {
      LineIcon(name: icon, size: 18, color: .white)
      Text(title).font(.open(15, .heavy)).foregroundColor(.white).lineLimit(1)
    }
    .frame(maxWidth: .infinity)
    .frame(height: 44)
    .background(background)
    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
  }

  var body: some View {
    if #available(iOS 17.0, *) {
      Button(intent: AlarmCommandIntent(activity: data.key, alarmId: data.alarmId,
                                        command: intent.rawValue)) { face }
        .buttonStyle(.plain)
    } else {
      Link(destination: data.url) { face }
    }
  }
}
