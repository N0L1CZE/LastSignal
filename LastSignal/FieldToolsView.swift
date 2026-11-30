@preconcurrency import CoreMotion
import AVFoundation
import Charts
import Observation
import SwiftUI

struct PressureReading: Identifiable {
    let id = UUID()
    let time: Date
    let hPa: Double
}

@MainActor
@Observable
final class PressureService {
    @ObservationIgnored private let altimeter = CMAltimeter()
    private(set) var readings: [PressureReading] = []
    private(set) var relative: Double?
    private(set) var error: String?
    private var reference = 0.0
    private var running = false
    private var generation = 0
    static var supported: Bool { CMAltimeter.isRelativeAltitudeAvailable() }
    var elevationChange: Double? { relative.map { $0 - reference } }

    func start() {
        guard Self.supported, !running else { return }
        running = true
        generation += 1
        let session = generation
        reference = 0
        relative = nil
        error = nil
        readings.removeAll()
        altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, failure in
            let altitude = data?.relativeAltitude.doubleValue
            let pressure = data.map { $0.pressure.doubleValue * 10 }
            let message = failure?.localizedDescription
            Task { @MainActor [weak self] in
                guard let self, self.running, self.generation == session else { return }
                if let message {
                    self.error = message
                    self.stop()
                    return
                }
                if let altitude, altitude.isFinite { self.relative = altitude }
                if let pressure, pressure.isFinite, pressure > 0 {
                    self.readings.append(PressureReading(time: .now, hPa: pressure))
                    if self.readings.count > 120 {
                        self.readings.removeFirst(self.readings.count - 120)
                    }
                }
            }
        }
    }

    func stop() {
        guard running else { return }
        running = false
        altimeter.stopRelativeAltitudeUpdates()
        relative = nil
    }

    func resetReference() {
        if let relative { reference = relative }
    }
}

@MainActor
@Observable
final class TorchService {
    enum Mode { case off, steady, sos }
    private(set) var mode = Mode.off
    private(set) var needsStop = false
    private(set) var error: String?
    var intensity: Float = 1
    @ObservationIgnored private var sequence: Task<Void, Never>?
    @ObservationIgnored private var device: AVCaptureDevice?

    static var supported: Bool { AVCaptureDevice.default(for: .video)?.hasTorch == true }

    func start(_ requested: Mode) {
        stop()
        guard mode == .off, !needsStop else { return }
        error = nil
        guard requested != .off else { return }
        guard let camera = AVCaptureDevice.default(for: .video), camera.hasTorch else {
            error = "Torch hardware unavailable."
            return
        }
        device = camera
        needsStop = true
        do {
            try setLight(true)
            mode = requested
        } catch {
            fail(error)
            return
        }
        guard requested == .sos else { return }
        sequence = Task { @MainActor [weak self] in
            let flashes = [1, 1, 1, 3, 3, 3, 1, 1, 1]
            do {
                while !Task.isCancelled {
                    for (index, units) in flashes.enumerated() {
                        try Task.checkCancellation()
                        try self?.setLight(true)
                        try await Task.sleep(for: .milliseconds(250 * units))
                        try Task.checkCancellation()
                        try self?.setLight(false)
                        let gap = index == 8 ? 7 : (index == 2 || index == 5 ? 3 : 1)
                        try await Task.sleep(for: .milliseconds(250 * gap))
                    }
                }
            } catch is CancellationError {
                // The stop action owns hardware cleanup.
            } catch {
                self?.fail(error)
            }
        }
    }

    func updateIntensity() {
        guard mode == .steady else { return }
        do { try setLight(true) }
        catch { fail(error) }
    }

    func stop() {
        sequence?.cancel()
        sequence = nil
        guard device != nil else { mode = .off; return }
        do {
            try setLight(false)
            device = nil
            needsStop = false
            mode = .off
        } catch {
            self.error = "Could not turn off the torch: \(error.localizedDescription)"
        }
    }

    private func fail(_ failure: Error) {
        error = failure.localizedDescription
        stop()
    }

    private func setLight(_ enabled: Bool) throws {
        guard let device else { return }
        if enabled && !device.isTorchAvailable { throw TorchError.unavailable }
        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }
        if enabled {
            try device.setTorchModeOn(level: min(intensity, AVCaptureDevice.maxAvailableTorchLevel))
        } else {
            device.torchMode = .off
        }
    }
}

private enum TorchError: LocalizedError {
    case unavailable
    var errorDescription: String? { "The torch is temporarily unavailable." }
}

struct FieldToolsView: View {
    @Environment(\.scenePhase) private var phase
    @Environment(LocationService.self) private var location
    @Environment(Preferences.self) private var preferences
    @State private var pressure = PressureService()
    @State private var torch = TorchService()
    @State private var visible = false

