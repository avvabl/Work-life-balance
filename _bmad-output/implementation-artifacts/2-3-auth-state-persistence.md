# Story 2.3: Auth State Persistence

Status: ready-for-dev

## Story

As an employee,
I want the app to remember my sign-in session across launches,
so that I do not have to re-authenticate every time I open the app.

## Acceptance Criteria (BDD)

### AC1: Firebase Auth State Persists Across App Launches
**Given** the user has previously signed in successfully (Story 2-1)
**When** the user terminates and relaunches the app
**Then** Firebase Auth SDK automatically restores the auth session from the Keychain
**And** `Auth.auth().currentUser` is non-nil after restoration
**And** no sign-in screen is displayed

### AC2: Auth State Listener Drives Navigation
**Given** the `AuthService` has an active auth state listener
**When** the app launches and Firebase Auth restores (or does not restore) the session
**Then** the `authStateChanges()` stream emits the current user (or nil)
**And** `ContentView` observes the stream and routes accordingly:
  - Non-nil user -> navigate to Dashboard
  - Nil user -> navigate to SignInView

### AC3: Loading Screen Shown While Checking Auth
**Given** the app is launching
**When** the auth state has not yet been determined (Firebase is still initializing)
**Then** a loading/splash screen is displayed with a progress indicator
**And** the loading screen is shown for no longer than necessary (disappears as soon as auth state is resolved)
**And** neither the SignInView nor the Dashboard is visible during the loading phase

### AC4: Token Refresh After Restoration
**Given** the user's session is restored from Keychain
**When** the auth state listener fires with a valid user
**Then** the app calls `user.getIDTokenResult(forcingRefresh: false)` to obtain the current token
**And** custom claims (role) are available from the token result
**And** if the token is expired, Firebase SDK automatically refreshes it in the background

### AC5: Corrupted/Expired Session Handling
**Given** the user had a valid session but it has been revoked server-side or the refresh token is invalid
**When** the app attempts to restore the session
**Then** Firebase Auth detects the invalid state
**And** `Auth.auth().currentUser` becomes nil
**And** the auth state listener emits nil
**And** the user is directed to the SignInView
**And** no crash or unhandled error occurs

## Tasks / Subtasks

- [ ] Task 1: Verify Firebase Auth persistence configuration (AC: 1)
  - [ ] 1.1: Confirm that NO explicit persistence configuration is set in code. Firebase iOS SDK defaults to Keychain persistence, which is the correct behavior. Do NOT call `Auth.auth().useUserAccessGroup()` or any persistence override unless multi-app Keychain sharing is needed.
  - [ ] 1.2: Verify that `FirebaseApp.configure()` is called in `AppDelegate.didFinishLaunchingWithOptions` (from Story 1-2) BEFORE any `Auth.auth()` calls.

- [ ] Task 2: Enhance AuthService with auth state listener (AC: 2, 4)
  - [ ] 2.1: Update `ios/WorkLifeBalance/Services/AuthService.swift` to add a persistent auth state listener:
    ```swift
    import Foundation
    import Observation
    import FirebaseAuth
    import GoogleSignIn

    @Observable
    final class AuthService: AuthServiceProtocol, @unchecked Sendable {
        // MARK: - Observable State

        /// The current authenticated user, updated by
        /// the auth state listener.
        private(set) var currentUserSnapshot: User?

        /// Whether the initial auth check has completed.
        private(set) var isAuthResolved = false

        // MARK: - Private

        private var authStateHandle: AuthStateDidChangeListenerHandle?

        // MARK: - Lifecycle

        init() {
            startAuthStateListener()
        }

        deinit {
            if let handle = authStateHandle {
                Auth.auth().removeStateDidChangeListener(handle)
            }
        }

        // MARK: - Auth State Listener

        private func startAuthStateListener() {
            authStateHandle = Auth.auth()
                .addStateDidChangeListener { [weak self] _, firebaseUser in
                    guard let self else { return }
                    if let firebaseUser {
                        self.currentUserSnapshot =
                            self.mapFirebaseUser(firebaseUser)
                        self.refreshTokenClaims(
                            for: firebaseUser
                        )
                    } else {
                        self.currentUserSnapshot = nil
                    }
                    self.isAuthResolved = true
                }
        }

        /// Fetches the ID token result to populate
        /// custom claims (role). Non-blocking.
        private func refreshTokenClaims(
            for firebaseUser: FirebaseAuth.User
        ) {
            Task {
                do {
                    let tokenResult = try await firebaseUser
                        .getIDTokenResult(forcingRefresh: false)
                    let role = tokenResult.claims["role"]
                        as? String
                    if let role,
                       let userRole = UserRole(rawValue: role) {
                        self.currentUserSnapshot = User(
                            id: firebaseUser.uid,
                            email: firebaseUser.email ?? "",
                            displayName:
                                firebaseUser.displayName ?? "",
                            role: userRole
                        )
                    }
                } catch {
                    // Token refresh failed; keep existing
                    // user with default role. Firebase SDK
                    // will retry automatically.
                }
            }
        }

        var currentUser: User? {
            get async {
                currentUserSnapshot
            }
        }

        // ... signInWithGoogle(), signOut(),
        // authStateChanges(), mapFirebaseUser()
        // remain from Story 2-1
    }
    ```

