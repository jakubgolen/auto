import SwiftUI

// MARK: - App

@main
struct AutoApp: App {
    @StateObject private var store = TileStore()

    var body: some Scene {
        WindowGroup {
            DashboardView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Model

enum TargetKind: String, Codable, CaseIterable, Identifiable {
    case link, shortcut
    var id: String { rawValue }
    var label: String {
        switch self {
        case .link: return "Aplikacja / link"
        case .shortcut: return "Skrót"
        }
    }
}

struct TileConfig: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var kind: TargetKind
    var target: String
    var colorHex: UInt32
    var symbol: String

    var url: URL? {
        switch kind {
        case .link:
            return URL(string: target.trimmingCharacters(in: .whitespaces))
        case .shortcut:
            let enc = target.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? target
            return URL(string: "shortcuts://run-shortcut?name=" + enc)
        }
    }

    private var rgb: (r: Double, g: Double, b: Double) {
        (Double((colorHex >> 16) & 0xFF) / 255,
         Double((colorHex >> 8) & 0xFF) / 255,
         Double(colorHex & 0xFF) / 255)
    }
    var colorA: Color { Color(hex: colorHex) }
    var colorB: Color {
        let c = rgb
        return Color(.sRGB, red: c.r * 0.62, green: c.g * 0.62, blue: c.b * 0.62)
    }
    var textColor: Color {
        let c = rgb
        let lum = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
        return lum > 0.58 ? Color(hex: 0x14110A) : .white
    }
}

struct Preset: Identifiable {
    let id = UUID()
    let name: String
    let kind: TargetKind
    let target: String
    let colorHex: UInt32
    let symbol: String
}

let ytMusicLink = "livecontainer://livecontainer-launch?bundle-name=com.google.ios.youtubemusic.app&container-folder-name=33DC1EEE-B6EF-471E-ACB1-FA1C4B4230D0"

let presets: [Preset] = [
    Preset(name: "Spotify", kind: .link, target: "spotify://", colorHex: 0x1ED760, symbol: "waveform.circle.fill"),
    Preset(name: "YT Music", kind: .link, target: ytMusicLink, colorHex: 0xFF4545, symbol: "play.circle.fill"),
    Preset(name: "Apple Music", kind: .link, target: "music://", colorHex: 0xFA2D48, symbol: "music.note"),
    Preset(name: "YouTube", kind: .link, target: "youtube://", colorHex: 0xFF0000, symbol: "play.circle.fill"),
    Preset(name: "Mapy Google", kind: .link, target: "comgooglemaps://", colorHex: 0x4A9DFF, symbol: "location.north.fill"),
    Preset(name: "Mapy Apple", kind: .link, target: "maps://", colorHex: 0x34C759, symbol: "map.fill"),
    Preset(name: "Waze", kind: .link, target: "waze://", colorHex: 0x33CCFF, symbol: "location.north.fill"),
    Preset(name: "Telefon", kind: .link, target: "tel://", colorHex: 0x30D158, symbol: "phone.fill"),
    Preset(name: "Yanosik (skrót)", kind: .shortcut, target: "Yanosik", colorHex: 0xFFD400, symbol: "mappin.circle.fill")
]

let symbolChoices = [
    "music.note", "waveform.circle.fill", "play.circle.fill", "mappin.circle.fill",
    "location.north.fill", "map.fill", "phone.fill", "car.fill",
    "bolt.fill", "message.fill", "headphones", "star.fill",
    "fuelpump.fill", "mic.fill", "globe", "house.fill"
]

let paletteChoices: [UInt32] = [
    0xFFD400, 0x1ED760, 0xFF4545, 0x4A9DFF,
    0xAF52DE, 0xFF9F0A, 0x30D5C8, 0xF4F6F8
]

// MARK: - Magazyn

final class TileStore: ObservableObject {
    @Published var tiles: [TileConfig] { didSet { save() } }
    private let key = "tiles.v1"

    static let defaults: [TileConfig] = [
        TileConfig(name: "Yanosik", kind: .shortcut, target: "Yanosik", colorHex: 0xFFD400, symbol: "mappin.circle.fill"),
        TileConfig(name: "Spotify", kind: .link, target: "spotify://", colorHex: 0x1ED760, symbol: "waveform.circle.fill"),
        TileConfig(name: "YT Music", kind: .link, target: ytMusicLink, colorHex: 0xFF4545, symbol: "play.circle.fill"),
        TileConfig(name: "Mapy", kind: .link, target: "comgooglemaps://", colorHex: 0x4A9DFF, symbol: "location.north.fill")
    ]

    init() {
        if let d = UserDefaults.standard.data(forKey: "tiles.v1"),
           let t = try? JSONDecoder().decode([TileConfig].self, from: d), !t.isEmpty {
            tiles = t
        } else {
            tiles = TileStore.defaults
            save()
        }
    }

    private func save() {
        if let d = try? JSONEncoder().encode(tiles) {
            UserDefaults.standard.set(d, forKey: key)
        }
    }

    func reset() { tiles = TileStore.defaults }
}

// MARK: - Widok główny

struct DashboardView: View {
    @EnvironmentObject var store: TileStore
    @Environment(\.openURL) private var openURL
    @State private var showSettings = false
    @Environment(\.scenePhase) private var scenePhase

    private var rows: [[TileConfig]] {
        stride(from: 0, to: store.tiles.count, by: 2).map {
            Array(store.tiles[$0..<min($0 + 2, store.tiles.count)])
        }
    }

    private func launch(_ tile: TileConfig) {
        guard let u = tile.url else { return }
        Task {
            await IslandManager.shared.sync(tiles: store.tiles, excluding: tile.id)
            try? await Task.sleep(nanoseconds: 250_000_000)
            openURL(u)
        }
    }

    private func handle(_ url: URL) {
        if url.scheme == "autodash", url.host == "close" {
            Task { await IslandManager.shared.close() }
            return
        }
        guard url.scheme == "autodash", url.host == "open" else { return }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        var found: TileConfig?
        if let idStr = items.first(where: { $0.name == "id" })?.value,
           let id = UUID(uuidString: idStr) {
            found = store.tiles.first { $0.id == id }
        } else if let name = items.first(where: { $0.name == "name" })?.value {
            found = store.tiles.first {
                $0.name.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
            }
        }
        if let tile = found { launch(tile) }
    }

    var body: some View {
        VStack(spacing: 14) {
            ClockHeader()
                .overlay(alignment: .topTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.white.opacity(0.35))
                            .padding(10)
                    }
                }

            if store.tiles.isEmpty {
                Spacer()
                Button("Dodaj kafelek w ustawieniach") { showSettings = true }
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
            } else {
                VStack(spacing: 14) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        HStack(spacing: 14) {
                            ForEach(row) { tile in
                                Button { launch(tile) } label: { TileView(tile: tile) }
                                    .buttonStyle(PressStyle())
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            store.tiles.removeAll { $0.id == tile.id }
                                        } label: { Label("Usuń kafelek", systemImage: "trash") }
                                    }
                            }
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
        .onOpenURL { handle($0) }
        .sheet(isPresented: $showSettings) {
            SettingsView().environmentObject(store)
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            Task { await IslandManager.shared.sync(tiles: store.tiles, excluding: nil) }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await IslandManager.shared.sync(tiles: store.tiles, excluding: nil) }
            }
        }
        .onChange(of: store.tiles) { _, _ in
            Task { await IslandManager.shared.sync(tiles: store.tiles, excluding: nil) }
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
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
    let tile: TileConfig

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .fill(LinearGradient(colors: [tile.colorA, tile.colorB],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))

            Circle()
                .fill(.white.opacity(0.14))
                .frame(width: 150, height: 150)
                .blur(radius: 30)
                .offset(x: 60, y: -70)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)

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
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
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

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .brightness(configuration.isPressed ? -0.12 : 0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Ustawienia

struct SettingsView: View {
    @EnvironmentObject var store: TileStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage("islandEnabled") private var islandEnabled = true

    var body: some View {
        NavigationStack {
            List {
                Section("Kafelki") {
                    ForEach($store.tiles) { $tile in
                        NavigationLink {
                            TileEditor(tile: $tile)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: tile.symbol)
                                    .frame(width: 34, height: 34)
                                    .foregroundStyle(tile.textColor)
                                    .background(tile.colorA, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                Text(tile.name.isEmpty ? "Bez nazwy" : tile.name)
                            }
                        }
                    }
                    .onDelete { store.tiles.remove(atOffsets: $0) }
                    .onMove { store.tiles.move(fromOffsets: $0, toOffset: $1) }
                }

                Section {
                    Toggle("Dynamic Island", isOn: $islandEnabled)
                } footer: {
                    Text("iOS nie pozwala aplikacji zamknąć wyspy, gdy zamkniesz ją przesunięciem w górę. Użyj przycisku ✕ w rozwiniętej wyspie albo wyłącz ją tutaj.")
                }

                Section {
                    Button("Dodaj kafelek") {
                        store.tiles.append(TileConfig(name: "Nowy", kind: .link, target: "",
                                                      colorHex: 0xAF52DE, symbol: "star.fill"))
                    }
                    .disabled(store.tiles.count >= 6)
                    Button("Przywróć domyślne", role: .destructive) { store.reset() }
                } footer: {
                    Text("Maksymalnie 6 kafelków. Przeciągnij, aby zmienić kolejność, przesuń w lewo, aby usunąć.")
                }
            }
            .onChange(of: islandEnabled) { _, on in
                Task {
                    if on { await IslandManager.shared.sync(tiles: store.tiles, excluding: nil) }
                    else { await IslandManager.shared.endAll() }
                }
            }
            .navigationTitle("Ustawienia")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .topBarTrailing) { Button("Gotowe") { dismiss() } }
            }
        }
    }
}