    var body: some View {
        @Bindable var controls = torch
        ScrollView {
            VStack(spacing: 12) {
                InstrumentCard(title: "Altimeter") {
                    TimelineView(.periodic(from: .now, by: 1)) { _ in
                        LabeledContent("GPS altitude", value: location.usableFix?.altitude.map(preferences.elevation) ?? "Unavailable")
                        LabeledContent("Vertical accuracy", value: location.usableFix?.verticalAccuracy.map(preferences.elevation) ?? "Unavailable")
                    }
                    LabeledContent("Barometric change", value: pressure.elevationChange.map(preferences.elevation) ?? "Unavailable")
                    Button("Reset altitude reference") { pressure.resetReference() }
                        .disabled(pressure.relative == nil)
                }
                InstrumentCard(title: "Barometer") { barometer }
                InstrumentCard(title: "Daylight estimate") {
                    DaylightReadout()
                }
                InstrumentCard(title: "Flashlight and SOS") {
                    if TorchService.supported {
                        Slider(value: $controls.intensity, in: 0.1...1) { Text("Torch intensity") }
                            .onChange(of: torch.intensity) { _, _ in torch.updateIntensity() }
                        ViewThatFits {
                            HStack { torchButtons }
                            VStack(alignment: .leading) { torchButtons }
                        }
                    } else {
                        Text("Torch unavailable on this device.")
                    }
                    if let error = torch.error { Text(error).foregroundStyle(FieldTheme.warning) }
                    Text("Visual SOS only. It does not contact emergency services.")
                        .font(.footnote).foregroundStyle(FieldTheme.secondary)
                }
            }.padding()
        }
        .background(FieldTheme.background)
        .onAppear { visible = true; if phase == .active { pressure.start() } }
        .onDisappear { visible = false; pressure.stop(); torch.stop() }
        .onChange(of: phase) { _, value in
            if value == .active && visible { pressure.start() }
            else { pressure.stop(); torch.stop() }
        }
    }

    @ViewBuilder private var torchButtons: some View {
        Button("Flashlight") { torch.start(.steady) }.disabled(torch.mode == .steady)
        Button("Start SOS") { torch.start(.sos) }.disabled(torch.mode == .sos)
        Button("Stop") { torch.stop() }.disabled(!torch.needsStop)
    }

    @ViewBuilder private var barometer: some View {
        if !PressureService.supported {
            Text("Barometer unavailable on this device.")
        } else if let error = pressure.error {
            Text(error)
            Button("Retry pressure updates") { pressure.start() }
        } else if let latest = pressure.readings.last {
            Text(String(format: "%.1f hPa", latest.hPa)).font(.title2.monospacedDigit())
            if let first = pressure.readings.first, pressure.readings.count > 1 {
                let change = latest.hPa - first.hPa
                LabeledContent("Recent trend", value: String(format: "%+.1f hPa", change))
                let low = pressure.readings.map(\.hPa).min() ?? latest.hPa
                let high = pressure.readings.map(\.hPa).max() ?? latest.hPa
                Chart(pressure.readings) { reading in
                    LineMark(x: .value("Time", reading.time), y: .value("Pressure (hPa)", reading.hPa))
                        .foregroundStyle(FieldTheme.accent)
                }
                .chartYScale(domain: (low - 0.5)...(high + 0.5))
                .frame(height: 140)
            }
            Text("Pressure history is a local sensor reading. Weather forecasts require additional data.")
                .font(.footnote).foregroundStyle(FieldTheme.secondary)
        } else {
            Text("Waiting for pressure samples.")
        }
    }
}

struct DaylightReadout: View {
    @Environment(LocationService.self) private var location

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { timeline in
            let now = timeline.date
            if let coordinate = location.usableFix?.coordinate,
               let events = SolarCalculator.events(at: coordinate, near: now) {
                let zone = TimeZone.current
                let day = SolarCalculator.displayDay(at: coordinate, now: now, timeZone: zone)
                if let rise = day.rise {
                    LabeledContent("Today's sunrise", value: rise.formatted(date: .omitted, time: .shortened))
                } else {
                    LabeledContent("Today's sunrise", value: "None")
                }
                if let set = day.set {
                    LabeledContent("Today's sunset", value: set.formatted(date: .omitted, time: .shortened))
                } else {
                    LabeledContent("Today's sunset", value: "None")
                }
                if let daylight = day.daylight {
                    LabeledContent("Today's daylight", value: duration(daylight))
                    if daylight > 0 {
                        ProgressView(value: min(daylight, day.elapsedDaylight), total: daylight)
                            .accessibilityLabel("Daylight progress")
                    }
                }
                switch events {
                case .polarDay: Text("Polar day · Sun stays above the horizon near this solar date.")
                case .polarNight: Text("Polar night · Sun stays below the horizon near this solar date.")
                case .normal: EmptyView()
                }
                if let transition = day.nextTransition {
                    LabeledContent(transition.sunrise ? "Until next sunrise" : "Until next sunset",
                                   value: duration(transition.time.timeIntervalSince(now)))
                }
                Text("Device time zone · \(zone.identifier)").font(.caption)
                Text("Estimates use a level horizon. Terrain and atmospheric conditions affect local visibility.")
                    .font(.footnote).foregroundStyle(FieldTheme.secondary)
            } else {
                Text("A recent GPS fix is required.")
                if !location.authorized { Button("Enable location") { location.requestPermission() } }
            }
        }
    }

    private func duration(_ seconds: TimeInterval) -> String {
        let minutes = Int(max(0, seconds) / 60)
        let hours = minutes / 60
        return hours >= 24
            ? "\(hours / 24) d \(hours % 24) h"
            : "\(hours) h \(minutes % 60) min"
    }
}
