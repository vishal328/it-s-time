// AN-01: how a live moment looks on the lock screen and in the Dynamic Island. A streak shows the
// avatar, a flame, "12-day streak with Maya" and a countdown in the flame colour; a match shows the avatar and
// "It's a match: Maya". Tapping opens the chat (or the app on the match).
import ActivityKit
import SwiftUI
import WidgetKit

struct VibraLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: VibraLiveAttributes.self) { context in
      LockScreenView(state: context.state, stale: context.isStale)
        .activityBackgroundTint(VibraShared.night)
        .activitySystemActionForegroundColor(.white)
        .widgetURL(VibraShared.link(context.state.route))
    } dynamicIsland: { context in
      let s = context.state
      return DynamicIsland {
        // Expanded (long press on the pill): who and how long, a bar of the time left, and two big buttons.
        DynamicIslandExpandedRegion(.leading) {
          Avatar(file: s.avatarFile, size: 52).padding(.leading, 4).padding(.top, 2)
        }
        DynamicIslandExpandedRegion(.trailing) {
          if let ends = s.endsAt {
            VStack(alignment: .trailing, spacing: 1) {
              if let label = s.endsLabel {
                Text(label).font(.caption2.weight(.semibold)).foregroundStyle(.white.opacity(0.55))
              }
              Countdown(ends: ends, stale: context.isStale).font(.title3.weight(.heavy)).frame(maxWidth: 96)
            }
            .padding(.trailing, 4)
          } else {
            Pill(text: s.short).padding(.trailing, 4)
          }
        }
        DynamicIslandExpandedRegion(.center) {
          VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
              if s.endsAt != nil { Flame() }
              Text(s.title).font(.headline).foregroundStyle(.white).lineLimit(1)
            }
            Text(s.body).font(.caption).foregroundStyle(.white.opacity(0.65)).lineLimit(2)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(spacing: 10) {
            if let starts = s.startsAt, let ends = s.endsAt, !context.isStale {
              TimeLeftBar(starts: starts, ends: ends)
            }
            Actions(state: s)
          }
          .padding(.horizontal, 4)
          .padding(.top, 6)
        }
      } compactLeading: {
        if s.endsAt != nil {
          Flame()
        } else {
          Avatar(file: s.avatarFile, size: 22)
        }
      } compactTrailing: {
        if let ends = s.endsAt {
          Countdown(ends: ends, stale: context.isStale).frame(maxWidth: 56)
        } else {
          Text(s.short).font(.caption.weight(.bold)).foregroundStyle(VibraShared.pink)
        }
      } minimal: {
        if s.endsAt != nil { Flame() } else { Avatar(file: s.avatarFile, size: 22) }
      }
      .widgetURL(VibraShared.link(s.route))
      .keylineTint(VibraShared.primary)
    }
  }
}

private struct LockScreenView: View {
  let state: VibraLiveAttributes.ContentState
  let stale: Bool

  var body: some View {
    VStack(spacing: 12) {
      summary
      if let starts = state.startsAt, let ends = state.endsAt, !stale {
        TimeLeftBar(starts: starts, ends: ends)
      }
      Actions(state: state)
    }
    .padding(16)
  }

  private var summary: some View {
    HStack(spacing: 14) {
      Avatar(file: state.avatarFile, size: 52)
      VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 5) {
          if state.endsAt != nil { Flame() }
          Text(state.title).font(.headline).foregroundStyle(.white).lineLimit(1)
        }
        Text(state.body).font(.subheadline).foregroundStyle(.white.opacity(0.75)).lineLimit(2)
      }
      Spacer(minLength: 8)
      if let ends = state.endsAt {
        VStack(alignment: .trailing, spacing: 2) {
          if let label = state.endsLabel {
            Text(label).font(.caption2.weight(.semibold)).foregroundStyle(.white.opacity(0.6))
          }
          Countdown(ends: ends, stale: stale).font(.title2.weight(.heavy)).frame(maxWidth: 110, alignment: .trailing)
        }
      } else {
        Pill(text: state.short)
      }
    }
  }
}

/// The time left before the streak breaks: a bar in the flame colour that empties on its own.
private struct TimeLeftBar: View {
  let starts: Date
  let ends: Date

  var body: some View {
    ProgressView(timerInterval: min(starts, ends)...ends, countsDown: true) {
      EmptyView()
    } currentValueLabel: {
      EmptyView()
    }
    .progressViewStyle(.linear)
    .tint(VibraShared.flame)
    .padding(.horizontal, 14)
    .padding(.vertical, 12)
    .background(
      Capsule().fill(
        LinearGradient(
          colors: [Color.white.opacity(0.10), VibraShared.flame.opacity(0.18)],
          startPoint: .leading, endPoint: .trailing)))
  }
}

/// "Send a flame" (opens the chat, which sends one) and "Open chat"; nothing when the app gave no words.
private struct Actions: View {
  let state: VibraLiveAttributes.ContentState

  var body: some View {
    if let route = state.route, let send = state.sendLabel, let open = state.openLabel {
      HStack(spacing: 10) {
        Link(destination: VibraShared.link("\(route)?send=flame")) {
          HStack(spacing: 6) {
            Flame()
            Text(send).lineLimit(1)
          }
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.white)
          .frame(maxWidth: .infinity, minHeight: 46)
          .background(Capsule().fill(Color.white.opacity(0.16)))
        }
        Link(destination: VibraShared.link(route)) {
          Text(open)
            .lineLimit(1)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(Capsule().fill(VibraShared.gradient))
        }
      }
    }
  }
}

/// Counts down to [ends] on its own (no updates needed); 0:00 once it has passed.
private struct Countdown: View {
  let ends: Date
  let stale: Bool

  var body: some View {
    Group {
      if stale || ends <= Date() {
        Text("0:00")
      } else {
        Text(timerInterval: Date()...ends, countsDown: true)
      }
    }
    .monospacedDigit()
    .multilineTextAlignment(.trailing)
    .foregroundStyle(VibraShared.flame)
  }
}

private struct Flame: View {
  var body: some View {
    Image(systemName: "flame.fill").foregroundStyle(VibraShared.flame)
  }
}

private struct Pill: View {
  let text: String

  var body: some View {
    Text(text)
      .font(.caption.weight(.heavy))
      .foregroundStyle(.white)
      .padding(.horizontal, 10)
      .padding(.vertical, 5)
      .background(Capsule().fill(VibraShared.gradient))
  }
}

/// The avatar the app left in the App Group folder; the brand gradient while there is none.
struct Avatar: View {
  let file: String?
  let size: CGFloat

  var body: some View {
    Group {
      if let image = VibraShared.image(file) {
        Image(uiImage: image).resizable().scaledToFill()
      } else {
        VibraShared.gradient
      }
    }
    .frame(width: size, height: size)
    .clipShape(Circle())
  }
}
