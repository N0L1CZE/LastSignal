import CoreLocation
import Foundation
import SwiftData
import XCTest
@testable import LastSignal

final class PersistenceTests: XCTestCase {
    @MainActor
    func testCreateEditFavoriteAndDelete() throws {
        let store = try LocalStore.make(inMemory: true)
        let context = store.mainContext
        let point = Coordinate(latitude: 49, longitude: 16)
        var draft = WaypointDraft(name: "  Base  ", coordinate: point, category: .camp)
        try LocalStore.save(draft, in: context)
        let fetched = try ModelContext(store).fetch(FetchDescriptor<Waypoint>())
        XCTAssertEqual(fetched.first?.name, "Base")
        let saved = try XCTUnwrap(context.fetch(FetchDescriptor<Waypoint>()).first)
        draft.name = "Camp"
        draft.favorite = true
        try LocalStore.save(draft, editing: saved, in: context)
        let edited = try ModelContext(store).fetch(FetchDescriptor<Waypoint>())
        XCTAssertEqual(edited.first?.id, saved.id)
        XCTAssertEqual(edited.first?.name, "Camp")
        XCTAssertEqual(edited.first?.favorite, true)
        context.delete(saved)
        try LocalStore.commit(context)
        let count = try ModelContext(store).fetchCount(FetchDescriptor<Waypoint>())
        XCTAssertEqual(count, 0)
    }

    @MainActor
    func testDestinationAndBookmark() throws {
        let store = try LocalStore.make(inMemory: true)
        let context = store.mainContext
        context.insert(GuideBookmark(articleID: "water"))
        try LocalStore.commit(context)
        let bookmarks = try ModelContext(store).fetch(FetchDescriptor<GuideBookmark>())
        XCTAssertEqual(bookmarks.first?.articleID, "water")

        let key = "LastSignalTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: key))
        defer { defaults.removePersistentDomain(forName: key) }
        let preferences = Preferences(defaults: defaults)
        let destination = UUID()
        preferences.destination = destination
        XCTAssertEqual(Preferences(defaults: defaults).destination, destination)
        preferences.destination = nil
        XCTAssertNil(Preferences(defaults: defaults).destination)
    }

    @MainActor
    func testRejectInvalidDrafts() throws {
        let store = try LocalStore.make(inMemory: true)
        defer { withExtendedLifetime(store) {} }
        let context = store.mainContext
        let point = Coordinate(latitude: 1, longitude: 2)
        let drafts = [
            WaypointDraft(name: " ", coordinate: point),
            WaypointDraft(name: "Latitude", coordinate: Coordinate(latitude: 91, longitude: 0)),
            WaypointDraft(name: "Longitude", coordinate: Coordinate(latitude: 0, longitude: -181)),
            WaypointDraft(name: "Altitude", coordinate: point, altitude: .infinity),
            WaypointDraft(name: "Accuracy", coordinate: point, accuracy: .nan)
        ]
        for draft in drafts { XCTAssertThrowsError(try LocalStore.save(draft, in: context)) }
        let count = try context.fetchCount(FetchDescriptor<Waypoint>())
        XCTAssertEqual(count, 0)
    }

    func testUnavailableSensorValues() throws {
        let point = CLLocationCoordinate2D(latitude: 1, longitude: 2)
        let noFix = CLLocation(coordinate: point, altitude: 0, horizontalAccuracy: -1,
                               verticalAccuracy: -1, timestamp: .now)
        XCTAssertNil(LocationFix(noFix))
        let stale = CLLocation(coordinate: point, altitude: 0, horizontalAccuracy: 5,
                               verticalAccuracy: -1, timestamp: Date(timeIntervalSinceNow: -60))
        let fix = try XCTUnwrap(LocationFix(stale))
        XCTAssertNil(fix.altitude)
        XCTAssertFalse(fix.isUsable)
    }
}
