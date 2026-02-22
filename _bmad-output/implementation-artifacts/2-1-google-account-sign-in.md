# Story 2.1: Google Account Sign-In

Status: ready-for-dev

## Story

As an employee,
I want to sign in with my company Google account,
so that I can securely access the WorkLifeBalance app using my existing credentials.

## Acceptance Criteria (BDD)

### AC1: Google Sign-In SDK Integrated via SPM
**Given** the Xcode project from Epic 1 exists
**When** I inspect the Swift Package Manager dependencies
**Then** the `GoogleSignIn` package is added from `https://github.com/google/GoogleSignIn-iOS`
**And** the `GoogleSignIn` and `GoogleSignInSwift` libraries are linked to the app target
**And** the project builds without errors after adding the dependency

### AC2: URL Scheme Configured for Google Sign-In
**Given** the `GoogleService-Info.plist` is present in the project (from Story 1-2)
**When** I inspect the Xcode target's URL Types configuration (Info tab or Info.plist)
**Then** a URL scheme entry exists with the `REVERSED_CLIENT_ID` value from `GoogleService-Info.plist`
**And** the URL scheme follows the format `com.googleusercontent.apps.{CLIENT_ID}`

### AC3: SignInView Displays Google Sign-In Button
**Given** the user is not authenticated
**When** the SignInView is displayed
**Then** a Google Sign-In button is rendered using `GoogleSignInSwift.GoogleSignInButton`
**And** the button is styled appropriately for the app
**And** the view displays the app name/logo above the button
**And** the view does NOT display any email/password fields (Google-only auth)

### AC4: Successful Google Sign-In Flow
**Given** the user is on the SignInView
**When** the user taps the Google Sign-In button
**And** completes the Google OAuth consent flow (selects their Google account)
**Then** a Firebase `AuthCredential` is created from the Google ID token and access token
**And** `Auth.auth().signIn(with: credential)` is called with that credential
**And** the Firebase Auth user is established
**And** the app navigates to the Dashboard screen
**And** no error is shown

### AC5: Sign-In Error Handling
**Given** the user is on the SignInView
**When** the Google Sign-In flow fails (user cancels, network error, invalid token)
**Then** an appropriate error message is displayed on the SignInView
**And** the user remains on the SignInView
**And** the user can retry by tapping the button again
**And** if the user cancels the Google prompt, no error is shown (silent dismissal)

### AC6: AuthService Wraps Firebase Auth and GIDSignIn
**Given** the `AuthServiceProtocol` from Story 1-3 exists
**When** I inspect the `AuthService` implementation
**Then** it conforms to `AuthServiceProtocol`
**And** the `signInWithGoogle()` method orchestrates: GIDSignIn -> Google credential -> Firebase Auth sign-in
**And** the class uses `@Observable` pattern properties for auth state
**And** the implementation handles the `presenting` view controller requirement for `GIDSignIn`

### AC7: AppDelegate Handles Google Sign-In URL
**Given** the `AppDelegate.swift` from Story 1-2 exists
**When** the Google OAuth redirect URL is received by the app
**Then** `AppDelegate` implements `application(_:open:options:)` to handle the callback
**And** the URL is forwarded to `GIDSignIn.sharedInstance.handle(url)`

## Tasks / Subtasks

- [ ] Task 1: Add Google Sign-In SDK via SPM (AC: 1)
  - [ ] 1.1: In Xcode, go to File > Add Package Dependencies
  - [ ] 1.2: Add package URL: `https://github.com/google/GoogleSignIn-iOS`
  - [ ] 1.3: Set version rule to "Up to Next Major Version" (latest 7.x)
  - [ ] 1.4: Add both `GoogleSignIn` and `GoogleSignInSwift` libraries to the `WorkLifeBalance` target
  - [ ] 1.5: Build to verify the packages resolve and compile

- [ ] Task 2: Configure URL scheme for Google Sign-In (AC: 2)
  - [ ] 2.1: Open `ios/WorkLifeBalance/Resources/GoogleService-Info.plist` and copy the `REVERSED_CLIENT_ID` value
  - [ ] 2.2: In the Xcode target > Info > URL Types, add a new entry
  - [ ] 2.3: Set the URL Schemes field to the `REVERSED_CLIENT_ID` value
  - [ ] 2.4: Leave Identifier and Role as defaults

