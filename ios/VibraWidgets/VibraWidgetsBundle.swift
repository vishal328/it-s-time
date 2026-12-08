// The widget extension: Live Activities (AN-01) and home-screen widgets (AN-02).
import SwiftUI
import WidgetKit

@main
struct VibraWidgetsBundle: WidgetBundle {
  var body: some Widget {
    VibraLiveActivity()
    PicksWidget()
    ChatsWidget()
  }
}
