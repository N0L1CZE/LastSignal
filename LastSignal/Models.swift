import Foundation
import SwiftData
import SwiftUI

enum WaypointCategory: String, CaseIterable, Identifiable {
    case camp = "Camp", vehicle = "Vehicle", water = "Water source", shelter = "Shelter"
    case landmark = "Landmark", trailhead = "Trailhead", interest = "Point of interest"
    case hazard = "Hazard", custom = "Custom"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .camp: "tent"
        case .vehicle: "car"
        case .water: "drop"
        case .shelter: "house"
        case .landmark: "mountain.2"
        case .trailhead: "figure.hiking"
        case .interest: "mappin"
        case .hazard: "exclamationmark.triangle"
        case .custom: "flag"
        }
    }

    var color: Color {
        switch self {
        case .water: .cyan
        case .hazard: FieldTheme.warning
        case .vehicle, .shelter: FieldTheme.secondary
        default: FieldTheme.accent
        }
    }
}

struct WaypointDraft {
    var name = ""
    var notes = ""
    var coordinate = Coordinate(latitude: .nan, longitude: .nan)
    var altitude: Double?
    var accuracy: Double?
    var category = WaypointCategory.custom
    var favorite = false

    var valid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && coordinate.isValid && (altitude?.isFinite ?? true)
            && (accuracy.map { $0.isFinite && $0 >= 0 } ?? true)
    }
}

@Model
final class Waypoint {
    @Attribute(.unique) var id: UUID = UUID()
    var name = ""
    var notes: String?
    var latitude = 0.0
    var longitude = 0.0
    var altitude: Double?
    var accuracy: Double?
    var categoryName = ""
    var favorite = false
    var created = Date()
    var modified = Date()

    var coordinate: Coordinate { Coordinate(latitude: latitude, longitude: longitude) }
    var category: WaypointCategory { WaypointCategory(rawValue: categoryName) ?? .custom }

    init() {}

    func update(from draft: WaypointDraft) {
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        notes = trimmedNotes.isEmpty ? nil : trimmedNotes
        latitude = draft.coordinate.latitude
        longitude = draft.coordinate.longitude
        altitude = draft.altitude
        accuracy = draft.accuracy
        categoryName = draft.category.rawValue
        favorite = draft.favorite
        modified = Date()
    }
}

@Model
final class GuideBookmark {
    @Attribute(.unique) var articleID: String
    init(articleID: String) { self.articleID = articleID }
}

enum StoreError: LocalizedError {
    case invalidWaypoint
    var errorDescription: String? { "Enter a name and valid coordinates." }
}

@MainActor
enum LocalStore {
    static let shared = Result { try make() }

    static func make(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([Waypoint.self, GuideBookmark.self])
        return try ModelContainer(for: schema, configurations: [
            ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        ])
    }

    static func save(_ draft: WaypointDraft, editing: Waypoint? = nil, in context: ModelContext) throws {
        guard draft.valid else { throw StoreError.invalidWaypoint }
        let waypoint = editing ?? Waypoint()
        waypoint.update(from: draft)
        if editing == nil { context.insert(waypoint) }
        try commit(context)
    }

    static func commit(_ context: ModelContext) throws {
        do { try context.save() }
        catch {
            context.rollback()
            throw error
        }
    }
}

@MainActor
@Observable
final class Preferences {
    @ObservationIgnored private let defaults: UserDefaults

    var imperial: Bool { didSet { defaults.set(imperial, forKey: "imperial") } }
    var haptics: Bool { didSet { defaults.set(haptics, forKey: "haptics") } }
    var magnetic: Bool { didSet { defaults.set(magnetic, forKey: "magnetic") } }
    var minutes: Bool { didSet { defaults.set(minutes, forKey: "minutes") } }
    var destination: UUID? {
        didSet { defaults.set(destination?.uuidString, forKey: "destination") }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        imperial = defaults.bool(forKey: "imperial")
        haptics = defaults.object(forKey: "haptics") as? Bool ?? true
        magnetic = defaults.bool(forKey: "magnetic")
        minutes = defaults.bool(forKey: "minutes")
        destination = defaults.string(forKey: "destination").flatMap(UUID.init(uuidString:))
    }

    func reset() {
        imperial = false
        haptics = true
        magnetic = false
        minutes = false
    }

    func distance(_ meters: Double) -> String {
        if imperial {
            return meters >= 1609.344 ? String(format: "%.2f mi", meters / 1609.344)
                : String(format: "%.0f ft", meters / 0.3048)
        }
        return meters >= 1000 ? String(format: "%.2f km", meters / 1000)
            : String(format: "%.0f m", meters)
    }

    func elevation(_ meters: Double) -> String {
        imperial ? String(format: "%.0f ft", meters / 0.3048) : String(format: "%.0f m", meters)
    }

    func coordinates(_ coordinate: Coordinate) -> String {
        guard minutes else {
            return String(format: "%.6f°, %.6f°", coordinate.latitude, coordinate.longitude)
        }
        func degreesMinutes(_ value: Double, positive: String, negative: String) -> String {
            let thousandths = Int((abs(value) * 60_000).rounded())
            return String(format: "%d° %06.3f′ %@", thousandths / 60_000,
                          Double(thousandths % 60_000) / 1000, value < 0 ? negative : positive)
        }
        return degreesMinutes(coordinate.latitude, positive: "N", negative: "S") + "  "
            + degreesMinutes(coordinate.longitude, positive: "E", negative: "W")
    }
}