- [ ] Task 3: Update AppDelegate for Google Sign-In URL handling (AC: 7)
  - [ ] 3.1: Edit `ios/WorkLifeBalance/App/AppDelegate.swift` to add the URL handler:
    ```swift
    import UIKit
    import FirebaseCore
    import GoogleSignIn

    class AppDelegate: NSObject, UIApplicationDelegate {
        func application(
            _ application: UIApplication,
            didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
        ) -> Bool {
            FirebaseApp.configure()
            return true
        }

        func application(
            _ app: UIApplication,
            open url: URL,
            options: [UIApplication.OpenURLOptionsKey: Any] = [:]
        ) -> Bool {
            return GIDSignIn.sharedInstance.handle(url)
        }
    }
    ```

- [ ] Task 4: Create AuthService implementation (AC: 6)
  - [ ] 4.1: Create `ios/WorkLifeBalance/Services/AuthService.swift`:
    ```swift
    import Foundation
    import Observation
    import FirebaseAuth
    import GoogleSignIn
    import GoogleSignInSwift

    /// Production implementation of AuthServiceProtocol.
    /// Wraps Firebase Auth and Google Sign-In SDK.
    @Observable
    final class AuthService: AuthServiceProtocol, @unchecked Sendable {
        private(set) var currentUser: User?
        private var authStateHandler: AuthStateDidChangeListenerHandle?

        var currentUser: User? {
            get async {
                guard let firebaseUser = Auth.auth().currentUser else {
                    return nil
                }
                return mapFirebaseUser(firebaseUser)
            }
        }

        func signInWithGoogle() async throws -> User {
            guard let windowScene = await UIApplication.shared
                .connectedScenes.first as? UIWindowScene,
                  let rootViewController = await windowScene
                .windows.first?.rootViewController else {
                throw AuthError.missingRootViewController
            }

            let result = try await GIDSignIn.sharedInstance
                .signIn(withPresenting: rootViewController)

            guard let idToken = result.user.idToken?.tokenString else {
                throw AuthError.missingIdToken
            }

            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: result.user.accessToken.tokenString
            )

            let authResult = try await Auth.auth()
                .signIn(with: credential)

            return mapFirebaseUser(authResult.user)
        }

        func signOut() async throws {
            GIDSignIn.sharedInstance.signOut()
            try Auth.auth().signOut()
        }

        func authStateChanges() -> AsyncStream<User?> {
            AsyncStream { continuation in
                let handle = Auth.auth()
                    .addStateDidChangeListener { _, firebaseUser in
                        let user = firebaseUser.map {
                            self.mapFirebaseUser($0)
                        }
                        continuation.yield(user)
                    }
                continuation.onTermination = { _ in
                    Auth.auth()
                        .removeStateDidChangeListener(handle)
                }
            }
        }

        // MARK: - Private

        private func mapFirebaseUser(
            _ firebaseUser: FirebaseAuth.User
        ) -> User {
            User(
                id: firebaseUser.uid,
                email: firebaseUser.email ?? "",
                displayName: firebaseUser.displayName ?? "",
                role: .employee  // Default; real role from custom claims
            )
        }
    }
    ```
  - [ ] 4.2: Note: The `currentUser` property pattern above is shown conceptually. The actual implementation must reconcile `@Observable` property storage with the `AuthServiceProtocol` requirement. The protocol currently defines `currentUser` as `{ get async }` -- the implementation may need a stored `@ObservationTracked` property that is updated by the auth state listener. Adjust the protocol or implementation as needed so they are consistent.

- [ ] Task 5: Create AuthError enum (AC: 5, 6)
  - [ ] 5.1: Create `ios/WorkLifeBalance/Models/AuthError.swift`:
    ```swift
    import Foundation

    /// Errors specific to authentication operations.
    enum AuthError: LocalizedError {
        case missingRootViewController
        case missingIdToken
        case signInFailed(underlying: Error)
        case signOutFailed(underlying: Error)
        case userNotAuthenticated

        var errorDescription: String? {
            switch self {
            case .missingRootViewController:
                return "Unable to find root view controller for sign-in."
            case .missingIdToken:
                return "Google Sign-In did not return an ID token."
            case .signInFailed(let error):
                return "Sign-in failed: \(error.localizedDescription)"
            case .signOutFailed(let error):
                return "Sign-out failed: \(error.localizedDescription)"
            case .userNotAuthenticated:
                return "No user is currently authenticated."
            }
        }
    }
    ```

