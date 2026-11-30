import SwiftUI
import SwiftData

enum FieldTheme {
    static let background = Color(red: 16/255, green: 20/255, blue: 16/255)
    static let panel = Color(red: 29/255, green: 39/255, blue: 28/255)
    static let accent = Color(red: 198/255, green: 219/255, blue: 139/255)
    static let secondary = Color(red: 161/255, green: 177/255, blue: 143/255)
    static let border = Color(red: 57/255, green: 67/255, blue: 56/255)
    static let warning = Color(red: 233/255, green: 170/255, blue: 89/255)
    static let emergency = Color(red: 217/255, green: 83/255, blue: 79/255)
}

struct InstrumentCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .font(.caption.monospaced().weight(.semibold))
                .tracking(2)
                .foregroundStyle(FieldTheme.accent)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FieldTheme.panel, in: RoundedRectangle(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(FieldTheme.border) }
    }
}

@main
struct LastSignalApp: App {
    var body: some Scene {
        WindowGroup {
            switch LocalStore.shared {
            case .success(let store):
                RootTabs().modelContainer(store)
            case .failure(let error):
                ContentUnavailableView("Local storage unavailable", systemImage: "externaldrive.badge.exclamationmark",
                                       description: Text(error.localizedDescription))
            }
        }
    }
}

struct RootTabs: View {
    @Environment(\.scenePhase) private var phase
    @State private var location = LocationService.shared
    @State private var preferences = Preferences()
    @State private var settings = false

    var body: some View {
        TabView {
            screen("Navigate") { NavigateView() }
                .tabItem { Label("Navigate", systemImage: "location.north.circle") }
            screen("Waypoints") { WaypointsView() }
                .tabItem { Label("Waypoints", systemImage: "mappin.circle") }
            screen("Field Tools") { FieldToolsView() }
                .tabItem { Label("Field Tools", systemImage: "gauge.with.dots.needle.67percent") }
            screen("Survival Guide") { GuideView() }
                .tabItem { Label("Survival Guide", systemImage: "book.closed") }
        }
        .sheet(isPresented: $settings) {
            NavigationStack { SettingsView() }
        }
        .environment(location)
        .environment(preferences)
        .preferredColorScheme(.dark)
        .tint(FieldTheme.accent)
        .onChange(of: phase, initial: true) { _, value in location.setForeground(value == .active) }
    }

    private func screen<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        NavigationStack {
            content()
                .navigationTitle(title)
                .toolbar {
                    Button("Settings", systemImage: "gearshape") { settings = true }
                }
        }
    }
}

struct SettingsView: View {
    @Environment(Preferences.self) private var preferences
    @Environment(LocationService.self) private var location
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        @Bindable var options = preferences
        Form {
            Section("Display") {
                Picker("Units", selection: $options.imperial) {
                    Text("Metric").tag(false)
                    Text("Imperial").tag(true)
                }
                Picker("Compass north", selection: $options.magnetic) {
                    Text("True when available").tag(false)
                    Text("Magnetic").tag(true)
                }
                Picker("Coordinates", selection: $options.minutes) {
                    Text("Decimal degrees").tag(false)
                    Text("Degrees and minutes").tag(true)
                }
                Toggle("Haptic feedback", isOn: $options.haptics)
            }
            Section("Sensors") {
                LabeledContent("Location", value: location.authorized ? "Allowed" : "Unavailable")
                LabeledContent("Compass", value: location.headingAvailable ? "Supported" : "Unavailable")
                LabeledContent("Barometer", value: PressureService.supported ? "Supported" : "Unavailable")
                LabeledContent("Torch", value: TorchService.supported ? "Supported" : "Unavailable")
            }
            Section("About LastSignal") {
                Text("AP9PT · Offline field navigation")
                Text("Coordinates and waypoints stay on this device unless you choose to share them.")
                Text("Verify conditions and routes independently. Straight-line bearings and daylight estimates cannot account for terrain. Visual SOS does not contact emergency services.")
            }
            Button("Reset display preferences", role: .destructive) { confirmReset = true }
        }
        .navigationTitle("Settings")
        .toolbar { Button("Done") { dismiss() } }
        .confirmationDialog("Reset display preferences?", isPresented: $confirmReset) {
            Button("Reset", role: .destructive) { preferences.reset() }
        }
    }
}
