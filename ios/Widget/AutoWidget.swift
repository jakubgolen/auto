import ActivityKit
import SwiftUI
import WidgetKit

@main
struct AutoWidgetBundle: WidgetBundle {
    var body: some Widget {
        DashboardLiveActivity()
    }
}

struct AppChip: View {
    let app: ActivityApp

    var body: some View {
        Link(destination: URL(string: app.url) ?? URL(string: "autodash://home")!) {
            VStack(spacing: 5) {
                ZStack {
                    Circle().fill(Color(hex: app.colorHex))
                    Image(systemName: app.symbol)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(app.isLight ? Color.black : Color.white)
                }
                .frame(width: 46, height: 46)
                Text(app.name)
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct DashboardLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DashboardActivityAttributes.self) { context in
            // Ekran blokady / baner
            HStack(spacing: 8) {
                ForEach(context.state.apps.prefix(5)) { AppChip(app: $0) }
            }
            .padding(14)
            .activityBackgroundTint(.black)
            .widgetURL(URL(string: context.attributes.homeURL))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 8) {
                        ForEach(context.state.apps.prefix(5)) { AppChip(app: $0) }
                    }
                    .padding(.top, 6)
                }
            } compactLeading: {
                Image(systemName: "square.grid.2x2.fill")
                    .foregroundStyle(.white)
            } compactTrailing: {
                EmptyView()
            } minimal: {
                Image(systemName: "square.grid.2x2.fill")
                    .foregroundStyle(.white)
            }
            .widgetURL(URL(string: context.attributes.homeURL))
            .keylineTint(.white)
        }
    }
}
