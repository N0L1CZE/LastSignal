import SwiftData
import SwiftUI
import UIKit

private enum WaypointSort: String, CaseIterable {
    case name = "Name", distance = "Distance", newest = "Newest"
}

struct WaypointsView: View {
    @Environment(\.modelContext) private var context
    @Environment(LocationService.self) private var location
    @Environment(Preferences.self) private var preferences
    @Query(sort: \Waypoint.name) private var all: [Waypoint]
    @State private var search = ""
    @State private var category: WaypointCategory?
    @State private var favorites = false
    @State private var sort = WaypointSort.name
    @State private var create = false
    @State private var pendingDeletion: Waypoint?
    @State private var error: String?

    private var visible: [Waypoint] {
        let matches = all.filter {
            (search.isEmpty || $0.name.localizedStandardContains(search))
                && (category == nil || $0.category == category) && (!favorites || $0.favorite)
        }
        switch sort {
        case .name: return matches
        case .newest: return matches.sorted { $0.created > $1.created }
        case .distance:
            return matches.map { ($0, distance(to: $0) ?? .infinity) }.sorted { $0.1 < $1.1 }.map { $0.0 }
        }
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 5)) { _ in
            List(visible) { waypoint in
                NavigationLink {
                    WaypointDetail(waypoint: waypoint)
                } label: {
                    Label {
                        VStack(alignment: .leading) {
                            Text(waypoint.name)
                            Text(subtitle(waypoint)).font(.caption).foregroundStyle(FieldTheme.secondary)
                        }
                    } icon: {
                        Image(systemName: waypoint.favorite ? "star.fill" : waypoint.category.symbol)
                            .foregroundStyle(waypoint.category.color)
                    }
                }
                .swipeActions(allowsFullSwipe: false) {
                    Button("Delete", role: .destructive) { pendingDeletion = waypoint }
                }
            }
            .overlay {
                if visible.isEmpty {
                    ContentUnavailableView(all.isEmpty ? "No saved waypoints" : "No matching waypoints",
                                           systemImage: "mappin.slash")
                }
            }
        }
        .searchable(text: $search, prompt: "Search waypoint names")
        .toolbar {
            Menu("Filter and sort", systemImage: "line.3.horizontal.decrease") {
                Toggle("Favorites only", isOn: $favorites)
                Picker("Category", selection: $category) {
                    Text("All categories").tag(nil as WaypointCategory?)
                    ForEach(WaypointCategory.allCases) { Text($0.rawValue).tag(Optional($0)) }
                }
                Picker("Sort", selection: $sort) {
                    ForEach(WaypointSort.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
            }
            Button("Add waypoint", systemImage: "plus") { create = true }
        }
        .sheet(isPresented: $create) { WaypointEditor(draft: WaypointDraft()) }
        .confirmationDialog("Delete waypoint?", isPresented: Binding(
            get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } }
        ), presenting: pendingDeletion) { waypoint in
            Button("Delete \(waypoint.name)", role: .destructive) {
                let id = waypoint.id
                context.delete(waypoint)
                do {
                    try LocalStore.commit(context)
                    if preferences.destination == id { preferences.destination = nil }
                } catch {
                    self.error = error.localizedDescription
                }
            }
        }
        .storageAlert($error)
    }

    private func distance(to waypoint: Waypoint) -> Double? {
        guard let fix = location.usableFix else { return nil }
        return NavigationMath.distance(from: fix.coordinate, to: waypoint.coordinate)
    }

    private func subtitle(_ waypoint: Waypoint) -> String {
        guard let distance = distance(to: waypoint) else { return waypoint.category.rawValue }
        return "\(waypoint.category.rawValue) · \(preferences.distance(distance))"
    }
}

struct WaypointDetail: View {
    @Environment(Preferences.self) private var preferences
    @Bindable var waypoint: Waypoint
    @State private var edit = false

