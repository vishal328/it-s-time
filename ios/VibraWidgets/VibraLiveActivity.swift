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
        DynamicIslandExpandedRegion(.leading) {
          Avatar(file: s.avatarFile, size: 44).padding(.leading, 4)
        }
        DynamicIslandExpandedRegion(.trailing) {
          if let ends = s.endsAt {
            Countdown(ends: ends, stale: context.isStale).font(.title3.weight(.bold)).frame(maxWidth: 96)
          } else {
            Pill(text: s.short)
          }
        }
        DynamicIslandExpandedRegion(.center) {
          HStack(spacing: 5) {
            if s.endsAt != nil { Flame() }
            HStack(spacing: 5) {
            if s.endsAt != nil { Flame() }
            Text(s.title).font(.headline).foregroundStyle(.white).lineLimit(1)
          }
          }
        }
        DynamicIslandExpandedRegion(.bottom) {
          Text(s.body).font(.subheadline).foregroundStyle(.white.opacity(0.75)).lineLimit(2)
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
    HStack(spacing: 14) {
      Avatar(file: state.avatarFile, size: 52)
      VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 5) {
          if state.endsAt != nil { Flame() }
          HStack(spacing: 5) {
          if state.endsAt != nil { Flame() }
          Text(state.title).font(.headline).foregroundStyle(.white).lineLimit(1)
        }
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
    .padding(16)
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
