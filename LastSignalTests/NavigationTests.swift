import Foundation
import XCTest
@testable import LastSignal

final class NavigationTests: XCTestCase {
    private let origin = Coordinate(latitude: 0, longitude: 0)

    func testEquatorialDegreeAndCardinalBearing() throws {
        let east = Coordinate(latitude: 0, longitude: 1)
        // One degree of a great circle is 1/360 of the circumference.
        XCTAssertEqual(try XCTUnwrap(NavigationMath.distance(from: origin, to: east)), 111_194.93, accuracy: 0.02)
        XCTAssertEqual(try XCTUnwrap(NavigationMath.bearing(from: origin, to: east)), 90, accuracy: 0.0001)
    }

    func testUndefinedAndInvalidPairs() {
        XCTAssertEqual(NavigationMath.distance(from: origin, to: origin), 0)
        XCTAssertNil(NavigationMath.bearing(from: origin, to: origin))
        XCTAssertNil(NavigationMath.bearing(from: origin, to: Coordinate(latitude: 0, longitude: 180)))
        XCTAssertNil(NavigationMath.distance(from: origin, to: Coordinate(latitude: 91, longitude: 0)))
    }

    func testDateLineAndNorthernLatitudes() throws {
        let west = Coordinate(latitude: 0, longitude: 179)
        let east = Coordinate(latitude: 0, longitude: -179)
        XCTAssertEqual(try XCTUnwrap(NavigationMath.distance(from: west, to: east)), 222_389.85, accuracy: 0.02)
        XCTAssertEqual(try XCTUnwrap(NavigationMath.bearing(from: west, to: east)), 90, accuracy: 0.0001)
        let north = Coordinate(latitude: 89, longitude: 0)
        let across = Coordinate(latitude: 89, longitude: 180)
        XCTAssertEqual(try XCTUnwrap(NavigationMath.distance(from: north, to: across)), 222_389.85, accuracy: 0.02)
        XCTAssertEqual(try XCTUnwrap(NavigationMath.bearing(from: north, to: across)), 0, accuracy: 0.0001)
    }

    func testHeadingWrapAndUnits() {
        XCTAssertEqual(NavigationMath.normalize(-1), 359)
        XCTAssertEqual(NavigationMath.normalize(720), 0)
        XCTAssertEqual(NavigationMath.relativeHeading(bearing: 2, heading: 359), 3)
        XCTAssertEqual(NavigationMath.relativeHeading(bearing: 359, heading: 2), -3)
        XCTAssertEqual(NavigationMath.cardinal(359), "N")
        XCTAssertEqual(NavigationMath.cardinal(45), "NE")
        XCTAssertEqual(NavigationMath.degrees(NavigationMath.radians(45)), 45, accuracy: 0.0001)
    }

    func testSolarSeasonsAtFiftyDegreesNorth() throws {
        let point = Coordinate(latitude: 50, longitude: 0)
        let june = try date("2025-06-21T12:00:00Z")
        let december = try date("2025-12-21T12:00:00Z")
        guard case .normal(let rise, let set)? = SolarCalculator.events(at: point, near: june),
              case .normal(let winterRise, let winterSet)? = SolarCalculator.events(at: point, near: december) else {
            return XCTFail("Expected sunrise and sunset for both dates.")
        }
        // Approximate solstice values at 50° N from a standard −0.833° horizon.
        XCTAssertEqual(set.timeIntervalSince(rise) / 3600, 16.36, accuracy: 0.12)
        XCTAssertEqual(winterSet.timeIntervalSince(winterRise) / 3600, 8.07, accuracy: 0.12)
        XCTAssertLessThan(rise, june)
        XCTAssertGreaterThan(set, june)
    }

    func testPolarDayAndNight() throws {
        let point = Coordinate(latitude: 80, longitude: 20)
        let summer = SolarCalculator.events(at: point, near: try date("2025-06-21T12:00:00Z"))
        let winter = SolarCalculator.events(at: point, near: try date("2025-12-21T12:00:00Z"))
        guard case .polarDay? = summer, case .polarNight? = winter else {
            return XCTFail("Expected polar day and polar night.")
        }
    }

    func testSolarInstantsAreTimeZoneIndependent() throws {
        let point = Coordinate(latitude: 48, longitude: 14)
        let utc = try date("2025-03-20T12:00:00Z")
        let offset = try date("2025-03-20T13:00:00+01:00")
        guard case .normal(let rise, let set)? = SolarCalculator.events(at: point, near: utc),
              case .normal(let rise2, let set2)? = SolarCalculator.events(at: point, near: offset) else {
            return XCTFail("Expected normal solar day.")
        }
        XCTAssertEqual(rise, rise2)
        XCTAssertEqual(set, set2)
    }

    private func date(_ text: String) throws -> Date {
        try XCTUnwrap(ISO8601DateFormatter().date(from: text))
    }
}