- [ ] Task 3: Update ContentView for three-state routing (AC: 2, 3)
  - [ ] 3.1: Edit `ios/WorkLifeBalance/Views/ContentView.swift`:
    ```swift
    import SwiftUI

    /// Root view with three-state routing:
    /// 1. Loading (auth not yet resolved)
    /// 2. SignInView (not authenticated)
    /// 3. Dashboard (authenticated)
    struct ContentView: View {
        @Environment(ServiceContainer.self) private var services

        var body: some View {
            Group {
                if !services.authService.isAuthResolved {
                    LoadingView()
                } else if services.authService
                    .currentUserSnapshot != nil {
                    DashboardPlaceholderView()
                } else {
                    SignInView(
                        authService: services.authService
                    )
                }
            }
            .animation(
                .easeInOut(duration: 0.3),
                value: services.authService.isAuthResolved
            )
        }
    }
    ```
    **Note:** This approach relies on `AuthService` being `@Observable` and `ServiceContainer` exposing it. The `isAuthResolved` and `currentUserSnapshot` properties drive SwiftUI reactivity automatically through the Observation framework. No explicit `@State` or `.task` is needed for auth observation -- the `@Observable` macro handles it.

- [ ] Task 4: Create LoadingView (AC: 3)
  - [ ] 4.1: Create `ios/WorkLifeBalance/Views/Auth/LoadingView.swift`:
    ```swift
    import SwiftUI

    /// Splash/loading screen shown while Firebase Auth
    /// determines the initial authentication state.
    struct LoadingView: View {
        var body: some View {
            VStack(spacing: 24) {
                Image(systemName: "briefcase.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.accent)

                ProgressView()
                    .controlSize(.large)

                Text("WorkLifeBalance")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
        }
    }

    #Preview {
        LoadingView()
    }
    ```

- [ ] Task 5: Update AuthServiceProtocol if needed (AC: 2)
  - [ ] 5.1: Review `ios/WorkLifeBalance/Services/AuthServiceProtocol.swift`. If the protocol does not expose `isAuthResolved` and `currentUserSnapshot`, add them or adjust the pattern. Options:
    - **Option A (Recommended):** Keep the protocol minimal (`signInWithGoogle`, `signOut`, `authStateChanges`). Have `ContentView` access `AuthService` directly (not via protocol) for observable properties. The protocol is for testing; the concrete type is for SwiftUI observation.
    - **Option B:** Add `isAuthResolved: Bool { get }` and `currentUserSnapshot: User? { get }` to the protocol.
  - [ ] 5.2: If using Option A, update `ServiceContainer` to expose `authService` as the concrete `AuthService` type (not the protocol) so SwiftUI observation works.

- [ ] Task 6: Update StubAuthService for previews and tests (AC: 3)
  - [ ] 6.1: Edit `ios/WorkLifeBalance/Services/Stubs/StubAuthService.swift` to support the loading/resolved states:
    ```swift
    import Foundation
    import Observation

    @Observable
    final class StubAuthService: AuthServiceProtocol,
        @unchecked Sendable {
        var currentUserSnapshot: User?
        var isAuthResolved: Bool

        init(
            isAuthenticated: Bool = false,
            isResolved: Bool = true
        ) {
            self.isAuthResolved = isResolved
            self.currentUserSnapshot = isAuthenticated
                ? User(
                    id: "stub-uid",
                    email: "stub@example.com",
                    displayName: "Stub User",
                    role: .employee
                )
                : nil
        }

        var currentUser: User? {
            get async { currentUserSnapshot }
        }

        func signInWithGoogle() async throws -> User {
            let user = User(
                id: "stub-uid",
                email: "stub@example.com",
                displayName: "Stub User",
                role: .employee
            )
            currentUserSnapshot = user
            return user
        }

        func signOut() async throws {
            currentUserSnapshot = nil
        }

        func authStateChanges() -> AsyncStream<User?> {
            AsyncStream { continuation in
                continuation.yield(currentUserSnapshot)
            }
        }
    }
    ```

