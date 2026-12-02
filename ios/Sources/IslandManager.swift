import ActivityKit
import UIKit

@MainActor
final class IslandManager {
    static let shared = IslandManager()

    private init() {
        // Najlepsze co się da: gdy system sam kończy aplikację, zamykamy wyspę.
        // (Przy zamknięciu przesunięciem w górę iOS nie daje aplikacji żadnej szansy.)
        NotificationCenter.default.addObserver(
            forName: UIApplication.willTerminateNotification,
            object: nil, queue: .main
        ) { _ in
            Task { @MainActor in await IslandManager.shared.endAll() }
        }
    }

    /// Czas ostatniego zamknięcia przyciskiem ✕ (żeby wejście do aplikacji nie odtworzyło wyspy od razu).
    var closedAt: Date?

    var isEnabled: Bool {
        (UserDefaults.standard.object(forKey: "islandEnabled") as? Bool) ?? true
    }

    /// Ustawia w Dynamic Island listę aplikacji, z pominięciem właśnie otwartej.
    /// Kliknięcie w wyspie idzie przez dashboard (autodash://open?id=…), który otwiera docelową aplikację.
    func sync(tiles: [TileConfig], excluding openedID: UUID?) async {
        guard isEnabled, ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        if let t = closedAt, Date().timeIntervalSince(t) < 3 { return }

        let apps: [ActivityApp] = tiles.compactMap { t in
            guard t.id != openedID, t.url != nil else { return nil }
            return ActivityApp(id: t.id.uuidString, name: t.name,
                               url: "autodash://open?id=\(t.id.uuidString)",
                               colorHex: t.colorHex, symbol: t.symbol)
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

    func close() async {
        closedAt = Date()
        await endAll()
    }

    func endAll() async {
        for a in Activity<DashboardActivityAttributes>.activities {
            await a.end(nil, dismissalPolicy: .immediate)
        }
    }
}
