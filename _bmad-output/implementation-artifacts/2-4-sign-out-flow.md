# Story 2.4: Sign-Out Flow

Status: ready-for-dev

## Story

As an employee,
I want to sign out of the app,
so that my session is ended and my account is protected on shared or personal devices.

## Acceptance Criteria (BDD)

### AC1: Sign-Out Button Accessible from Dashboard
**Given** the user is authenticated and on the Dashboard (or any main screen)
**When** they navigate to the profile or settings area
**Then** a "Sign Out" button is visible and tappable

### AC2: Sign-Out Clears Firebase Auth Session
**Given** the user taps the "Sign Out" button
**When** the sign-out operation executes
**Then** `Auth.auth().signOut()` is called successfully
**And** `Auth.auth().currentUser` becomes nil
**And** the auth state listener emits nil

### AC3: Sign-Out Clears Google Sign-In Session
**Given** the user taps the "Sign Out" button
**When** the sign-out operation executes
**Then** `GIDSignIn.sharedInstance.signOut()` is called
**And** the Google session is disconnected so the user must re-select their account on next sign-in

### AC4: Navigation Returns to SignInView
**Given** the sign-out completes successfully (Firebase + Google)
**When** the auth state listener fires with nil
**Then** `ContentView` routes the user back to the `SignInView`
**And** no Dashboard content is visible after sign-out
**And** the transition is smooth (no flash of loading screen or intermediate state)

### AC5: Local Cached Data Cleared on Sign-Out
**Given** the sign-out completes successfully
**When** the sign-out handler finishes
**Then** any locally cached user data (ViewModel state, in-memory caches) is cleared
**And** the next sign-in starts with a clean state
**And** no previous user's data is visible to the next user

### AC6: Sign-Out Error Handling
**Given** the user taps "Sign Out"
**When** `Auth.auth().signOut()` throws an error
**Then** an error alert is presented to the user
**And** the user remains on the current screen
**And** they can retry the sign-out

### AC7: Confirmation Before Sign-Out
**Given** the user taps the "Sign Out" button
**When** the button is tapped
**Then** a confirmation dialog appears asking "Are you sure you want to sign out?"
**And** the user can confirm or cancel
**And** sign-out only proceeds if confirmed

## Tasks / Subtasks

- [ ] Task 1: Ensure AuthService.signOut() is complete (AC: 2, 3)
  - [ ] 1.1: Verify `ios/WorkLifeBalance/Services/AuthService.swift` has a complete `signOut()` method:
    ```swift
    func signOut() async throws {
        do {
            GIDSignIn.sharedInstance.signOut()
            try Auth.auth().signOut()
            // Auth state listener will fire and set
            // currentUserSnapshot = nil automatically
        } catch {
            throw AuthError.signOutFailed(underlying: error)
        }
    }
    ```
    **Note:** `GIDSignIn.sharedInstance.signOut()` is synchronous and does not throw. Call it BEFORE `Auth.auth().signOut()` so even if Firebase sign-out fails, the Google session is cleared.

