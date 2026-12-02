import ActivityKit
import AppIntents
import SwiftUI
import UIKit

// Dane przekazywane do Dynamic Island

struct ActivityApp: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var url: String
    var colorHex: UInt32
    var symbol: String

    var isLight: Bool {
        let r = Double((colorHex >> 16) & 0xFF) / 255
        let g = Double((colorHex >> 8) & 0xFF) / 255
        let b = Double(colorHex & 0xFF) / 255
        return 0.299 * r + 0.587 * g + 0.114 * b > 0.58
    }
}

struct DashboardActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var apps: [ActivityApp]
    }
    var homeURL: String
}

// Przycisk ✕ w Dynamic Island: kończy aktywność

struct EndDashboardIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Zamknij wyspę"

    func perform() async throws -> some IntentResult {
        for a in Activity<DashboardActivityAttributes>.activities {
            await a.end(nil, dismissalPolicy: .immediate)
        }
        return .result()
    }
}

// Kolory

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }

    var hexValue: UInt32 {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        func c(_ v: CGFloat) -> UInt32 { UInt32((max(0, min(1, v)) * 255).rounded()) }
        return (c(r) << 16) | (c(g) << 8) | c(b)
    }
}
