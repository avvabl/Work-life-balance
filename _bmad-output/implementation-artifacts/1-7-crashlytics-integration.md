# Story 1.7: Crashlytics Integration

Status: ready-for-dev

## Story

As a developer,
I want Crashlytics integrated for client crash reporting,
so that I can monitor app stability.

## Acceptance Criteria (BDD)

### AC1: FirebaseCrashlytics SDK Added via SPM
**Given** the Xcode project for WorkLifeBalance
**When** I inspect the Swift Package Manager dependencies
**Then** `FirebaseCrashlytics` is included as a dependency from the `firebase-ios-sdk` package (should already be present from Story 1-2)
And the `FirebaseCrashlytics` library is linked to the `WorkLifeBalance` target

### AC2: Crashlytics Initialized in App Startup
**Given** the app launches on an iPhone or iPad
**When** `WorkLifeBalanceApp.swift` executes its initialization
**Then** `FirebaseApp.configure()` is called (already from Story 1-2)
And Crashlytics is automatically initialized as part of the Firebase SDK startup
And Crashlytics collection is conditionally enabled based on build configuration:
- DEBUG builds: Crashlytics collection can be disabled (optional, configurable)
- RELEASE builds: Crashlytics collection is always enabled

### AC3: dSYM Upload Configured in Build Phases
**Given** the Xcode project build settings
**When** I inspect the Build Phases for the `WorkLifeBalance` target
**Then** a "Run Script" build phase exists named "Upload dSYMs to Crashlytics"
And the script path is: `"${BUILD_DIR%/Build/*}/SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/run"`
And the script has the following Input Files:
- `${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}`
- `${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}/Contents/Resources/DWARF/${PRODUCT_NAME}`
- `${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}/Contents/Info.plist`
- `$(TARGET_BUILD_DIR)/$(INFOPLIST_PATH)`
And the build setting `DEBUG_INFORMATION_FORMAT` is set to `dwarf-with-dsym` for all build configurations

### AC4: Test Crash Can Be Triggered and Appears in Firebase Console
**Given** the app is running in a DEBUG build on an iPhone or iPad
**When** a debug-only test crash button is tapped
**Then** the app crashes with a `fatalError("Test crash for Crashlytics")`
And upon relaunch, the crash report is uploaded to Crashlytics
And the crash appears in the Firebase Console Crashlytics dashboard with a symbolicated stack trace

### AC5: Works on Both iPhone and iPad
**Given** the Crashlytics integration is complete
**When** the app runs on an iPhone device/simulator
**Then** Crashlytics initializes and reports crashes correctly
**And Given** the app runs on an iPad device/simulator
**When** a crash occurs
**Then** the crash report is uploaded and visible in Firebase Console with the correct device type indicated

## Tasks / Subtasks

- [ ] Task 1: Verify FirebaseCrashlytics SPM dependency (AC: 1)
  - [ ] 1.1: Open `ios/WorkLifeBalance.xcodeproj` (or `.xcworkspace`) and navigate to Package Dependencies
  - [ ] 1.2: Confirm `firebase-ios-sdk` package is present (added in Story 1-2)
  - [ ] 1.3: Confirm `FirebaseCrashlytics` library product is linked to the `WorkLifeBalance` target under "Frameworks, Libraries, and Embedded Content"
  - [ ] 1.4: If `FirebaseCrashlytics` is not linked, add it from the existing `firebase-ios-sdk` package dependency

- [ ] Task 2: Initialize Crashlytics in `WorkLifeBalanceApp.swift` (AC: 2)
  - [ ] 2.1: Add `import FirebaseCrashlytics` to `ios/WorkLifeBalance/App/WorkLifeBalanceApp.swift`
  - [ ] 2.2: After `FirebaseApp.configure()` (already present from Story 1-2), add Crashlytics configuration:
    ```swift
    #if DEBUG
    Crashlytics.crashlytics().setCrashlyticsCollectionEnabled(false)
    #endif
    ```
  - [ ] 2.3: Optionally add a custom key for environment tracking:
    ```swift
    Crashlytics.crashlytics().setCustomValue("debug", forKey: "environment")
    ```

- [ ] Task 3: Configure dSYM upload build phase (AC: 3)
  - [ ] 3.1: In Xcode, select the `WorkLifeBalance` target, go to Build Phases
  - [ ] 3.2: Add a new "Run Script" phase and name it "Upload dSYMs to Crashlytics"
  - [ ] 3.3: Place this phase AFTER the "Embed Frameworks" phase (near the end of build phases)
  - [ ] 3.4: Set the shell to `/bin/sh`
  - [ ] 3.5: Set the script content to:
    ```bash
    "${BUILD_DIR%/Build/*}/SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/run"
    ```
  - [ ] 3.6: Add Input Files:
    - `${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}`
    - `${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}/Contents/Resources/DWARF/${PRODUCT_NAME}`
    - `${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}/Contents/Info.plist`
    - `$(TARGET_BUILD_DIR)/$(INFOPLIST_PATH)`
  - [ ] 3.7: Verify `DEBUG_INFORMATION_FORMAT` build setting is `dwarf-with-dsym` for Debug, Staging, and Release configurations (Xcode default for Release; may need to change for Debug)
  - [ ] 3.8: Uncheck "Based on dependency analysis" to ensure the script runs on every build (recommended for dSYM uploads)