- [ ] Task 2: Create SettingsView with sign-out button (AC: 1, 7)
  - [ ] 2.1: Create `ios/WorkLifeBalance/Views/Settings/SettingsView.swift`:
    ```swift
    import SwiftUI

    /// Settings screen accessible from the dashboard.
    /// Contains account actions including sign-out.
    struct SettingsView: View {
        @Environment(ServiceContainer.self) private var services
        @Environment(\.dismiss) private var dismiss

        @State private var showSignOutConfirmation = false
        @State private var isSigningOut = false
        @State private var signOutError: String?

        var body: some View {
            List {
                userSection

                accountSection
            }
            .navigationTitle("Settings")
            .confirmationDialog(
                "Sign Out",
                isPresented: $showSignOutConfirmation,
                titleVisibility: .visible
            ) {
                Button("Sign Out", role: .destructive) {
                    Task { await performSignOut() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(
                    "Are you sure you want to sign out?"
                )
            }
            .alert(
                "Sign Out Failed",
                isPresented: .init(
                    get: { signOutError != nil },
                    set: { if !$0 { signOutError = nil } }
                )
            ) {
                Button("Retry") {
                    Task { await performSignOut() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(
                    signOutError ?? "An error occurred."
                )
            }
        }

        // MARK: - Sections

        private var userSection: some View {
            Section("Account") {
                if let user = services.authService
                    .currentUserSnapshot {
                    LabeledContent(
                        "Name",
                        value: user.displayName
                    )
                    LabeledContent(
                        "Email",
                        value: user.email
                    )
                    LabeledContent(
                        "Role",
                        value: user.role.rawValue
                    )
                }
            }
        }

        private var accountSection: some View {
            Section {
                Button(role: .destructive) {
                    showSignOutConfirmation = true
                } label: {
                    HStack {
                        Label(
                            "Sign Out",
                            systemImage:
                                "rectangle.portrait.and.arrow.right"
                        )
                        Spacer()
                        if isSigningOut {
                            ProgressView()
                        }
                    }
                }
                .disabled(isSigningOut)
            }
        }

        // MARK: - Actions

        @MainActor
        private func performSignOut() async {
            isSigningOut = true
            signOutError = nil

            do {
                try await services.authService.signOut()
                // Navigation handled by auth state listener
                // in ContentView -- no explicit dismiss needed
            } catch {
                signOutError = error.localizedDescription
            }

            isSigningOut = false
        }
    }

    #Preview {
        NavigationStack {
            SettingsView()
                .environment(ServiceContainer())
        }
    }
    ```

- [ ] Task 3: Add settings navigation to Dashboard (AC: 1)
  - [ ] 3.1: Edit `ios/WorkLifeBalance/Views/DashboardPlaceholderView.swift` to add a settings navigation link:
    ```swift
    import SwiftUI

    struct DashboardPlaceholderView: View {
        var body: some View {
            NavigationStack {
                VStack {
                    Text("Dashboard")
                        .font(.largeTitle)
                }
                .navigationTitle("Home")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink {
                            SettingsView()
                        } label: {
                            Image(
                                systemName: "gearshape"
                            )
                        }
                    }
                }
            }
        }
    }

    #Preview {
        DashboardPlaceholderView()
            .environment(ServiceContainer())
    }
    ```

- [ ] Task 4: Clear local state on sign-out (AC: 5)
  - [ ] 4.1: Add a `clearLocalState()` method to `ServiceContainer` or create a dedicated cleanup mechanism:
    ```swift
    // In ServiceContainer.swift
    /// Clears all cached data across ViewModels and services.
    /// Called during sign-out to prevent data leakage
    /// between user sessions.
    func clearLocalState() {
        // Clear any ViewModel caches
        // At this stage (Epic 2), there is minimal state.
        // As features are added in later epics, register
        // cleanup handlers here.
    }
    ```
  - [ ] 4.2: Call `clearLocalState()` in `AuthService.signOut()` or from the sign-out handler before Firebase sign-out:
    ```swift
    func signOut() async throws {
        do {
            // Clear local state first
            ServiceContainer.shared?.clearLocalState()

            GIDSignIn.sharedInstance.signOut()
            try Auth.auth().signOut()
        } catch {
            throw AuthError.signOutFailed(underlying: error)
        }
    }
    ```
    **Note:** The exact mechanism for accessing `ServiceContainer` from `AuthService` depends on the DI pattern chosen. Options include: passing a cleanup closure to `AuthService`, having `SettingsView` call cleanup before calling `signOut()`, or using a notification. The simplest approach at this stage: have `SettingsView.performSignOut()` call both `services.clearLocalState()` and `services.authService.signOut()`.

- [ ] Task 5: Update ContentView transition for sign-out (AC: 4)
  - [ ] 5.1: Verify `ios/WorkLifeBalance/Views/ContentView.swift` handles the nil -> SignInView transition smoothly. The existing implementation from Story 2-3 should work because:
    - AuthService auth state listener fires when `Auth.auth().signOut()` is called
    - `currentUserSnapshot` is set to nil
    - `ContentView` observes the change via `@Observable` and switches to `SignInView`
  - [ ] 5.2: Add a transition animation if not already present:
    ```swift
    .animation(
        .easeInOut(duration: 0.3),
        value: services.authService.currentUserSnapshot != nil
    )
    ```

