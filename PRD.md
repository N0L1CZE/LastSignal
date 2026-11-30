# LastSignal — Offline Survival Toolkit

## 1. Project Overview

Build a complete, functional, native iOS application called **LastSignal** using Swift and SwiftUI.

LastSignal is an offline-first outdoor navigation and survival toolkit designed for hikers, campers, explorers, and people travelling through areas without internet connectivity.

The application should resemble a professional field navigation instrument rather than a conventional consumer mobile application. It must combine native iPhone sensors, mathematical calculations, persistent local storage, and a distinctive tactical user interface.

This application is being developed as a university semester project for the Advanced Mobile Application Development course (AP9PT).

The implementation must be maintainable, understandable, properly documented, and suitable for academic code review and demonstration.

## 2. Mandatory Technical Requirements

- Swift 6 with modern concurrency.
- SwiftUI for the entire user interface.
- Minimum deployment target: iOS 18.0.
- SwiftData for persistent local storage.
- Modern Observation framework using `@Observable`.
- `@State`, `@Binding`, `@Environment`, and `@Bindable` where appropriate.
- `NavigationStack` and `TabView`.
- CoreLocation for GPS and compass.
- CoreMotion for atmospheric pressure measurements.
- AVFoundation for flashlight control.
- App Intents and App Shortcuts integration.
- Swift Charts where appropriate.
- Native Apple frameworks only.
- No third-party dependencies unless explicitly approved.
- No backend server.
- No authentication.
- No subscriptions or advertisements.
- Core functionality must work without internet access.

Use modern Swift APIs instead of deprecated alternatives.

## 3. Visual Identity and UI Design

Create a distinctive tactical, military-inspired, industrial interface.

The application should feel like a digital field instrument used during an expedition.

### Color palette

- Primary background: `#101410`
- Secondary background: `#171E17`
- Card background: `#1D271C`
- Primary accent: `#C6DB8B`
- Secondary accent: `#879A62`
- Primary text: `#E4EBD8`
- Secondary text: `#A1B18F`
- Borders: `#394338`
- Warning: `#E9AA59`
- Emergency: `#D9534F`

### Design principles

- Dark appearance by default.
- High contrast and outdoor readability.
- Monospaced typography for coordinates, measurements, and numerical data.
- Uppercase labels for instrument readings.
- SF Symbols for icons.
- Thin borders and subtle corner radii.
- Minimal gradients.
- No excessive shadows.
- No unnecessary animations.
- Smooth, purposeful compass animations.
- Consistent spacing and reusable components.
- Large touch targets.
- Support Dynamic Type and accessibility labels.
- Respect safe areas.
- Use haptic feedback for important actions where appropriate.

The interface must look professionally designed, not like a generic generated SwiftUI template.

Application language: English.

Default measurement system: metric.

## 4. Application Navigation

Implement a bottom tab bar containing four primary sections:

1. Navigate
2. Waypoints
3. Field Tools
4. Survival Guide

Each section should have its own navigation stack where necessary.

Settings should be accessible from the navigation toolbar.

## 5. Navigate Screen

This is the primary screen of the application.

### Live compass

Implement a custom compass using SwiftUI Canvas or custom SwiftUI shapes.

The compass must display:

- Cardinal directions: N, E, S, W.
- Intermediate directions: NE, SE, SW, NW.
- Degree markings.
- Current device heading.
- Heading in degrees from 0 to 359.
- Direction abbreviation.
- North indicator.
- Separate active waypoint direction indicator.

The compass should update smoothly as the user rotates the device.

Use true heading when available and magnetic heading as a fallback. Clearly identify which heading reference is being displayed.

Ensure the target bearing and device heading use compatible reference systems. If a valid conversion is unavailable, clearly communicate that the target direction cannot be displayed accurately.

Handle heading normalization and the transition between 359 and 0 degrees correctly.

### Current location

Display:

- Latitude.
- Longitude.
- Altitude in meters.
- Horizontal GPS accuracy.
- Vertical accuracy when available.
- Current speed when valid.
- Timestamp of the latest location update.
- GPS availability and permission status.

Use appropriate formatting and avoid displaying invalid sensor readings as real measurements.

Provide an option to copy current coordinates to the clipboard.

### Active waypoint navigation

When a waypoint is selected, display:

- Waypoint name.
- Waypoint category.
- Straight-line distance.
- Initial geographic bearing.
- Relative direction.
- Direction arrow.
- Arrival status based on distance and GPS accuracy.

The direction arrow must indicate where the user should turn to face the waypoint.

Clearly distinguish between straight-line navigation and route-based navigation. Never imply that the displayed direction represents a safe or traversable path.

### Quick actions

Provide buttons for:

- Mark current location.
- Select destination.
- Copy coordinates.
- Clear active destination.

Disable location-dependent actions when no sufficiently recent and accurate location is available.

## 6. Navigation Mathematics

Implement a standalone `NavigationMath` utility.

It must provide pure, testable functions for:

- Degrees-to-radians conversion.
- Radians-to-degrees conversion.
- Angle normalization.
- Haversine distance.
- Initial geographic bearing.
- Relative heading calculation.
- Cardinal direction conversion.
- Shortest angular difference.

Use a mean Earth radius of approximately 6,371 kilometers for Haversine calculations.

Internal distance values should use meters.

Correctly handle:

- Identical coordinates.
- Negative bearings.
- Crossing the international date line.
- High-latitude locations.
- Invalid coordinates.
- Heading wraparound.
- Undefined bearings for coincident or antipodal points.

Include unit tests with independently verifiable expected values.

Do not place navigation mathematics directly inside SwiftUI views.

## 7. Waypoint Management

Implement persistent waypoint management using SwiftData.

### Waypoint model

A waypoint should contain:

- Unique UUID.
- Name.
- Optional description.
- Latitude.
- Longitude.
- Optional altitude.
- Category.
- Creation date.
- Last modification date.
- Favorite status.
- Optional recorded GPS accuracy.

### Waypoint categories

- Camp
- Vehicle
- Water source
- Shelter
- Landmark
- Trailhead
- Point of interest
- Hazard
- Custom

Each category should have a corresponding SF Symbol and semantic color.

### Waypoints screen

Implement:

- List of saved waypoints.
- Search by name.
- Category filtering.
- Favorites filter.
- Sorting by name, distance, and creation date.
- Distance from current location when available.
- Empty state.
- Swipe-to-delete.
- Confirmation before deletion.
- Waypoint detail screen.

### Waypoint creation and editing

Allow users to:

- Save their current location.
- Manually enter coordinates.
- Select a category.
- Enter a name and description.
- Edit existing waypoints.
- Mark waypoints as favorites.
- Select a waypoint as the active navigation destination.
- Share waypoint coordinates using the native share sheet.

Use a sheet containing a SwiftUI Form for creation and editing.

Validate all inputs:

- Latitude between -90 and 90.
- Longitude between -180 and 180.
- Nonempty name.
- Finite numeric values.
- No corrupted or incomplete records.

The active waypoint selection should persist after application termination.

If an active waypoint is deleted, clear the active destination safely.

## 8. Field Tools

Create a dedicated Field Tools screen containing reusable instrument cards.

### 8.1. Altimeter

Display:

- Current GPS altitude.
- Vertical accuracy.
- Relative altitude from a user-defined starting point, when supported.
- Reset reference altitude action.

Use CoreLocation for absolute altitude and CoreMotion relative altitude when available.

Clearly differentiate between GPS altitude and relative barometric altitude.

### 8.2. Barometer

Use `CMAltimeter` to obtain atmospheric pressure.

Display:

- Atmospheric pressure in hPa.
- Relative altitude changes when available.
- Recent pressure history.
- Pressure trend.
- Simple line chart using Swift Charts.