- [ ] Task 6: Create SignInViewModel (AC: 4, 5)
  - [ ] 6.1: Create `ios/WorkLifeBalance/ViewModels/SignInViewModel.swift`:
    ```swift
    import Foundation
    import Observation

    /// ViewModel for the Google Sign-In screen.
    @Observable
    final class SignInViewModel {
        private(set) var isSigningIn = false
        private(set) var errorMessage: String?

        private let authService: AuthServiceProtocol

        init(authService: AuthServiceProtocol) {
            self.authService = authService
        }

        /// Initiates the Google Sign-In flow.
        @MainActor
        func signInWithGoogle() async {
            isSigningIn = true
            errorMessage = nil

            do {
                _ = try await authService.signInWithGoogle()
                // Navigation handled by auth state listener
            } catch let error as NSError
                where error.domain == "com.google.GIDSignIn"
                    && error.code == -5 {
                // User cancelled; do nothing
            } catch {
                errorMessage = error.localizedDescription
            }

            isSigningIn = false
        }
    }
    ```

- [ ] Task 7: Create SignInView (AC: 3, 4, 5)
  - [ ] 7.1: Create `ios/WorkLifeBalance/Views/Auth/SignInView.swift`:
    ```swift
    import SwiftUI
    import GoogleSignInSwift

    /// The sign-in screen displayed when the user is not authenticated.
    struct SignInView: View {
        @State private var viewModel: SignInViewModel

        init(authService: AuthServiceProtocol) {
            _viewModel = State(
                initialValue: SignInViewModel(
                    authService: authService
                )
            )
        }

        var body: some View {
            VStack(spacing: 32) {
                Spacer()

                appLogo

                appTitle

                Spacer()

                signInButton

                if let error = viewModel.errorMessage {
                    errorBanner(message: error)
                }

                Spacer()
            }
            .padding(.horizontal, 24)
        }

        // MARK: - Subviews

        private var appLogo: some View {
            Image(systemName: "briefcase.fill")
                .font(.system(size: 64))
                .foregroundStyle(.accent)
        }

        private var appTitle: some View {
            VStack(spacing: 8) {
                Text("WorkLifeBalance")
                    .font(.largeTitle.bold())
                Text("Leave Management")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }

        private var signInButton: some View {
            GoogleSignInButton(
                viewModel: GoogleSignInButtonViewModel(
                    scheme: .dark,
                    style: .wide,
                    state: viewModel.isSigningIn
                        ? .disabled : .normal
                )
            ) {
                Task {
                    await viewModel.signInWithGoogle()
                }
            }
            .frame(maxWidth: 320)
            .disabled(viewModel.isSigningIn)
        }

        private func errorBanner(
            message: String
        ) -> some View {
            Text(message)
                .font(.caption)
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
        }
    }
    ```

- [ ] Task 8: Update ServiceContainer to use real AuthService (AC: 6)
  - [ ] 8.1: Edit `ios/WorkLifeBalance/App/ServiceContainer.swift`:
    - Replace `StubAuthService()` with `AuthService()` in the production initializer
    - Ensure `AuthService` conforms properly to `AuthServiceProtocol`

- [ ] Task 9: Update root navigation for auth flow (AC: 4)
  - [ ] 9.1: Edit `ios/WorkLifeBalance/Views/ContentView.swift` to implement auth-based routing:
    ```swift
    import SwiftUI

    /// Root view that routes between SignIn and Dashboard
    /// based on authentication state.
    struct ContentView: View {
        @Environment(ServiceContainer.self) private var services

        @State private var isAuthenticated = false
        @State private var isCheckingAuth = true

        var body: some View {
            Group {
                if isCheckingAuth {
                    ProgressView("Loading...")
                } else if isAuthenticated {
                    DashboardPlaceholderView()
                } else {
                    SignInView(
                        authService: services.authService
                    )
                }
            }
            .task {
                await observeAuthState()
            }
        }

        private func observeAuthState() async {
            for await user in services.authService
                .authStateChanges() {
                isAuthenticated = user != nil
                isCheckingAuth = false
            }
        }
    }
    ```
  - [ ] 9.2: Create `ios/WorkLifeBalance/Views/DashboardPlaceholderView.swift`:
    ```swift
    import SwiftUI

    /// Temporary placeholder for the dashboard.
    /// Replaced with real dashboard in Epic 3+.
    struct DashboardPlaceholderView: View {
        var body: some View {
            NavigationStack {
                Text("Dashboard")
                    .font(.largeTitle)
                    .navigationTitle("Home")
            }
        }
    }
    ```

