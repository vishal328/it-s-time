// AN-02: Vibra's home-screen widgets. Today's picks (up to five people who share your tags; each opens
// their profile) and Chats (unread first, with streaks; names and counts only). They draw the snapshot
// the app leaves in the App Group folder (HomeWidgetsBridge) and redraw when the app sends a new one.
import SwiftUI
import WidgetKit

struct WidgetSnapshot: Decodable {
  struct Pick: Decodable {
    let id: String
    let name: String
    let online: Bool
    let route: String
  }

  struct Chat: Decodable {
    let id: String
    let name: String
    let unread: Int
    let streak: Int
    let atRisk: Bool
    let route: String
  }

  let picks: [Pick]
  let chats: [Chat]
  let unreadChats: Int
  let chatOn: Bool
  let strings: [String: String]

  static func load() -> WidgetSnapshot? {
    guard let url = VibraShared.file("widgets.json"), let data = try? Data(contentsOf: url) else { return nil }
    return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
  }

  func text(_ key: String, _ fallback: String) -> String { strings[key] ?? fallback }
}

struct SnapshotEntry: TimelineEntry {
  let date: Date
  let snapshot: WidgetSnapshot?
}

/// No schedule: the app reloads the widgets when their data changes.
struct SnapshotProvider: TimelineProvider {
  func placeholder(in context: Context) -> SnapshotEntry { SnapshotEntry(date: Date(), snapshot: nil) }

  func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
    completion(SnapshotEntry(date: Date(), snapshot: WidgetSnapshot.load()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
    completion(Timeline(entries: [SnapshotEntry(date: Date(), snapshot: WidgetSnapshot.load())], policy: .never))
  }
}


extension View {
  /// iOS 17 draws the widget's background itself; older versions take it as a plain background.
  @ViewBuilder func widgetCard() -> some View {
    if #available(iOSApplicationExtension 17.0, *) {
      containerBackground(for: .widget) { Color(UIColor.systemBackground) }
    } else {
      padding().background(Color(UIColor.systemBackground))
    }
  }
}

private struct Header: View {
  let title: String
  var trailing: String? = nil

  var body: some View {
    HStack(spacing: 6) {
      Text(title).font(.headline).foregroundStyle(.primary).lineLimit(1)
      Spacer(minLength: 4)
      if let trailing {
        Text(trailing)
          .font(.caption.weight(.bold))
          .foregroundStyle(VibraShared.primary)
          .padding(.horizontal, 8)
          .padding(.vertical, 3)
          .background(Capsule().fill(VibraShared.primary.opacity(0.12)))
      }
    }
  }
}

private struct Face: View {
  let id: String
  let size: CGFloat
  var online = false

  var body: some View {
    Avatar(file: "w-\(id).png", size: size)
      .overlay(alignment: .bottomTrailing) {
        if online {
          Circle().fill(Color.green).frame(width: size * 0.26, height: size * 0.26)
            .overlay(Circle().stroke(Color(UIColor.systemBackground), lineWidth: 2))
        }
      }
  }
}

// MARK: - Today's picks

struct PicksWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "PicksWidget", provider: SnapshotProvider()) { entry in
      PicksView(entry: entry)
    }
    .configurationDisplayName(NSLocalizedString("picks.name", comment: "Widget gallery name"))
    .description(NSLocalizedString("picks.description", comment: "Widget gallery description"))
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}

struct PicksView: View {
  let entry: SnapshotEntry
  @Environment(\.widgetFamily) private var family