Convert pressure units correctly from kPa to hPa.

Collect a bounded history to avoid unbounded memory usage.

Display a clear unsupported-device state when the sensor is unavailable.

Do not interpret pressure trends as reliable weather forecasts.

### 8.3. Daylight calculator

Calculate sunrise and sunset times locally using an astronomical algorithm.

The calculation must work without a network request.

Display:

- Today's sunrise.
- Today's sunset.
- Time remaining until sunset when the sun is above the horizon.
- Time until the next sunrise when the sun is below the horizon.
- Total daylight duration.
- Visual daylight progress indicator.

Account for:

- Geographic coordinates.
- Current date.
- Time zone.
- Daylight saving time.
- Polar day.
- Polar night.

Use the device time zone for display, label it clearly, and keep astronomical calculations independent from local time-zone formatting.

Document the chosen astronomical algorithm and its limitations.

Include unit tests for representative dates, geographic locations, and polar conditions.

Sunrise and sunset calculations should be presented as estimates, not guaranteed safety information.

### 8.4. Flashlight and visual SOS signal

Use AVFoundation to control the device torch.

Implement:

- Continuous flashlight mode.
- Adjustable intensity when supported.
- Visual SOS Morse signal.
- Start and stop controls.

SOS pattern:

- Three short flashes.
- Three long flashes.
- Three short flashes.

Use correct Morse timing ratios.

The signal must be cancellable immediately.

Turn off the torch when:

- The user stops the signal.
- The application enters the background.
- The relevant view disappears.
- An unrecoverable hardware error occurs.

Do not implement extremely rapid strobe effects.

Handle unsupported hardware and unavailable torch states gracefully.

Clearly state that this feature is a visual signal and does not contact emergency services.

## 9. Offline Survival Guide

Implement a searchable, bundled offline reference library.

Store guide content in local JSON files included in the application bundle.

### Categories

- Navigation
- Emergency communication
- Shelter
- Water safety
- Cold weather
- Hot weather
- Outdoor hazards
- First aid basics
- Preparation and equipment

### Guide functionality

- Browse categories.
- Search article titles and content.
- Open article detail views.
- Bookmark articles.
- Display bookmarked articles.
- Persist bookmarks locally.
- Support readable typography and structured content.

Every article should contain:

- Unique identifier.
- Title.
- Category.
- Short summary.
- Structured sections.
- Relevant warnings.
- Source references.

Keep medical and survival content conservative, concise, and based on authoritative guidance.

Do not invent medical procedures, treatment recommendations, or source references.

If source content cannot be verified, use clearly labelled placeholder content requiring review rather than presenting it as authoritative advice.

The guide must not encourage users to replace professional emergency assistance with the application.

## 10. App Intents and Siri Shortcuts

Implement at least one fully functional App Intent, as this is a mandatory academic requirement.

Prefer implementing three App Intents.

### SaveCurrentLocationIntent

- Obtain the current location if permissions and system execution context allow.
- Accept a waypoint name as a parameter.
- Save the waypoint into the same persistent SwiftData store used by the application.
- Return a confirmation containing the waypoint name.
- Handle unavailable, inaccurate, or stale location data.
- Never save fabricated coordinates.
- If foreground interaction is required, open the application or communicate that requirement.

Example shortcut phrase:

"Mark my location with LastSignal."

### DistanceToWaypointIntent

- Allow the user to select a saved waypoint.
- Obtain the current location when possible.
- Calculate the straight-line distance.
- Return a human-readable response.

Example response:

"Your camp is approximately 1.24 kilometers away in a straight line."

### GetRemainingDaylightIntent

- Obtain the current location.
- Calculate the next relevant sunrise or sunset.
- Return a human-readable daylight estimate.

Implement `AppShortcutsProvider` so supported actions are discoverable in Apple's Shortcuts application.

Use AppEntity and EntityQuery for waypoint selection where appropriate.