- [ ] Task 4: Create debug-only test crash button (AC: 4)
  - [ ] 4.1: Create a new SwiftUI view file at `ios/WorkLifeBalance/Views/Debug/CrashTestView.swift`
  - [ ] 4.2: Implement the view with a button that triggers `fatalError("Test crash for Crashlytics")`:
    ```swift
    import SwiftUI

    #if DEBUG
    struct CrashTestView: View {
        var body: some View {
            VStack(spacing: AppConstants.Spacing.medium) {
                Text("Crashlytics Test")
                    .font(.headline)

                Button("Trigger Test Crash") {
                    fatalError("Test crash for Crashlytics")
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            }
            .padding()
        }
    }
    #endif
    ```
  - [ ] 4.3: Add conditional navigation to this view from the main app (DEBUG only):
    ```swift
    #if DEBUG
    NavigationLink("Debug: Crash Test") {
        CrashTestView()
    }
    #endif
    ```
  - [ ] 4.4: Wrap all references in `#if DEBUG` / `#endif` to ensure it never appears in release builds

- [ ] Task 5: Verify crash reports in Firebase Console (AC: 4, 5)
  - [ ] 5.1: Build and run the app on an iPhone simulator in Debug mode (temporarily enable Crashlytics collection for testing)
  - [ ] 5.2: Trigger the test crash via the debug button
  - [ ] 5.3: Relaunch the app to allow the crash report to upload
  - [ ] 5.4: Check Firebase Console > Crashlytics for the crash report
  - [ ] 5.5: Verify the stack trace is symbolicated (not just memory addresses)
  - [ ] 5.6: Repeat on an iPad simulator to confirm cross-device compatibility
  - [ ] 5.7: After verification, restore `setCrashlyticsCollectionEnabled(false)` for DEBUG builds

## Dev Notes

- **Crashlytics Auto-Initialization:** Once `FirebaseCrashlytics` is linked and `FirebaseApp.configure()` is called, Crashlytics is automatically initialized. There is no separate `Crashlytics.configure()` call needed.
- **dSYM Upload is Critical:** Without dSYM files, crash reports in the Firebase Console will show unsymbolicated memory addresses instead of readable function names, file names, and line numbers. The Run Script build phase handles this automatically.
- **SPM dSYM Script Path:** When using Swift Package Manager (not CocoaPods), the Crashlytics upload script is located at: `"${BUILD_DIR%/Build/*}/SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/run"`. This path differs from the CocoaPods path.
- **Debug Build dSYMs:** By default, Xcode uses `dwarf` (not `dwarf-with-dsym`) for Debug builds. You MUST change `DEBUG_INFORMATION_FORMAT` to `dwarf-with-dsym` in the Debug configuration for dSYM upload to work during testing. Path: Build Settings > Build Options > Debug Information Format.
- **Crashlytics Collection in Debug:** Setting `setCrashlyticsCollectionEnabled(false)` in DEBUG prevents local development crashes from polluting the Crashlytics dashboard. When testing Crashlytics itself, temporarily comment out this line or set to `true`.
- **Test Crash Protocol:**
  1. Build and run the app (do NOT run from Xcode debugger; the debugger intercepts crashes)
  2. Stop the debugger, then manually launch the app on the simulator/device
  3. Tap the crash button
  4. Relaunch the app (Crashlytics sends crash reports on the next launch)
  5. Wait a few minutes for the report to appear in Firebase Console
- **Universal App (iPhone + iPad):** Crashlytics works identically on both device families. No special configuration is needed for iPad. The crash report metadata will include the device model.
- **File Placement:** The `CrashTestView.swift` should live in a `Debug/` subfolder to keep debug-only views organized and separate from production views. The entire file is wrapped in `#if DEBUG` so it compiles to nothing in release builds.
- **Swift Coding Standards:**
  - PascalCase for types (`CrashTestView`)
  - camelCase for properties and functions
  - 4-space indentation
  - async/await only (not applicable here but maintain across project)

### Project Structure Notes

- `ios/WorkLifeBalance/App/WorkLifeBalanceApp.swift` - Crashlytics initialization goes here (alongside existing `FirebaseApp.configure()`)
- `ios/WorkLifeBalance/Views/Debug/CrashTestView.swift` - New file for debug crash testing (DEBUG-only)
- The dSYM upload script is configured in the `.xcodeproj` file (Build Phases), not in any Swift source file
- `ios/WorkLifeBalance/Resources/GoogleService-Info.plist` - Required for Crashlytics to know which Firebase project to report to

### References

- [Firebase Crashlytics iOS Setup](https://firebase.google.com/docs/crashlytics/get-started?platform=ios)
- [Firebase Crashlytics dSYM Upload (SPM)](https://firebase.google.com/docs/crashlytics/get-deobfuscated-reports?platform=ios)
- [Source: docs/planning-artifacts/architecture/source-tree.md]
- [Prerequisite: Story 1-2 (Firebase Project Provisioning - SPM dependencies)]

## Dev Agent Record

### Agent Model Used
### Completion Notes List
### File List