- [ ] Task 6: Manual verification (AC: 1, 2, 3, 4, 5, 6, 7)
  - [ ] 6.1: Build and run on simulator
  - [ ] 6.2: Sign in with Google
  - [ ] 6.3: Navigate to Settings via gear icon in Dashboard toolbar
  - [ ] 6.4: Verify user info (name, email, role) is displayed
  - [ ] 6.5: Tap "Sign Out"
  - [ ] 6.6: Verify confirmation dialog appears
  - [ ] 6.7: Tap "Cancel" -- verify nothing happens
  - [ ] 6.8: Tap "Sign Out" again, then confirm
  - [ ] 6.9: Verify app navigates to SignInView
  - [ ] 6.10: Verify tapping Google Sign-In shows the account picker (not auto-sign-in), confirming the Google session was cleared
  - [ ] 6.11: Terminate and relaunch -- verify SignInView appears (not Dashboard), confirming Firebase session was cleared

## Dev Notes

- **GIDSignIn.signOut() vs GIDSignIn.disconnect():** Use `signOut()`, NOT `disconnect()`. The `signOut()` method clears the local Google session so the user must re-select their account on next sign-in. The `disconnect()` method revokes the app's access entirely and requires re-consent, which is too aggressive for a normal sign-out.
- **Sign-Out Order Matters:** Call `GIDSignIn.sharedInstance.signOut()` BEFORE `Auth.auth().signOut()`. The Google call is synchronous and cannot fail. The Firebase call can throw. This ensures the Google session is always cleared even if Firebase sign-out encounters an issue.
- **Auth State Listener Handles Navigation:** Do NOT manually navigate or dismiss views after sign-out. The existing `ContentView` routing (from Story 2-3) automatically shows `SignInView` when `currentUserSnapshot` becomes nil. This ensures a single source of truth for navigation state.
- **No UserDefaults Cleanup Needed (Yet):** At this stage in the project, no user data is stored in `UserDefaults`. As features are added in later epics, the `clearLocalState()` method should be expanded to clear `UserDefaults` keys, `URLCache`, any file system caches, etc.
- **Confirmation Dialog Pattern:** Use SwiftUI's `.confirmationDialog` (action sheet on iPhone, popover on iPad) rather than `.alert` for destructive actions. This follows Apple HIG for destructive confirmations.
- **Testing Sign-Out Thoroughly:** After sign-out, verify that:
  1. `Auth.auth().currentUser` is nil
  2. The Google account picker appears on next sign-in (not auto-sign-in)
  3. Relaunching the app shows SignInView (not Dashboard)
  4. No previous user data is visible anywhere in the UI
- **iPad Considerations:** On iPad, `confirmationDialog` renders as a popover. Ensure the source button is in a location that makes sense for the popover arrow. The toolbar gear icon works well as an anchor.

### Project Structure Notes

After completion, new and modified files:

```
ios/WorkLifeBalance/
├── Views/
│   ├── Settings/
│   │   └── SettingsView.swift             (NEW)
│   ├── ContentView.swift                  (POSSIBLY MODIFIED: transition animation)
│   └── DashboardPlaceholderView.swift     (MODIFIED: toolbar with settings link)
├── Services/
│   └── AuthService.swift                  (VERIFIED: signOut clears Google + Firebase)
├── App/
│   └── ServiceContainer.swift             (MODIFIED: clearLocalState method)
```

### References

- [Firebase Auth - Sign Out (iOS)](https://firebase.google.com/docs/auth/ios/google-signin#sign_out)
- [Google Sign-In - Sign Out](https://developers.google.com/identity/sign-in/ios/disconnect)
- [Apple HIG: Confirmation Dialogs](https://developer.apple.com/design/human-interface-guidelines/confirmation-dialogs)
- [SwiftUI: confirmationDialog](https://developer.apple.com/documentation/swiftui/view/confirmationdialog(_:ispresented:titlevisibility:actions:message:))

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