Do not create a separate ephemeral database for App Intents.

Verify that actions operate on the same persistent data as the main application.

If all three intents cannot be implemented reliably, prioritize one complete, tested intent over multiple broken implementations.

## 11. Settings

Implement a settings screen containing:

- Metric or imperial measurement units.
- Haptic feedback toggle.
- Compass reference preference: true or magnetic north.
- Coordinate display format.
- Application information.
- Privacy information.
- Sensor availability information.
- Reset preferences.
- Safety disclaimer.

Persist simple preferences using `@AppStorage` or an appropriately structured UserDefaults abstraction.

Use one consistent internal unit system and convert values only for presentation.

Location data must remain on the device unless the user explicitly shares it.

## 12. Architecture

Use a lightweight, feature-oriented architecture with clear separation between:

- Data models.
- SwiftUI views.
- Observable state.
- Sensor services.
- Persistence.
- Mathematical utilities.
- App Intents.

Avoid unnecessary enterprise architecture, excessive abstraction, and premature optimization.

Suggested project structure:

```text
LastSignal/
├── App/
│   ├── LastSignalApp.swift
│   └── RootTabView.swift
├── Models/
│   ├── Waypoint.swift
│   ├── WaypointCategory.swift
│   ├── GuideArticle.swift
│   ├── GuideBookmark.swift
│   └── PressureReading.swift
├── Features/
│   ├── Navigation/
│   │   ├── NavigateView.swift
│   │   ├── CompassView.swift
│   │   └── NavigationViewModel.swift
│   ├── Waypoints/
│   │   ├── WaypointsView.swift
│   │   ├── WaypointDetailView.swift
│   │   └── WaypointEditorView.swift
│   ├── FieldTools/
│   │   ├── FieldToolsView.swift
│   │   ├── AltimeterView.swift
│   │   ├── BarometerView.swift
│   │   ├── DaylightView.swift
│   │   └── FlashlightView.swift
│   ├── SurvivalGuide/
│   │   ├── GuideView.swift
│   │   └── ArticleDetailView.swift
│   └── Settings/
│       └── SettingsView.swift
├── Services/
│   ├── LocationService.swift
│   ├── AltimeterService.swift
│   ├── TorchService.swift
│   ├── GuideService.swift
│   └── PersistenceService.swift
├── Utilities/
│   ├── NavigationMath.swift
│   ├── SolarCalculator.swift
│   └── MeasurementFormatter.swift
├── Components/
│   ├── InstrumentCard.swift
│   ├── StatusIndicator.swift
│   └── SectionHeader.swift
├── DesignSystem/
│   ├── AppTheme.swift
│   └── AppTypography.swift
├── Intents/
│   ├── SaveCurrentLocationIntent.swift
│   ├── DistanceToWaypointIntent.swift
│   ├── GetRemainingDaylightIntent.swift
│   └── LastSignalShortcuts.swift
├── Resources/
│   ├── Assets.xcassets
│   └── survival-guide.json
├── LastSignalTests/
├── LastSignalUITests/
├── PRD.md
├── REVIEW.md
└── README.md
```

This structure is a guideline. Adjust it when technically justified and document significant architectural decisions.

## 13. Sensor Management and Privacy

Create centralized sensor services using modern `@Observable` state management.

Location services must expose:

- Authorization status.
- Latest valid location.
- Latest heading.
- Sensor availability.
- Update status.
- Recoverable errors.

Requirements:

- Request only necessary permissions.
- Request location access when in use.
- Do not require background location tracking.
- Include appropriate usage descriptions in project configuration.
- Explain why permissions are required.
- Handle denied and restricted permissions.
- Avoid starting duplicate sensor subscriptions.
- Stop unnecessary sensor updates to preserve battery.
- Use appropriate location accuracy.
- Respect Swift concurrency and actor isolation.
- Do not block the main thread.

Use protocols or lightweight dependency injection where useful to enable deterministic tests.