- [ ] Task 7: Manual verification (AC: 1, 2, 3, 4, 5)
  - [ ] 7.1: Build and run on simulator
  - [ ] 7.2: Sign in with Google (from Story 2-1)
  - [ ] 7.3: Terminate the app (not just background) via simulator
  - [ ] 7.4: Relaunch -- verify loading screen appears briefly, then Dashboard loads
  - [ ] 7.5: Verify no sign-in screen flashes during restoration
  - [ ] 7.6: In Firebase Console, disable the test user's account
  - [ ] 7.7: Relaunch app -- verify user is eventually directed to SignInView (may require token expiry)

## Dev Notes

- **Firebase Auth Persistence is Automatic:** The Firebase iOS SDK persists auth state to the device Keychain by default. There is NO configuration needed to enable this. Do NOT set `Auth.auth().shareAuthStateAcrossDevices` or any other persistence-related setting.
- **Auth State Listener Timing:** `Auth.auth().addStateDidChangeListener` fires immediately with the current state (restored or nil) and then again on every subsequent change. The first callback is the "resolution" event that drives `isAuthResolved`.
- **@Observable and SwiftUI Reactivity:** Because `AuthService` uses `@Observable`, any SwiftUI view that reads `currentUserSnapshot` or `isAuthResolved` will automatically re-render when those properties change. No `@Published`, `@StateObject`, or `objectWillChange` is needed.
- **Protocol vs Concrete Type for Observation:** SwiftUI's observation system works with the concrete `@Observable` class, not with protocols. If `ContentView` accesses `authService` through a protocol type, the `@Observable` tracking will NOT work. Solution: either expose the concrete type in `ServiceContainer`, or use the `authStateChanges()` async stream approach instead.
- **Token Claims Refresh:** `getIDTokenResult(forcingRefresh: false)` returns the cached token if it is still valid (not expired). Firebase automatically refreshes expired tokens. Only use `forcingRefresh: true` when you know claims have changed server-side (e.g., after Story 2-2 sets a new role).
- **No Splash Screen XIB:** iOS apps can show a Launch Screen storyboard during cold start. The `LoadingView` here is a SwiftUI view shown AFTER the launch screen, while Firebase resolves auth state (typically <500ms). This is different from the LaunchScreen.storyboard.
- **Thread Safety:** The auth state listener callback fires on an arbitrary thread. Since `AuthService` is `@Observable` and properties are read by SwiftUI on the main thread, updates to `currentUserSnapshot` and `isAuthResolved` should ideally happen on the main actor. Firebase's `addStateDidChangeListener` calls back on the main thread by default, so this is handled automatically.

### Project Structure Notes

After completion, modified and new files:

```
ios/WorkLifeBalance/
├── Views/
│   ├── Auth/
│   │   ├── SignInView.swift           (from Story 2-1)
│   │   └── LoadingView.swift          (NEW)
│   └── ContentView.swift              (MODIFIED: three-state routing)
├── Services/
│   ├── AuthService.swift              (MODIFIED: auth state listener + isAuthResolved)
│   ├── AuthServiceProtocol.swift      (POSSIBLY MODIFIED: add observable properties)
│   └── Stubs/
│       └── StubAuthService.swift      (MODIFIED: support resolved/unresolved states)
├── App/
│   └── ServiceContainer.swift         (POSSIBLY MODIFIED: concrete AuthService type)
```

### References

- [Firebase Auth State Persistence (iOS)](https://firebase.google.com/docs/auth/ios/start#listen_for_authentication_state)
- [Firebase ID Token Result](https://firebase.google.com/docs/reference/swift/firebaseauth/api/reference/Classes/AuthDataResult)
- [Apple: Observation framework](https://developer.apple.com/documentation/observation)
- [Firebase Auth - Keychain persistence](https://firebase.google.com/docs/auth/ios/start#sign_in_a_user)

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
