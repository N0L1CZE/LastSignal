import AppIntents
import Foundation
import SwiftData

struct SaveCurrentLocationIntent: AppIntent {
    static let title: LocalizedStringResource = "Save Current Location"
    static let description = IntentDescription("Save a recent GPS fix as a LastSignal waypoint.")
    // Foreground execution is required for when-in-use authorization on iOS 18.
    static let openAppWhenRun = true

    @Parameter(title: "Waypoint name")
    var name: String

    static var parameterSummary: some ParameterSummary {
        Summary("Save current location as \(\.$name)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { throw StoreError.invalidWaypoint }
        let store = try LocalStore.shared.get()
        let fix = try await LocationService.shared.awaitFix()
        let draft = WaypointDraft(name: cleanName, coordinate: fix.coordinate, altitude: fix.altitude,
                                  accuracy: fix.accuracy)
        try LocalStore.save(draft, in: store.mainContext)
        return .result(dialog: "Saved \(cleanName) in LastSignal.")
    }
}

struct LastSignalShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: SaveCurrentLocationIntent(),
                    phrases: ["Mark my location with \(.applicationName)"],
                    shortTitle: "Mark my location",
                    systemImageName: "mappin.and.ellipse")
    }
}