Provide clearly labelled simulated sensor data for SwiftUI previews and development demonstrations.

Never silently replace real unavailable sensor data with simulated measurements in production.

## 14. Error Handling

Implement explicit states for:

- Loading.
- Permission required.
- Permission denied.
- Sensor unsupported.
- GPS unavailable.
- GPS signal inaccurate.
- Stale location data.
- Missing waypoint.
- Empty database.
- Invalid input.
- Persistence failure.
- Hardware failure.

Never use force unwraps for ordinary application logic.

Avoid silently swallowing errors.

Present understandable user-facing messages and appropriate recovery actions.

## 15. Offline-First Requirements

The following functionality must work without an internet connection:

- Compass.
- GPS coordinates, when satellite or other location fixes are available.
- Waypoint storage and management.
- Waypoint distance calculations.
- Waypoint direction calculations.
- Altimeter.
- Barometer on supported devices.
- Sunrise and sunset calculations.
- Flashlight.
- Visual SOS signal.
- Survival guide.
- Settings.

Do not use external APIs for mandatory functionality.

Do not add MapKit or downloadable offline maps to the initial implementation.

The application should remain useful when no map tiles or network services are available.

## 16. Testing

Create meaningful automated unit tests for:

### Navigation mathematics

- Haversine distance.
- Identical coordinates.
- Known geographic distances.
- Initial bearing.
- Relative heading.
- Angle normalization.
- Cardinal direction conversion.
- Crossing the international date line.
- High-latitude coordinates.

### Solar calculations

- Sunrise and sunset ordering.
- Daylight duration.
- Representative summer and winter dates.
- Time-zone-independent astronomical calculations.
- Polar day and polar night.

### Persistence

- Waypoint creation.
- Editing.
- Deletion.
- Favorites.
- Active waypoint management.
- Bookmark persistence.
- Fetching waypoints through shared persistence.

### Validation

- Invalid latitude.
- Invalid longitude.
- Empty names.
- Invalid numerical values.
- Unavailable sensor measurements.

Use in-memory SwiftData containers for isolated persistence tests.

Include basic UI tests where practical.

Provide a manual testing checklist for hardware-dependent features that cannot be reliably tested in the iOS simulator.

## 17. Acceptance Criteria

The project is considered complete when:

- The Xcode project builds successfully.
- The application launches without crashing.
- All four main tabs are functional.
- The compass responds to real heading updates on supported hardware.
- GPS coordinates are displayed when available.
- Permission denial does not crash the application.
- Users can create, edit, search, favorite, and delete waypoints.
- Waypoints survive application termination and relaunch.
- Users can select an active waypoint.
- Active waypoint selection survives application relaunch.
- Distance and direction calculations are correct.
- Deleting the active waypoint clears navigation safely.
- Sunrise and sunset calculations work offline.
- Unsupported hardware is handled gracefully.
- Flashlight and SOS functions stop safely.
- Survival articles are available without internet.
- Bookmarks persist.
- Settings persist.
- At least one functional App Intent is discoverable in Shortcuts.
- App Intents use the application's actual persistent data.
- Core functionality works in airplane mode, subject to sensor availability.
- Automated tests pass in an available supported test environment.
- The application contains no placeholder buttons or nonfunctional mandatory screens.
- Documentation is complete.

## 18. Academic Documentation

Create the following documentation files.

### README.md

Include:

- Application overview.
- Feature list.
- Screenshots if available.
- Installation instructions.
- Xcode requirements.
- Supported iOS versions.
- Architecture overview.
- Frameworks used.
- Instructions for running tests.
- Instructions for testing on a physical iPhone.
- Instructions for accessing App Shortcuts.
- Known limitations.
- Privacy considerations.
- Safety disclaimer.

### PRD.md

Save this product specification in the repository.

Keep the implemented feature scope consistent with the PRD.

### REVIEW.md

Create an academic code review document containing:

