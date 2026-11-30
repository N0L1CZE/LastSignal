import SwiftData
import SwiftUI
import UIKit
import CoreLocation

struct NavigateView: View {
    @Environment(LocationService.self) private var location
    @Environment(Preferences.self) private var preferences
    @Query(sort: \Waypoint.name) private var waypoints: [Waypoint]
    @State private var editor: WaypointDraft?
    @State private var chooseDestination = false
    @State private var dialHeading = 0.0

    private var destination: Waypoint? { waypoints.first { $0.id == preferences.destination } }
    private var heading: Double? { location.heading?.display(preferMagnetic: preferences.magnetic) }
    private var trueNorth: Bool { !preferences.magnetic && location.heading?.geographic != nil }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            ScrollView {
                VStack(spacing: 12) {
                    InstrumentCard(title: "Compass") {
                        CompassDial(heading: dialHeading, hasHeading: heading != nil, target: targetOnDial)
                            .frame(maxWidth: 320)
                            .frame(maxWidth: .infinity)
                        VStack {
                            if let heading {
                                Text("\(Int(NavigationMath.normalize(heading.rounded())))° \(NavigationMath.cardinal(heading))")
                                    .font(.title.bold().monospacedDigit())
                                Text(trueNorth ? "TRUE NORTH" : "MAGNETIC NORTH").font(.caption.monospaced())
                            } else {
                                Text(location.headingAvailable ? "Waiting for heading" : "Compass unavailable")
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    InstrumentCard(title: "GPS") { gps }
                    InstrumentCard(title: "Destination") { destinationReadout }
                    InstrumentCard(title: "Actions") { actions }
                }
                .padding()
            }
        }
        .background(FieldTheme.background)
        .onChange(of: heading, initial: true) { _, value in
            guard let value else { return }
            withAnimation(.easeOut(duration: 0.2)) {
                dialHeading += NavigationMath.shortestDifference(from: dialHeading, to: value)
            }
        }
        .sheet(isPresented: Binding(get: { editor != nil }, set: { if !$0 { editor = nil } })) {
            if let editor { WaypointEditor(draft: editor) }
        }
        .sheet(isPresented: $chooseDestination) {
            NavigationStack {
                List(waypoints) { waypoint in
                    Button(waypoint.name) {
                        preferences.destination = waypoint.id
                        chooseDestination = false
                    }
                }
                .overlay { if waypoints.isEmpty { ContentUnavailableView("No waypoints", systemImage: "mappin.slash") } }
                .navigationTitle("Select destination")
                .toolbar { Button("Done") { chooseDestination = false } }
            }
        }
    }

    @ViewBuilder private var gps: some View {
        switch location.authorization {
        case .notDetermined:
            Button("Enable location") { location.requestPermission() }
            Text("Location powers GPS, waypoint navigation, and daylight estimates.")
        case .restricted, .denied:
            Text("Location access is restricted or denied.")
            if let url = URL(string: UIApplication.openSettingsURLString) {
                Link("Open iOS Settings", destination: url)
            }
        default:
            if let fix = location.fix {
                Text(preferences.coordinates(fix.coordinate)).font(.headline.monospaced())
                LabeledContent("Horizontal accuracy", value: "±" + preferences.elevation(fix.accuracy))
                LabeledContent("GPS altitude", value: fix.altitude.map(preferences.elevation) ?? "Unavailable")
                LabeledContent("Vertical accuracy", value: fix.verticalAccuracy.map { "±" + preferences.elevation($0) } ?? "Unavailable")
                if let speed = fix.speed {
                    let value = preferences.imperial ? speed * 2.236936 : speed * 3.6
                    LabeledContent("Speed", value: String(format: "%.1f %@", value, preferences.imperial ? "mph" : "km/h"))
                }
                LabeledContent("Updated", value: fix.timestamp.formatted())
                if !fix.isFresh { Text("Stale GPS fix").foregroundStyle(FieldTheme.warning) }
                else if !fix.isUsable { Text("Low GPS accuracy").foregroundStyle(FieldTheme.warning) }
            } else {
                Text(location.error ?? "Waiting for a GPS fix")
            }
        }
    }

    private var bearing: Double? {
        guard let fix = location.usableFix, let destination else { return nil }
        return NavigationMath.bearing(from: fix.coordinate, to: destination.coordinate)
    }

    private var targetOnDial: Double? {
        guard let bearing, let north = location.heading else { return nil }
        if trueNorth { return bearing }
        guard let geographic = north.geographic else { return nil }
        return NavigationMath.normalize(bearing + NavigationMath.shortestDifference(from: geographic, to: north.magnetic))
    }

    @ViewBuilder private var destinationReadout: some View {
        if let destination {
            Label(destination.name, systemImage: destination.category.symbol).font(.headline)
            Text(destination.category.rawValue).foregroundStyle(destination.category.color)
            if let fix = location.usableFix,
               let distance = NavigationMath.distance(from: fix.coordinate, to: destination.coordinate) {
                LabeledContent("Straight-line distance", value: preferences.distance(distance))
                if let bearing {
                    LabeledContent("True bearing", value: "\(Int(NavigationMath.normalize(bearing.rounded())))°")
                }
                if distance <= max(15, fix.accuracy) {
                    Text("Within the estimated arrival radius.")
                } else if let targetOnDial, let heading {
                    let turn = NavigationMath.relativeHeading(bearing: targetOnDial, heading: heading)
                    Label(abs(turn) < 1 ? "Straight ahead" : "Turn \(Int(abs(turn).rounded()))° \(turn < 0 ? "left" : "right")", systemImage: "arrow.up")
                        .labelStyle(.titleOnly)
                    Image(systemName: "location.north.fill")
                        .rotationEffect(.degrees(turn))
                        .foregroundStyle(FieldTheme.warning)
                        .accessibilityHidden(true)
                } else {
                    Text("Turn direction is unavailable at this location or heading.")
                }
                Text("Straight-line direction only. Check terrain and choose a safe route.")
                    .font(.footnote).foregroundStyle(FieldTheme.secondary)
            } else {
                Text("Waiting for a recent, accurate GPS fix.")
            }
        } else if preferences.destination != nil {
            Text("The saved destination is missing.")
        } else {
            Text("No active destination")
        }
    }

    private var actions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button("Mark current location", systemImage: "mappin.and.ellipse") {
                guard let fix = location.usableFix else { return }
                editor = WaypointDraft(coordinate: fix.coordinate, altitude: fix.altitude, accuracy: fix.accuracy)
            }.disabled(location.usableFix == nil)
            Button("Select destination", systemImage: "scope") { chooseDestination = true }
            Button("Copy coordinates", systemImage: "document.on.document") {
                guard let fix = location.usableFix else { return }
                UIPasteboard.general.string = preferences.coordinates(fix.coordinate)
                if preferences.haptics { UISelectionFeedbackGenerator().selectionChanged() }
            }.disabled(location.usableFix == nil)
            Button("Clear active destination", systemImage: "xmark.circle") {
                preferences.destination = nil
            }.disabled(preferences.destination == nil)
        }
        .buttonStyle(.bordered)
    }
}

