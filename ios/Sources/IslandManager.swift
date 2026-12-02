import ActivityKit
import Foundation

@MainActor
final class IslandManager {
    static let shared = IslandManager()
    private init() {}

    /// Ustawia w Dynamic Island listę aplikacji, z pominięciem właśnie otwartej.
    func sync(tiles: [TileConfig], excluding openedID: UUID?) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let apps: [ActivityApp] = tiles.compactMap { t in
            guard t.id != openedID, let u = t.url else { return nil }
            return ActivityApp(id: t.id.uuidString, name: t.name,
                               url: u.absoluteString, colorHex: t.colorHex, symbol: t.symbol)
        }
        let content = ActivityContent(
            state: DashboardActivityAttributes.ContentState(apps: apps),
            staleDate: nil)

        if let existing = Activity<DashboardActivityAttributes>.activities.first {
            await existing.update(content)
        } else {
            _ = try? Activity.request(
                attributes: DashboardActivityAttributes(homeURL: "autodash://home"),
                content: content,
                pushType: nil)
        }
    }
}