    var body: some View {
        Form {
            Section("Location") {
                Text(preferences.coordinates(waypoint.coordinate)).font(.body.monospaced())
                LabeledContent("Category", value: waypoint.category.rawValue)
                if let altitude = waypoint.altitude { LabeledContent("Altitude", value: preferences.elevation(altitude)) }
                if let accuracy = waypoint.accuracy { LabeledContent("Recorded accuracy", value: preferences.elevation(accuracy)) }
                if let notes = waypoint.notes { Text(notes) }
            }
            Section("Actions") {
                Button(preferences.destination == waypoint.id ? "Clear destination" : "Set active destination",
                       systemImage: "scope") {
                    preferences.destination = preferences.destination == waypoint.id ? nil : waypoint.id
                    if preferences.haptics { UISelectionFeedbackGenerator().selectionChanged() }
                }
                ShareLink(item: "\(waypoint.name)\n\(preferences.coordinates(waypoint.coordinate))")
            }
        }
        .navigationTitle(waypoint.name)
        .toolbar { Button("Edit") { edit = true } }
        .sheet(isPresented: $edit) { WaypointEditor(waypoint: waypoint) }
    }
}

struct WaypointEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(Preferences.self) private var preferences
    @Environment(LocationService.self) private var location
    let waypoint: Waypoint?
    @State private var draft: WaypointDraft
    @State private var latitude: String
    @State private var longitude: String
    @State private var error: String?

    init(draft: WaypointDraft = WaypointDraft(), waypoint: Waypoint? = nil) {
        self.waypoint = waypoint
        let initial = waypoint.map {
            WaypointDraft(name: $0.name, notes: $0.notes ?? "", coordinate: $0.coordinate,
                          altitude: $0.altitude, accuracy: $0.accuracy, category: $0.category, favorite: $0.favorite)
        } ?? draft
        _draft = State(initialValue: initial)
        _latitude = State(initialValue: initial.coordinate.isValid ? String(initial.coordinate.latitude) : "")
        _longitude = State(initialValue: initial.coordinate.isValid ? String(initial.coordinate.longitude) : "")
    }

    private var resolved: WaypointDraft {
        var value = draft
        func number(_ input: String) -> Double {
            Double(input.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")) ?? .nan
        }
        value.coordinate = Coordinate(latitude: number(latitude), longitude: number(longitude))
        if value.coordinate != draft.coordinate {
            value.altitude = nil
            value.accuracy = nil
        }
        return value
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Waypoint") {
                    TextField("Name", text: $draft.name)
                    TextField("Description", text: $draft.notes, axis: .vertical)
                    Picker("Category", selection: $draft.category) {
                        ForEach(WaypointCategory.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Toggle("Favorite", isOn: $draft.favorite)
                }
                Section(content: {
                    TextField("Latitude", text: $latitude).keyboardType(.numbersAndPunctuation)
                    TextField("Longitude", text: $longitude).keyboardType(.numbersAndPunctuation)
                    TimelineView(.periodic(from: .now, by: 1)) { _ in
                        Button("Use current GPS fix") {
                            guard let fix = location.usableFix else { return }
                            draft.coordinate = fix.coordinate
                            draft.altitude = fix.altitude
                            draft.accuracy = fix.accuracy
                            latitude = String(fix.coordinate.latitude)
                            longitude = String(fix.coordinate.longitude)
                        }.disabled(location.usableFix == nil)
                    }
                }, header: { Text("Coordinates") }, footer: {
                    Text("Decimal degrees. Latitude −90 to 90. Longitude −180 to 180.")
                })
            }
            .navigationTitle(waypoint == nil ? "New waypoint" : "Edit waypoint")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            try LocalStore.save(resolved, editing: waypoint, in: context)
                            if preferences.haptics { UINotificationFeedbackGenerator().notificationOccurred(.success) }
                            dismiss()
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }.disabled(!resolved.valid)
                }
            }
            .storageAlert($error)
        }
    }
}

extension View {
    func storageAlert(_ error: Binding<String?>) -> some View {
        alert("Unable to save changes", isPresented: Binding(
            get: { error.wrappedValue != nil }, set: { if !$0 { error.wrappedValue = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(error.wrappedValue ?? "")
        }
    }
}