struct CompassDial: Animatable {
    var heading: Double
    let hasHeading: Bool
    let target: Double?
    var animatableData: Double {
        get { heading }
        set { heading = newValue }
    }
}

extension CompassDial: View {
    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2
            func point(_ degrees: Double, _ distance: Double) -> CGPoint {
                let angle = NavigationMath.radians(degrees - heading - 90)
                return CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
            }
            var ticks = Path()
            for degree in stride(from: 0, to: 360, by: 5) {
                ticks.move(to: point(Double(degree), radius * 0.95))
                ticks.addLine(to: point(Double(degree), radius * (degree % 15 == 0 ? 0.83 : 0.9)))
            }
            context.stroke(ticks, with: .color(FieldTheme.secondary), lineWidth: 1)
            for degree in stride(from: 0, to: 360, by: 45) {
                let label = Text(NavigationMath.cardinal(Double(degree))).font(.caption.monospaced().bold())
                    .foregroundColor(degree == 0 ? FieldTheme.accent : FieldTheme.secondary)
                context.draw(label, at: point(Double(degree), radius * 0.68))
            }
            if hasHeading {
                context.draw(Text("▼").foregroundColor(FieldTheme.accent),
                             at: CGPoint(x: center.x, y: radius * 0.36))
            }
            if let target, hasHeading {
                var line = Path()
                line.move(to: point(target, radius * 0.15))
                line.addLine(to: point(target, radius * 0.5))
                context.stroke(line, with: .color(FieldTheme.warning), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                context.draw(Text("◆").foregroundColor(FieldTheme.warning), at: point(target, radius * 0.55))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

#Preview("Simulated compass") {
    VStack {
        Text("SIMULATED HEADING")
        CompassDial(heading: 28, hasHeading: true, target: 73).frame(width: 260)
    }
    .padding()
    .preferredColorScheme(.dark)
}
