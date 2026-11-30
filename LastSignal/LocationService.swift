@preconcurrency import CoreLocation
import Foundation
import Observation

struct LocationFix {
    let coordinate: Coordinate
    let timestamp: Date
    let accuracy: Double
    let altitude: Double?
    let verticalAccuracy: Double?
    let speed: Double?

    var isFresh: Bool { (-5...30).contains(Date().timeIntervalSince(timestamp)) }
    var isUsable: Bool { isFresh && accuracy <= 50 }

    init?(_ location: CLLocation) {
        coordinate = Coordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
        guard coordinate.isValid, location.horizontalAccuracy.isFinite,
              location.horizontalAccuracy >= 0 else { return nil }
        accuracy = location.horizontalAccuracy
        timestamp = location.timestamp
        verticalAccuracy = location.verticalAccuracy.isFinite && location.verticalAccuracy > 0
            ? location.verticalAccuracy : nil
        altitude = verticalAccuracy != nil && location.altitude.isFinite ? location.altitude : nil
        speed = location.speedAccuracy >= 0 && location.speed.isFinite && location.speed >= 0
            ? location.speed : nil
    }
}

struct CompassHeading {
    let magnetic: Double
    let geographic: Double?

    func display(preferMagnetic: Bool) -> Double { preferMagnetic ? magnetic : geographic ?? magnetic }
}

@MainActor
@Observable
final class LocationService: NSObject, @preconcurrency CLLocationManagerDelegate {
    static let shared = LocationService()

    @ObservationIgnored private let manager = CLLocationManager()
    private(set) var authorization: CLAuthorizationStatus = .notDetermined
    private(set) var fix: LocationFix?
    private(set) var heading: CompassHeading?
    private(set) var error: String?
    private(set) var updating = false
    private var foreground = false
    private var requests = 0
    var headingAvailable: Bool { CLLocationManager.headingAvailable() }
    var authorized: Bool { authorization == .authorizedAlways || authorization == .authorizedWhenInUse }
    var usableFix: LocationFix? { authorized && fix?.isUsable == true ? fix : nil }

    override init() {
        super.init()
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5
        manager.headingFilter = 1
        authorization = manager.authorizationStatus
        manager.delegate = self
    }

    func requestPermission() {
        if authorization == .notDetermined { manager.requestWhenInUseAuthorization() }
    }

    func setForeground(_ value: Bool) {
        foreground = value
        reconcile()
    }

    private func reconcile() {
        let needed = authorized && (foreground || requests > 0)
        guard needed != updating else { return }
        updating = needed
        if needed {
            error = nil
            manager.startUpdatingLocation()
            if headingAvailable { manager.startUpdatingHeading() }
        } else {
            manager.stopUpdatingLocation()
            manager.stopUpdatingHeading()
            heading = nil
        }
    }

    func awaitFix() async throws -> LocationFix {
        requestPermission()
        requests += 1
        reconcile()
        defer {
            requests -= 1
            reconcile()
        }
        for _ in 0..<120 {
            if authorization == .denied || authorization == .restricted {
                throw LocationError.permission
            }
            if let usableFix { return usableFix }
            try await Task.sleep(for: .milliseconds(250))
        }
        throw LocationError.noFix
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
        if !authorized { fix = nil }
        reconcile()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let latest = locations.reversed().compactMap(LocationFix.init).first,
           fix.map({ latest.timestamp >= $0.timestamp }) ?? true {
            fix = latest
            error = nil
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        guard newHeading.headingAccuracy >= 0, newHeading.magneticHeading >= 0,
              newHeading.magneticHeading.isFinite else {
            heading = nil
            return
        }
        let trueValue = newHeading.trueHeading
        heading = CompassHeading(magnetic: newHeading.magneticHeading,
                                 geographic: trueValue.isFinite && trueValue >= 0 ? trueValue : nil)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        self.error = error.localizedDescription
    }
}

enum LocationError: LocalizedError {
    case permission, noFix
    var errorDescription: String? {
        switch self {
        case .permission: "Allow location access in Settings to use this action."
        case .noFix: "A recent GPS fix within 50 meters is unavailable."
        }
    }
}
