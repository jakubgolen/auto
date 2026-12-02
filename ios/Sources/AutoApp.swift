import SwiftUI

// MARK: - App

@main
struct AutoApp: App {
    var body: some Scene {
        WindowGroup {
            DashboardView()
                .preferredColorScheme(.dark)
                .statusBarHidden(false)
        }
    }
}

// MARK: - Model kafelka

struct AppTile: Identifiable {
    let id = UUID()
    let name: String
    let symbol: String          // SF Symbol
    let colorA: Color
    let colorB: Color
    let textColor: Color
    let url: String
}

let tiles: [AppTile] = [
    AppTile(name: "Yanosik",  symbol: "mappin.circle.fill",
            colorA: Color(hex: 0xFFD400), colorB: Color(hex: 0xF5A300),
            textColor: Color(hex: 0x1A1400),
            url: "shortcuts://run-shortcut?name=Yanosik"),
    AppTile(name: "Spotify",  symbol: "waveform.circle.fill",
            colorA: Color(hex: 0x1ED760), colorB: Color(hex: 0x0A8F3E),
            textColor: Color(hex: 0x04200F),
            url: "spotify://"),
    AppTile(name: "YT Music", symbol: "play.circle.fill",
            colorA: Color(hex: 0xFF4545), colorB: Color(hex: 0xB3122B),
            textColor: .white,
            url: "livecontainer://livecontainer-launch?bundle-name=com.google.ios.youtubemusic.app&container-folder-name=33DC1EEE-B6EF-471E-ACB1-FA1C4B4230D0"),
    AppTile(name: "Mapy",     symbol: "location.north.fill",
            colorA: Color(hex: 0x4A9DFF), colorB: Color(hex: 0x1E56D6),
            textColor: .white,
            url: "comgooglemaps://")
]

// MARK: - Widok główny

struct DashboardView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 14) {
            ClockHeader()

            VStack(spacing: 14) {
                ForEach(0..<2, id: \.self) { row in
                    HStack(spacing: 14) {
                        ForEach(tiles[(row * 2)..<(row * 2 + 2)]) { tile in
                            Button { open(tile.url) } label: { TileView(tile: tile) }
                                .buttonStyle(PressStyle())
                        }
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            ZStack {
                Color(hex: 0x07090D)
                RadialGradient(colors: [Color(hex: 0x141A26), .clear],
                               center: .top, startRadius: 0, endRadius: 520)
            }
            .ignoresSafeArea()
        )
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private func open(_ s: String) {
        if let u = URL(string: s) { openURL(u) }
    }
}

// MARK: - Zegar

struct ClockHeader: View {
    private static let time: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "pl_PL"); f.dateFormat = "HH:mm"; return f
    }()
    private static let date: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "pl_PL"); f.dateFormat = "EEEE, d MMMM"; return f
    }()

    var body: some View {
        TimelineView(.periodic(from: .now, by: 10)) { ctx in
            VStack(spacing: 6) {
                Text(Self.time.string(from: ctx.date))
                    .font(.system(size: 78, weight: .ultraLight))
                    .monospacedDigit()
                    .kerning(-2)
                    .foregroundStyle(Color(hex: 0xF4F6F8))
                Text(Self.date.string(from: ctx.date).capitalized)
                    .font(.system(size: 17))
                    .foregroundStyle(Color(hex: 0x8B95A7))
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 4)
        }
    }
}

// MARK: - Kafelek

struct TileView: View {
    let tile: AppTile

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .fill(LinearGradient(colors: [tile.colorA, tile.colorB],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))

            // miękki blask w rogu
            Circle()
                .fill(.white.opacity(0.14))
                .frame(width: 150, height: 150)
                .blur(radius: 30)
                .offset(x: 60, y: -70)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)

            // delikatna górna krawędź
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .strokeBorder(
                    LinearGradient(colors: [.white.opacity(0.35), .clear],
                                   startPoint: .top, endPoint: .center),
                    lineWidth: 1)

            VStack(alignment: .leading) {
                Image(systemName: tile.symbol)
                    .font(.system(size: 50))
                Spacer()
                Text(tile.name)
                    .font(.system(size: 28, weight: .bold))
                    .kerning(-0.5)
            }
            .foregroundStyle(tile.textColor)
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
        .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
        .shadow(color: tile.colorA.opacity(0.4), radius: 14, y: 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Efekt naciśnięcia

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .brightness(configuration.isPressed ? -0.12 : 0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Kolor z hex

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}
