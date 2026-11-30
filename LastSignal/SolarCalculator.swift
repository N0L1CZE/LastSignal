import Foundation

enum SolarCalculator {
    enum Day {
        case normal(rise: Date, set: Date)
        case polarDay
        case polarNight
    }

    // NOAA fractional-year approximation evaluated on the local mean solar day.
    // The standard −0.833° horizon includes average refraction and the solar radius.
    static func events(at coordinate: Coordinate, near date: Date) -> Day? {
        guard coordinate.isValid else { return nil }
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let offset = coordinate.longitude * 240
        let apparentDay = utc.startOfDay(for: date.addingTimeInterval(offset))
        guard let ordinal = utc.ordinality(of: .day, in: .year, for: apparentDay),
              let yearDays = utc.range(of: .day, in: .year, for: apparentDay)?.count else { return nil }
        let g = 2 * Double.pi * Double(ordinal - 1) / Double(yearDays)
        let equation = 229.18 * (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g)
                                 - 0.014615 * cos(2 * g) - 0.040849 * sin(2 * g))
        let declination = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g)
            - 0.006758 * cos(2 * g) + 0.000907 * sin(2 * g)
            - 0.002697 * cos(3 * g) + 0.00148 * sin(3 * g)
        let latitude = NavigationMath.radians(coordinate.latitude)
        let middle = sin(latitude) * sin(declination)
        let amplitude = cos(latitude) * cos(declination)
        let horizon = sin(NavigationMath.radians(-0.833))
        if middle - amplitude >= horizon { return .polarDay }
        if middle + amplitude <= horizon { return .polarNight }
        let angle = acos(min(1, max(-1, (horizon - middle) / amplitude)))
        let noon = apparentDay.addingTimeInterval(43_200 - offset - equation * 60)
        let halfDay = NavigationMath.degrees(angle) * 240
        return .normal(rise: noon.addingTimeInterval(-halfDay), set: noon.addingTimeInterval(halfDay))
    }

    struct DisplayDay {
        var rise: Date?
        var set: Date?
        var daylight: TimeInterval?
        var elapsedDaylight: TimeInterval = 0
        var nextTransition: (time: Date, sunrise: Bool)?
    }

    // Select events by the device's civil day, including 23- and 25-hour DST days.
    static func displayDay(at coordinate: Coordinate, now: Date, timeZone: TimeZone) -> DisplayDay {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        guard let day = calendar.dateInterval(of: .day, for: now) else { return DisplayDay() }
        var result = DisplayDay()
        var total: TimeInterval = 0
        var foundNormal = false
        for offset in -2...2 {
            guard let solarDay = events(at: coordinate, near: day.start.addingTimeInterval(Double(offset) * 86_400)),
                  case .normal(let rise, let set) = solarDay else { continue }
            foundNormal = true
            if (day.start..<day.end).contains(rise) { result.rise = rise }
            if (day.start..<day.end).contains(set) { result.set = set }
            let start = max(day.start, rise)
            let end = min(day.end, set)
            if end > start {
                total += end.timeIntervalSince(start)
                result.elapsedDaylight += max(0, min(now, end).timeIntervalSince(start))
            }
        }
        switch events(at: coordinate, near: now) {
        case .polarDay?:
            result.daylight = day.duration
            result.elapsedDaylight = now.timeIntervalSince(day.start)
        case .polarNight?: result.daylight = 0
        default: if foundNormal { result.daylight = total }
        }

        // Search forward across the seasonal transition at high latitudes.
        for offset in -1...370 {
            let candidate = now.addingTimeInterval(Double(offset) * 86_400)
            guard case .normal(let rise, let set)? = events(at: coordinate, near: candidate), set > now else { continue }
            result.nextTransition = rise > now ? (rise, true) : (set, false)
            break
        }
        return result
    }
}
