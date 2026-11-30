# LastSignal

LastSignal is an English-language iPhone field toolkit for the AP9PT semester project. It uses Swift 6, SwiftUI and native iOS frameworks. Core tools run offline and use metric units by default.

## Features

- Compass with true or magnetic north, GPS quality readings, coordinate copying, and a turn indicator for a selected waypoint.
- Saved and manual waypoints with search, filters, favorites, editing, sharing, and a persistent active destination.
- GPS altitude, relative barometric altitude, a pressure chart, offline sunrise and sunset estimates, and a flashlight with visual Morse SOS.
- Nine bundled survival articles with search, topic filters, and persistent bookmarks.
- Local settings and a **Save Current Location** action in Shortcuts.

## Build and test from Windows

The **iOS Simulator** workflow uses Xcode 16.4 on a GitHub-hosted Mac. Push to `main` to run it automatically, or select **Run workflow** in the repository’s Actions tab. Open a run and download `lastsignal-ios-results` for the build log, XCTest results, and an iPhone simulator screenshot after a successful launch. [iOS Simulator workflow](https://github.com/N0L1CZE/LastSignal/actions/workflows/ios.yml)

## Run on macOS

1. Install Xcode 16 or later with an iOS 18 or later simulator runtime.
2. Open `LastSignal.xcodeproj` and select the shared **LastSignal** scheme.
3. Choose an iPhone simulator and press **⌘R**. Use Xcode’s location simulation to exercise GPS-dependent screens.
4. For hardware testing, choose a connected iPhone running iOS 18 or later. Select your development team under **Signing & Capabilities** and, if Xcode requires it, change the bundle identifier to one available to that team. Enable Developer Mode on the iPhone if prompted.
5. Press **⌘U** to run the unit tests. For command-line testing, run `xcodebuild -project LastSignal.xcodeproj -scheme LastSignal -showdestinations`, then run `xcodebuild -project LastSignal.xcodeproj -scheme LastSignal -destination 'platform=iOS Simulator,id=SIMULATOR_UDID' test` with one of the displayed simulator IDs.

## Shortcuts

After installing and opening LastSignal, find **Save Current Location** under LastSignal in Apple Shortcuts. Add the action to a shortcut, enter a waypoint name, and run it. The app opens to obtain a fix with when-in-use authorization. The action waits up to 30 seconds and requires a fix no older than 30 seconds with reported horizontal accuracy of 50 m or better. Confirm the result in the Waypoints tab.

## Architecture

- SwiftUI views use observable location, pressure, torch, and preferences state.
- SwiftData stores waypoints and bookmarks. The app and App Intent share one model container and save routine.
- CoreLocation provides GPS and heading. CoreMotion provides relative altitude and pressure. AVFoundation controls the torch, and Swift Charts draws the pressure history.
- Foundation-only navigation and solar utilities keep calculation logic separate from the sensors and views. Haversine distance uses a mean Earth radius of 6,371 km. The solar model uses NOAA’s fractional-year approximation and the standard −0.833° apparent horizon. Event instants are calculated independently of the device time zone, then grouped and displayed in its civil time. [NOAA solar equations](https://gml.noaa.gov/grad/solcalc/solareqns.PDF)
- App Intents and App Shortcuts expose waypoint creation to Shortcuts.

## Privacy and limitations

Location is requested while the app is in use. The app has no server or telemetry. Waypoints and settings are stored locally, and the share sheet or clipboard exports coordinates on request. External guide sources require connectivity. Article text is bundled.

An iPhone is required to verify live heading, pressure and torch operation. Magnetic interference and GPS uncertainty affect readings. The app shows straight-line bearings and distances. Choose routes using terrain and local conditions. Daylight estimates assume a level horizon and typical refraction and can be inaccurate near polar transitions. Pressure trends describe local sensor history. Visual SOS does not contact emergency services.

See [REVIEW.md](REVIEW.md) for verification status, the physical-device checklist, and academic defense questions. The supplied specification is in [PRD.md](PRD.md).
