import Foundation

struct Coordinate: Equatable, Sendable {
    let latitude: Double
    let longitude: Double

    var isValid: Bool {
        (-90...90).contains(latitude) && (-180...180).contains(longitude)
    }
}

enum NavigationMath {
    static func radians(_ degrees: Double) -> Double { degrees * .pi / 180 }
    static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }

    static func normalize(_ angle: Double) -> Double {
        let remainder = angle.truncatingRemainder(dividingBy: 360)
        let positive = remainder < 0 ? remainder + 360 : remainder
        return positive == 360 || positive == 0 ? 0 : positive
    }

    static func shortestDifference(from: Double, to: Double) -> Double {
        normalize(to - from + 180) - 180
    }

    static func relativeHeading(bearing: Double, heading: Double) -> Double {
        shortestDifference(from: heading, to: bearing)
    }

    static func cardinal(_ heading: Double) -> String {
        guard heading.isFinite else { return "—" }
        let directions = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        return directions[Int((normalize(heading) / 45).rounded()) % directions.count]
    }

    static func distance(from a: Coordinate, to b: Coordinate) -> Double? {
        guard a.isValid, b.isValid else { return nil }
        let latA = radians(a.latitude)
        let latB = radians(b.latitude)
        let longitudeDelta = radians(shortestDifference(from: a.longitude, to: b.longitude))
        let h = pow(sin((latB - latA) / 2), 2)
            + cos(latA) * cos(latB) * pow(sin(longitudeDelta / 2), 2)
        return 12_742_000 * asin(sqrt(min(1, max(0, h))))
    }

    static func bearing(from a: Coordinate, to b: Coordinate) -> Double? {
        guard a.isValid, b.isValid else { return nil }
        let latA = radians(a.latitude)
        let latB = radians(b.latitude)
        let delta = radians(shortestDifference(from: a.longitude, to: b.longitude))
        let y = sin(delta) * cos(latB)
        let x = cos(latA) * sin(latB) - sin(latA) * cos(latB) * cos(delta)
        guard hypot(x, y) > 1e-12 else { return nil }
        return normalize(degrees(atan2(y, x)))
    }
}