- Architectural decisions made by the coding agent.
- Reasons for those decisions.
- Alternatives considered.
- Changes made to the original specification.
- Problems discovered during implementation.
- How those problems were addressed.
- Tests performed by the agent.
- Actual build and test results.
- Known limitations.
- Areas requiring physical-device verification.
- Areas requiring student review.
- Suggested questions for the academic defense.

Do not fabricate student verification, test results, or hardware testing.

Clearly distinguish between completed checks and checks that still need to be performed manually.

## 19. Implementation Strategy

Work incrementally in the following order.

### Phase 1 — Foundation

- Inspect the existing repository.
- Create or configure the Xcode project.
- Establish the application structure.
- Create the design system.
- Implement tab navigation.
- Create SwiftData models and persistent storage.

### Phase 2 — Core Navigation

- Implement location and heading services.
- Implement navigation mathematics.
- Build the custom compass.
- Implement waypoint management.
- Implement active waypoint navigation.

### Phase 3 — Field Tools

- Implement altitude measurements.
- Implement atmospheric pressure measurements.
- Implement offline daylight calculations.
- Implement flashlight and visual SOS functionality.

### Phase 4 — Survival Guide and Settings

- Implement bundled guide content.
- Implement search and bookmarks.
- Implement persistent settings.

### Phase 5 — App Intents

- Implement functional App Intents.
- Register App Shortcuts.
- Verify shared persistence.
- Handle permissions and execution-context limitations.

### Phase 6 — Quality Assurance

- Implement unit tests.
- Run all available build and test checks.
- Resolve compiler errors.
- Resolve concurrency issues.
- Review permission handling.
- Review persistence behavior.
- Review sensor lifecycle management.
- Polish the interface.
- Complete documentation.

## 20. Scope Control

Prioritize a fully working application over an excessive feature count.

Mandatory MVP:

- Custom compass.
- GPS coordinates.
- Persistent waypoints.
- Distance and bearing calculations.
- Offline daylight calculator.
- Offline survival guide.
- Settings.
- At least one working App Intent.

Secondary features:

- Barometer history.
- Relative altimeter.
- Flashlight and SOS.
- Additional App Intents.
- Additional UI polish.

If implementation constraints arise, complete the mandatory MVP before expanding secondary functionality.

Do not add unrelated features such as social networking, authentication, cloud synchronization, AI chatbots, or online maps.

## 21. Agent Operating Instructions

Act as a senior iOS software engineer responsible for implementing this project.

Do not merely describe the implementation. Create the actual project files and functional source code in the repository.

Before implementation:

- Inspect existing files.
- Inspect available development tools.
- Identify the current Xcode and Swift environment.
- Determine whether an Xcode project already exists.
- Establish a concise implementation plan.

During implementation:

- Preserve existing unrelated files.
- Use clear and descriptive naming.
- Keep views reasonably small.
- Separate business logic from presentation.
- Avoid unnecessary dependencies.
- Follow Swift API Design Guidelines.
- Prefer readable code over clever code.
- Document nontrivial mathematical algorithms.
- Make incremental, verifiable changes.
- Build and test after significant implementation stages when the environment supports it.
- Fix errors instead of suppressing them.
- Document deviations from this specification.
- Do not introduce fake functionality.

If the environment does not provide macOS or Xcode:

- Still create complete Swift source files and a valid Xcode project structure.
- Perform all checks that are available.
- Clearly document that an iOS build could not be verified.
- Provide exact instructions for building and testing on macOS.
- Never claim successful compilation without actually compiling.

Make reasonable implementation decisions independently. Ask for clarification only when a genuinely blocking decision cannot be resolved from this specification.

At the end, provide:

1. Summary of implemented features.
2. Project architecture.
3. Build and test results.
4. Known limitations.
5. Remaining manual verification tasks.
6. Instructions for launching the application.
7. Important implementation decisions suitable for the academic defense.

Begin by inspecting the repository, then implement the application.
