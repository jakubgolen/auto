import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct AutoWidgetBundle: WidgetBundle {
    var body: some Widget {
        DashboardLiveActivity()
    }
}

let homeLink = URL(string: "autodash://home")!

// Ikona "wróć do dashboardu": mini-siatka 2×2 w kolorach kafelków
struct DashboardGlyph: View {
    var colors: [UInt32]
    var size: CGFloat = 18

    var body: some View {
        let gap = size * 0.14
        let cell = (size - gap) / 2
        VStack(spacing: gap) {
            HStack(spacing: gap) { cellView(0, cell); cellView(1, cell) }
            HStack(spacing: gap) { cellView(2, cell); cellView(3, cell) }
        }
        .frame(width: size, height: size)
    }

    private func cellView(_ i: Int, _ cell: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cell * 0.32, style: .continuous)
            .fill(i < colors.count ? Color(hex: colors[i]) : Color.white.opacity(0.35))
            .frame(width: cell, height: cell)
    }
}

struct AppChip: View {
    let app: ActivityApp

    var body: some View {
        Link(destination: URL(string: app.url) ?? homeLink) {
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

struct CloseButton: View {
    var body: some View {
        Button(intent: EndDashboardIntent()) {
            Image(systemName: "xmark")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white.opacity(0.8))
                .frame(width: 28, height: 28)
                .background(Color.white.opacity(0.16), in: Circle())
        }
        .buttonStyle(.plain)
    }
}

struct DashboardLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DashboardActivityAttributes.self) { context in
            // Ekran blokady / baner
            VStack(spacing: 10) {
                HStack {
                    Link(destination: homeLink) {
                        HStack(spacing: 8) {
                            DashboardGlyph(colors: context.state.apps.map(\.colorHex), size: 20)
                            Text("Dashboard").font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                        }
                    }
                    Spacer()
                    CloseButton()
                }
                HStack(spacing: 8) {
                    ForEach(context.state.apps.prefix(5)) { AppChip(app: $0) }
                }
            }
            .padding(14)
            .activityBackgroundTint(.black)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Link(destination: homeLink) {
                        HStack(spacing: 6) {
                            DashboardGlyph(colors: context.state.apps.map(\.colorHex), size: 22)
                            Text("Dashboard").font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                        }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    CloseButton()
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 8) {
                        ForEach(context.state.apps.prefix(5)) { AppChip(app: $0) }
                    }
                    .padding(.top, 6)
                }
            } compactLeading: {
                DashboardGlyph(colors: context.state.apps.map(\.colorHex), size: 17)
            } compactTrailing: {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
            } minimal: {
                DashboardGlyph(colors: context.state.apps.map(\.colorHex), size: 15)
            }
            .widgetURL(homeLink)
            .keylineTint(.white)
        }
    }
}