  var body: some View {
    let s = entry.snapshot
    let picks = s?.picks ?? []
    VStack(alignment: .leading, spacing: 10) {
      Header(title: s?.text("picksTitle", NSLocalizedString("picks.name", comment: "")) ?? NSLocalizedString("picks.name", comment: ""))
      if picks.isEmpty {
        Spacer(minLength: 0)
        Text(s?.text("picksEmpty", NSLocalizedString("picks.description", comment: "")) ?? NSLocalizedString("picks.description", comment: ""))
          .font(.subheadline).foregroundStyle(.secondary)
        Spacer(minLength: 0)
      } else if family == .systemSmall {
        // Small: the first pick large, the others as a row of faces (one tap target: Discover).
        Spacer(minLength: 0)
        HStack(spacing: -8) {
          ForEach(picks.prefix(4), id: \.id) { p in
            Face(id: p.id, size: 38).overlay(Circle().stroke(Color(UIColor.systemBackground), lineWidth: 2))
          }
        }
        Text(picks.map(\.name).prefix(2).joined(separator: ", "))
          .font(.footnote.weight(.semibold)).lineLimit(2)
      } else {
        Spacer(minLength: 0)
        HStack(alignment: .top, spacing: 0) {
          ForEach(picks.prefix(5), id: \.id) { p in
            Link(destination: VibraShared.link(p.route)) {
              VStack(spacing: 6) {
                Face(id: p.id, size: 48, online: p.online)
                Text(p.name).font(.caption.weight(.bold)).lineLimit(1)
              }
              .frame(maxWidth: .infinity)
            }
          }
        }
        Spacer(minLength: 0)
      }
    }
    .widgetURL(VibraShared.link("/"))
    .widgetCard()
  }
}

// MARK: - Chats

struct ChatsWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "ChatsWidget", provider: SnapshotProvider()) { entry in
      ChatsView(entry: entry)
    }
    .configurationDisplayName(NSLocalizedString("chats.name", comment: "Widget gallery name"))
    .description(NSLocalizedString("chats.description", comment: "Widget gallery description"))
    .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
  }
}

struct ChatsView: View {
  let entry: SnapshotEntry
  @Environment(\.widgetFamily) private var family

  var body: some View {
    let s = entry.snapshot
    let chats = s?.chats ?? []
    let unread = s?.unreadChats ?? 0
    let rows = family == .systemSmall ? 1 : family == .systemMedium ? 2 : 3
    VStack(alignment: .leading, spacing: 10) {
      Header(
        title: s?.text("chatsTitle", NSLocalizedString("chats.name", comment: "")) ?? NSLocalizedString("chats.name", comment: ""),
        trailing: unread > 0 && family != .systemSmall ? s?.text("unread", "\(unread)") : nil)
      if chats.isEmpty || s?.chatOn == false {
        Spacer(minLength: 0)
        Text(s?.text("chatsEmpty", NSLocalizedString("chats.description", comment: "")) ?? NSLocalizedString("chats.description", comment: ""))
          .font(.subheadline).foregroundStyle(.secondary)
        Spacer(minLength: 0)
      } else if family == .systemSmall {
        Spacer(minLength: 0)
        if unread > 0 {
          Text("\(unread)").font(.system(size: 34, weight: .heavy)).foregroundStyle(VibraShared.primary)
          Text(s?.text("unread", "") ?? "").font(.caption.weight(.semibold)).foregroundStyle(.secondary).lineLimit(1)
        } else if let c = chats.first {
          ChatRow(chat: c)
        }
      } else {
        ForEach(chats.prefix(rows), id: \.route) { c in
          Link(destination: VibraShared.link(c.route)) { ChatRow(chat: c) }
        }
        Spacer(minLength: 0)
      }
    }
    .widgetURL(VibraShared.link(family == .systemSmall ? (chats.first?.route ?? "/chats") : "/chats"))
    .widgetCard()
  }
}

private struct ChatRow: View {
  let chat: WidgetSnapshot.Chat

  var body: some View {
    HStack(spacing: 10) {
      Face(id: chat.id, size: 36)
      Text(chat.name).font(.subheadline.weight(.bold)).lineLimit(1)
      Spacer(minLength: 4)
      if chat.streak > 0 {
        HStack(spacing: 2) {
          Image(systemName: "flame.fill")
          Text("\(chat.streak)").monospacedDigit()
        }
        .font(.footnote.weight(.bold))
        .foregroundStyle(VibraShared.flame)
      }
      if chat.unread > 0 {
        Text(chat.unread > 99 ? "99+" : "\(chat.unread)")
          .font(.caption2.weight(.bold)).foregroundStyle(.white)
          .padding(.horizontal, 6).frame(minWidth: 20, minHeight: 20)
          .background(Capsule().fill(VibraShared.primary))
      }
    }
  }
}