struct TileEditor: View {
    @Binding var tile: TileConfig
    @EnvironmentObject var store: TileStore
    @Environment(\.dismiss) private var dismiss

    private var siriLink: String {
        "autodash://open?name=" + (tile.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? tile.name)
    }

    private var colorBinding: Binding<Color> {
        Binding(get: { Color(hex: tile.colorHex) },
                set: { tile.colorHex = $0.hexValue })
    }

    var body: some View {
        Form {
            Section("Podgląd") {
                TileView(tile: tile)
                    .frame(height: 150)
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                    .listRowBackground(Color.clear)
            }

            Section("Szybki wybór") {
                Menu("Wybierz aplikację z listy") {
                    ForEach(presets) { p in
                        Button(p.name) {
                            tile.name = p.name.replacingOccurrences(of: " (skrót)", with: "")
                            tile.kind = p.kind
                            tile.target = p.target
                            tile.colorHex = p.colorHex
                            tile.symbol = p.symbol
                        }
                    }
                }
            }

            Section {
                TextField("Nazwa", text: $tile.name)
                Picker("Typ", selection: $tile.kind) {
                    ForEach(TargetKind.allCases) { Text($0.label).tag($0) }
                }
                TextField(tile.kind == .shortcut ? "Dokładna nazwa skrótu" : "Link, np. spotify://",
                          text: $tile.target)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } header: {
                Text("Cel")
            } footer: {
                Text(tile.kind == .shortcut
                     ? "Nazwa musi być identyczna jak w aplikacji Skróty."
                     : "Schemat aplikacji (np. spotify://) lub dowolny adres.")
            }

            Section("Kolor") {
                ColorPicker("Własny kolor", selection: colorBinding, supportsOpacity: false)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 12) {
                    ForEach(paletteChoices, id: \.self) { hex in
                        Button { tile.colorHex = hex } label: {
                            Circle().fill(Color(hex: hex))
                                .frame(width: 30, height: 30)
                                .overlay(Circle().stroke(.white, lineWidth: tile.colorHex == hex ? 3 : 0))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Section("Ikona") {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 14) {
                    ForEach(symbolChoices, id: \.self) { s in
                        Button { tile.symbol = s } label: {
                            Image(systemName: s)
                                .font(.system(size: 20))
                                .frame(width: 40, height: 40)
                                .background(tile.symbol == s ? Color.white.opacity(0.22) : Color.clear,
                                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Section {
                Text(siriLink)
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
                Button("Skopiuj link") { UIPasteboard.general.string = siriLink }
            } header: {
                Text("Siri i Skróty")
            } footer: {
                Text("W aplikacji Skróty dodaj akcję „Otwórz URL” z tym linkiem i nazwij skrót np. „Otwórz Spotify”. Potem powiedz: „Hej Siri, otwórz Spotify”.")
            }

            Section {
                Button("Usuń kafelek", role: .destructive) {
                    let id = tile.id
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        store.tiles.removeAll { $0.id == id }
                    }
                }
            }
        }
        .navigationTitle(tile.name.isEmpty ? "Kafelek" : tile.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
