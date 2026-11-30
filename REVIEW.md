# LastSignal academic review

## Design decisions

- Use one SwiftData model container for app and shortcut operations. The shared validation and save path prevents separate storage or fabricated coordinates. A separate intent data store would introduce synchronization problems.
- Persist the active waypoint UUID and display preferences in UserDefaults. A deletion clears the active UUID after a successful database save. The navigation tab can also report a missing destination and clear the selection.
- Keep distance, bearing, and solar calculations pure. Haversine arithmetic clamps floating-point drift at the ends of its domain. A near-zero bearing vector indicates an undefined direction. Converting a geographic bearing into the displayed magnetic frame requires a valid paired geographic and magnetic heading.
- Centralize CoreLocation around one manager and keep a bounded, view-scoped pressure history. Foreground execution for the App Intent permits a when-in-use location request. The iOS 18-compatible App Intent foreground API is used.
- Drive SOS timing with a cancellable task. The view and scene lifecycle both stop the torch. Test hardware failure and interruption on the target phone.

## Scope and implementation problems

- The Xcode project and shared scheme were created on Windows. The iOS Simulator workflow provides the Apple SDK, Xcode, and simulator on a GitHub-hosted Mac.
- The first hosted build caught a Swift 6 isolation error in the compass dial. Declaring `View` conformance in an extension keeps the drawing on the main actor and allows SwiftUI to interpolate the heading through the nonisolated `Animatable` requirement.
- The barometer callback keeps a weak capture and uses explicit `self` inside the nested main-actor task as required by the Swift 6 compiler.
- The invalid waypoint test retains its in-memory model container through its final fetch. The earlier simulator crash report identified that fetch as the failing line.
- One shortcut ships in source, Save Current Location. The suggested distance and daylight shortcuts are deferred.
- The bundled guide has one concise article for each requested category. Student review should confirm that the safety guidance is appropriate for the intended audiences and trips.
- Pressure history covers up to 120 samples per active tools session. The daylight estimate uses a flat horizon and a simplified astronomical model. Near polar transitions, crossing times and the daylight amount have additional uncertainty.
- The automated suite covers calculations, validation, and storage. UI and physical sensor acceptance checks are manual.

## Verification

The Windows checks parsed all 12 Swift files and inspected the Xcode target and scheme references, bundled resources, and Git whitespace.

GitHub Actions built LastSignal with Xcode 16.4 on an Intel macOS runner. All 11 XCTest cases passed on an iPhone 16 Pro simulator running iOS 18.5. The workflow launched the app and captured the Navigate screen. Physical-device checks remain pending. [Verified simulator run](https://github.com/N0L1CZE/LastSignal/actions/runs/46475935399)

## Simulator and device checklist

- Launch all four tabs. Use larger text and VoiceOver on navigation readouts, buttons and article detail.
- Deny location, grant it in Settings, then simulate a fix. Verify stale, inaccurate and unavailable states. Test with airplane mode on a physical iPhone.
- Create, edit, search, favorite, sort, share and delete waypoints. Select an active waypoint, force-quit and relaunch, then delete it and confirm navigation clears.
- Compare true and magnetic heading against a known reference, including rotation through north. Check the unavailable direction when the geographic-to-magnetic conversion cannot be made.
- Verify pressure units and altitude reference reset. Turn on the flashlight and SOS, then test Stop, tab switching, lock and background. Confirm the torch goes dark in each case.
- Compare daylight against a trusted local estimate. Test a daylight-saving transition and a location near the date line. Check a polar location with simulated coordinates.
- Save and remove a guide bookmark, relaunch, and confirm persistence while offline. Change and reset display preferences.
- Open Shortcuts, run Save Current Location, then verify the same waypoint appears in the app. Repeat with denied access, an empty name, and an unavailable fix.

## Academic defense questions

- Why is a target’s true bearing incompatible with a magnetic compass heading until a conversion is available?
- How does the Haversine implementation handle date-line crossing and distinguish distance from a traversable route?
- What makes SwiftData appropriate for waypoints and bookmarks, and why do preferences use UserDefaults?
- Which parts of the solar calculation depend on longitude, and which depend on the display time zone?
- How does the torch sequence stop on cancellation, and what can you verify only on a phone?