- [ ] Task 10: Configure GIDSignIn with client ID (AC: 4)
  - [ ] 10.1: In `AppDelegate.swift` (inside `didFinishLaunchingWithOptions`), add GIDSignIn configuration:
    ```swift
    GIDSignIn.sharedInstance.configuration = GIDConfiguration(
        clientID: FirebaseApp.app()?.options.clientID ?? ""
    )
    ```
    **Note:** This must come AFTER `FirebaseApp.configure()` since it reads the client ID from Firebase config.

- [ ] Task 11: Verify end-to-end sign-in flow (AC: 3, 4, 5)
  - [ ] 11.1: Build and run on an iPhone simulator
  - [ ] 11.2: Verify SignInView displays with Google button
  - [ ] 11.3: Tap Sign-In, complete Google OAuth
  - [ ] 11.4: Verify navigation to DashboardPlaceholderView
  - [ ] 11.5: Verify cancelling Google prompt returns to SignInView without error
  - [ ] 11.6: Test with network disabled to verify error handling

## Dev Notes

- **Google Sign-In SDK Version:** Use GoogleSignIn-iOS 7.x. The `GoogleSignInSwift` module provides the native SwiftUI `GoogleSignInButton` component. Do NOT build a custom button unless there is a specific design requirement.
- **Presenting View Controller:** `GIDSignIn.sharedInstance.signIn(withPresenting:)` requires a `UIViewController`. In SwiftUI, obtain this via `UIApplication.shared.connectedScenes` as shown in the AuthService code. This MUST be called on `@MainActor`.
- **Firebase Credential Flow:** The exact sequence is:
  1. Call `GIDSignIn.sharedInstance.signIn(withPresenting:)` to get a `GIDSignInResult`
  2. Extract `result.user.idToken?.tokenString` and `result.user.accessToken.tokenString`
  3. Create `GoogleAuthProvider.credential(withIDToken:accessToken:)`
  4. Call `Auth.auth().signIn(with: credential)` to complete Firebase Auth
- **User Cancellation:** When the user dismisses the Google sign-in sheet, the GIDSignIn SDK throws an `NSError` with domain `com.google.GIDSignIn` and code `-5` (cancelled). This should be caught and handled silently (no error banner).
- **Custom Claims Not Available at Sign-In:** At the point of initial sign-in, custom claims may not yet be set on the token (they are set by Cloud Functions in Story 2-2). The `mapFirebaseUser` method defaults the role to `.employee`. The app should force-refresh the token after sign-in if role-based routing is needed immediately, or handle this in Story 2-2.
- **@MainActor for UI Operations:** The `GIDSignIn.signIn(withPresenting:)` call accesses `UIApplication` and `UIWindow`, which are main-actor-isolated. Ensure the sign-in path is annotated `@MainActor` or called from a `MainActor.run` block.
- **No Storyboard Required:** Google Sign-In 7.x works entirely without storyboards. The presenting view controller is obtained programmatically.
- **Simulator Limitations:** Google Sign-In may have limited functionality on iOS Simulator. Test on a physical device for the full OAuth flow. On simulator, you may see a web-based consent screen instead of the native Google account picker.

### Project Structure Notes

After completion, new and modified files:

```
ios/WorkLifeBalance/
├── App/
│   ├── AppDelegate.swift              (MODIFIED: URL handler + GIDSignIn config)
│   └── ServiceContainer.swift         (MODIFIED: use real AuthService)
├── Views/
│   ├── Auth/
│   │   └── SignInView.swift           (NEW)
│   ├── ContentView.swift              (MODIFIED: auth routing)
│   └── DashboardPlaceholderView.swift (NEW)
├── ViewModels/
│   └── SignInViewModel.swift          (NEW)
├── Models/
│   └── AuthError.swift                (NEW)
├── Services/
│   └── AuthService.swift              (NEW)
```

### References

- [Google Sign-In for iOS (SPM)](https://github.com/google/GoogleSignIn-iOS)
- [Firebase Auth - Google Sign-In on iOS](https://firebase.google.com/docs/auth/ios/google-signin)
- [GoogleSignInSwift - SwiftUI Button](https://developers.google.com/identity/sign-in/ios/reference/Enums/GoogleSignInButtonStyle)
- [Apple: UIApplicationDelegateAdaptor](https://developer.apple.com/documentation/swiftui/uiapplicationdelegateadaptor)

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
