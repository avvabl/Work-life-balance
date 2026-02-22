# Story 2.7: Unauthorized Access Rejection

Status: ready-for-dev

## Story

As a developer,
I want unauthorized access attempts to be rejected with appropriate error responses and handled gracefully in the iOS app,
so that security is enforced end-to-end and users receive clear feedback when access is denied.

## Acceptance Criteria (BDD)

### AC1: Unauthenticated Callable Function Calls Rejected
**Given** a callable Cloud Function (e.g., `healthCheck`) requires authentication via `verifyAuth`
**When** an unauthenticated client invokes the function (no Firebase Auth token)
**Then** the function throws `HttpsError("unauthenticated", "Authentication required.")`
**And** the iOS client receives a `FunctionsErrorCode.unauthenticated` error
**And** the error is logged server-side with `logger.warn`

### AC2: Wrong-Role Callable Function Calls Rejected
**Given** a callable Cloud Function (e.g., `adminTest`) requires the "admin" role via `verifyRole`
**When** an authenticated employee invokes the function
**Then** the function throws `HttpsError("permission-denied", "Insufficient permissions. Required role: admin.")`
**And** the iOS client receives a `FunctionsErrorCode.permissionDenied` error
**And** the error is logged server-side with `logger.warn`

### AC3: Firestore Direct Read by Wrong User Denied
**Given** Firestore security rules (Story 2-5) are deployed
**When** the iOS app (user A) attempts to read `users/{userB}` where userB is a different user
**Then** the Firestore SDK throws a permission-denied error
**And** the iOS app catches the error and does NOT crash
**When** the iOS app (employee) attempts to read `leaveRequests/{requestId}` where `employeeId` is a different user
**Then** the Firestore SDK throws a permission-denied error

### AC4: Firestore Direct Write Always Denied
**Given** Firestore security rules block all writes (`allow write: if false`)
**When** the iOS app attempts to write to any collection (e.g., `db.collection("users").document("x").setData(...)`)
**Then** the Firestore SDK throws a permission-denied error
**And** this confirms that all mutations must go through Cloud Functions

### AC5: iOS AuthError Enum for Typed Error Handling
**Given** the iOS app needs to handle auth-related errors from both Firebase Auth and Cloud Functions
**When** I inspect `ios/WorkLifeBalance/Models/AuthError.swift`
**Then** it defines an `AuthError` enum conforming to `Error` and `LocalizedError`
**And** it includes cases for: `notAuthenticated`, `tokenExpired`, `insufficientPermissions`, `networkError`, `unknown(Error)`
**And** each case provides a user-facing `errorDescription` via `LocalizedError`
**And** the enum includes a static factory method to convert `FunctionsErrorCode` and Firebase Auth errors to `AuthError` cases

### AC6: iOS App Handles Auth Errors Gracefully
**Given** the `AuthError` enum exists
**When** a Cloud Function call returns `FunctionsErrorCode.unauthenticated`
**Then** the app maps it to `AuthError.notAuthenticated`
**And** the app shows an alert with "Please sign in to continue"
**And** the app navigates the user to the sign-in screen
**When** a Cloud Function call returns `FunctionsErrorCode.permissionDenied`
**Then** the app maps it to `AuthError.insufficientPermissions`
**And** the app shows an alert with "You don't have permission to perform this action"
**When** a Firestore read returns a permission-denied error
**Then** the app maps it to `AuthError.insufficientPermissions`
**And** the app shows an appropriate error message without crashing

### AC7: Token Expiry Handling
**Given** a user's Firebase Auth token has expired
**When** the iOS app makes a Cloud Function call or Firestore read
**Then** the Firebase SDK automatically attempts token refresh
**When** token refresh fails (e.g., user account disabled or deleted)
**Then** the app maps the error to `AuthError.tokenExpired`
**And** the app signs the user out and navigates to the sign-in screen

## Tasks / Subtasks

- [ ] Task 1: Create AuthError enum in iOS (AC: 5)
  - [ ] 1.1: Create `ios/WorkLifeBalance/Models/AuthError.swift`:
    ```swift
    import Foundation
    import FirebaseFunctions

    /// Typed error enum for authentication and authorization failures.
    /// Provides user-facing error messages and maps from Firebase error types.
    enum AuthError: Error, LocalizedError {
        /// User is not authenticated (no valid token).
        case notAuthenticated
        /// User's token has expired and could not be refreshed.
        case tokenExpired
        /// User lacks the required role/permission for the operation.
        case insufficientPermissions
        /// Network connectivity issue prevented the operation.
        case networkError
        /// An unexpected error occurred.
        case unknown(Error)

        var errorDescription: String? {
            switch self {
            case .notAuthenticated:
                return "Please sign in to continue."
            case .tokenExpired:
                return "Your session has expired. Please sign in again."
            case .insufficientPermissions:
                return "You don't have permission to perform this action."
            case .networkError:
                return "Network error. Please check your connection and try again."
            case .unknown(let error):
                return error.localizedDescription
            }
        }

        /// Maps a Firebase Functions error to an AuthError case.
        static func fromFunctionsError(_ error: Error) -> AuthError {
            let nsError = error as NSError
            guard nsError.domain == FunctionsErrorDomain else {
                return mapGenericError(error)
            }
            let code = FunctionsErrorCode(rawValue: nsError.code)
            switch code {
            case .unauthenticated:
                return .notAuthenticated
            case .permissionDenied:
                return .insufficientPermissions
            case .unavailable:
                return .networkError
            default:
                return .unknown(error)
            }
        }

        /// Maps a generic Firebase/network error to an AuthError case.
        static func mapGenericError(_ error: Error) -> AuthError {
            let nsError = error as NSError

            // Firebase Auth token expiry
            if nsError.code == 17021 || nsError.code == 17020 {
                return .tokenExpired
            }

            // Firestore permission denied
            if nsError.domain == "FIRFirestoreErrorDomain"
                && nsError.code == 7 {
                return .insufficientPermissions
            }

            // Network errors
            if nsError.domain == NSURLErrorDomain {
                return .networkError
            }

            return .unknown(error)
        }
    }
    ```

- [ ] Task 2: Create error handling utility for ViewModels (AC: 6)
  - [ ] 2.1: Create `ios/WorkLifeBalance/Extensions/Error+Auth.swift`:
    ```swift
    import Foundation
    import FirebaseFunctions

    extension Error {
        /// Converts any error to an AuthError if it is auth-related.
        /// Returns nil if the error is not an auth/permission error.
        var asAuthError: AuthError? {
            if let authError = self as? AuthError {
                return authError
            }
            let nsError = self as NSError

            // Check for Functions errors
            if nsError.domain == FunctionsErrorDomain {
                return AuthError.fromFunctionsError(self)
            }

            // Check for Firestore permission denied (code 7)
            if nsError.domain == "FIRFirestoreErrorDomain"
                && nsError.code == 7 {
                return .insufficientPermissions
            }

            return nil
        }

        /// True if this error indicates the user needs to re-authenticate.
        var requiresReauthentication: Bool {
            guard let authError = asAuthError else { return false }
            switch authError {
            case .notAuthenticated, .tokenExpired:
                return true
            default:
                return false
            }
        }
    }
    ```

- [ ] Task 3: Create reusable error alert modifier for SwiftUI views (AC: 6)
  - [ ] 3.1: Create `ios/WorkLifeBalance/Views/Components/AuthErrorAlert.swift`:
    ```swift
    import SwiftUI

    /// A view modifier that presents an alert for AuthError cases.
    /// Automatically handles navigation to sign-in when required.
    struct AuthErrorAlertModifier: ViewModifier {
        @Binding var error: AuthError?
        var onReauthRequired: () -> Void

        func body(content: Content) -> some View {
            content
                .alert(
                    "Error",
                    isPresented: Binding(
                        get: { error != nil },
                        set: { if !$0 { error = nil } }
                    ),
                    presenting: error
                ) { presentedError in
                    Button("OK") {
                        if presentedError.requiresReauthentication {
                            onReauthRequired()
                        }
                        error = nil
                    }
                } message: { presentedError in
                    Text(presentedError.localizedDescription)
                }
        }
    }

    extension View {
        /// Presents an alert for auth errors with automatic
        /// sign-in redirect when the token is expired or missing.
        func authErrorAlert(
            error: Binding<AuthError?>,
            onReauthRequired: @escaping () -> Void
        ) -> some View {
            modifier(
                AuthErrorAlertModifier(
                    error: error,
                    onReauthRequired: onReauthRequired
                )
            )
        }
    }

    private extension AuthError {
        var requiresReauthentication: Bool {
            switch self {
            case .notAuthenticated, .tokenExpired:
                return true
            default:
                return false
            }
        }
    }
    ```

- [ ] Task 4: Write Cloud Functions integration tests (AC: 1, 2)
  - [ ] 4.1: Create `functions/test/callable/admin-test.test.ts`:
    ```typescript
    import { verifyAuth } from "../../src/auth/verify-auth";
    import { verifyRole } from "../../src/auth/verify-role";
    import { CallableRequest } from "firebase-functions/v2/https";

    const mockRequest = (
      auth?: { uid: string; token: Record<string, unknown> },
    ): CallableRequest => {
      return {
        auth: auth
          ? { uid: auth.uid, token: auth.token }
          : undefined,
        data: {},
        rawRequest: {} as never,
      } as CallableRequest;
    };

    describe("adminTest authorization flow", () => {
      it("rejects unauthenticated requests", () => {
        const request = mockRequest();
        expect(() => verifyAuth(request)).toThrow();
        try {
          verifyAuth(request);
        } catch (error: unknown) {
          const err = error as { code: string };
          expect(err.code).toBe("unauthenticated");
        }
      });

      it("rejects employee calling admin function", () => {
        const request = mockRequest({
          uid: "emp1",
          token: { role: "employee" },
        });
        const auth = verifyAuth(request);
        expect(() => verifyRole(auth, "admin")).toThrow();
        try {
          verifyRole(auth, "admin");
        } catch (error: unknown) {
          const err = error as { code: string; message: string };
          expect(err.code).toBe("permission-denied");
          expect(err.message).toContain("admin");
        }
      });

      it("allows admin calling admin function", () => {
        const request = mockRequest({
          uid: "admin1",
          token: { role: "admin" },
        });
        const auth = verifyAuth(request);
        expect(() => verifyRole(auth, "admin")).not.toThrow();
      });

      it("allows superAdmin calling admin function", () => {
        const request = mockRequest({
          uid: "super1",
          token: { role: "superAdmin" },
        });
        const auth = verifyAuth(request);
        expect(() => verifyRole(auth, "admin")).not.toThrow();
      });
    });
    ```

- [ ] Task 5: Write Firestore rules verification tests (AC: 3, 4)
  - [ ] 5.1: If using the Firebase Emulator, create `functions/test/rules/firestore-rules.test.ts` (optional but recommended):
    ```typescript
    /**
     * These tests require the Firebase Emulator Suite running:
     *   firebase emulators:start --only firestore
     *
     * They use @firebase/rules-unit-testing to test security rules.
     * Install: npm install --save-dev @firebase/rules-unit-testing
     *
     * Alternatively, verify manually using the Firebase Console Rules Playground.
     */

    // NOTE: If @firebase/rules-unit-testing is not installed, these tests
    // should be run manually in the Firebase Console Rules Playground.
    // The manual test scenarios are documented in Task 6 below.
    ```
  - [ ] 5.2: Document manual test scenarios for Firebase Console Rules Playground (if not using emulator tests):
    - Test 1: `get /users/user1` with auth `{uid: "user1"}` -- expect ALLOW
    - Test 2: `get /users/user2` with auth `{uid: "user1"}` -- expect DENY
    - Test 3: `get /leaveRequests/lr1` (employeeId: "user1") with auth `{uid: "user2"}` -- expect DENY
    - Test 4: `create /users/user1` with auth `{uid: "user1", token: {role: "superAdmin"}}` -- expect DENY
    - Test 5: `update /leaveRequests/lr1` with any auth -- expect DENY
    - Test 6: `delete /holidays/h1` with any auth -- expect DENY

- [ ] Task 6: iOS integration verification (AC: 3, 4, 6, 7)
  - [ ] 6.1: Add temporary test code in a debug-only view or extend the existing ContentView to verify error handling:
    ```swift
    // Temporary verification code -- remove after testing
    import FirebaseFirestore
    import FirebaseFunctions

    func testUnauthorizedAccess() async {
        let db = Firestore.firestore()
        let functions = Functions.functions()

        // Test 1: Read another user's profile (should fail)
        do {
            let _ = try await db.collection("users")
                .document("someOtherUserId").getDocument()
            print("ERROR: Should have been denied")
        } catch {
            let authError = AuthError.mapGenericError(error)
            print("EXPECTED: \(authError.localizedDescription)")
        }

        // Test 2: Write to users collection (should fail)
        do {
            try await db.collection("users")
                .document("test").setData(["name": "test"])
            print("ERROR: Write should have been denied")
        } catch {
            let authError = AuthError.mapGenericError(error)
            print("EXPECTED: \(authError.localizedDescription)")
        }

        // Test 3: Call admin function as employee (should fail)
        do {
            let _ = try await functions
                .httpsCallable("adminTest").call()
            print("ERROR: Should have been denied")
        } catch {
            let authError = AuthError.fromFunctionsError(error)
            print("EXPECTED: \(authError.localizedDescription)")
        }
    }
    ```
  - [ ] 6.2: Verify each test produces the expected `AuthError` case
  - [ ] 6.3: Verify the `authErrorAlert` modifier shows the correct alert text
  - [ ] 6.4: Remove all temporary test code after verification

- [ ] Task 7: Run all tests and verify (AC: 1, 2, 7)
  - [ ] 7.1: Run `cd functions && npm test` -- verify all tests pass (including new admin-test tests)
  - [ ] 7.2: Run `cd functions && npm run lint` -- verify no lint errors
  - [ ] 7.3: Build iOS project (Cmd+B) -- verify zero compilation errors
  - [ ] 7.4: Verify the `AuthError` enum and extensions compile without warnings

## Dev Notes

- **File Paths (iOS -- NEW):**
  - `ios/WorkLifeBalance/Models/AuthError.swift`
  - `ios/WorkLifeBalance/Extensions/Error+Auth.swift`
  - `ios/WorkLifeBalance/Views/Components/AuthErrorAlert.swift`

- **File Paths (Cloud Functions -- NEW):**
  - `functions/test/callable/admin-test.test.ts`

- **Dependencies on Prior Stories:**
  - Story 2-5 (Firestore Security Rules with Claims) must be deployed for AC3 and AC4
  - Story 2-6 (Cloud Functions Auth Verification) must be deployed for AC1 and AC2
  - The iOS auth flow (Story 2-3/2-4) must be functional for end-to-end testing with real tokens

- **FunctionsErrorCode Mapping:** The Firebase Functions iOS SDK exposes error codes via `FunctionsErrorCode` enum. Key codes:
  - `.unauthenticated` (rawValue: 16) -- maps to HTTP 401
  - `.permissionDenied` (rawValue: 7) -- maps to HTTP 403
  - `.unavailable` (rawValue: 14) -- maps to network/service unavailable
  - The error domain is `FunctionsErrorDomain` (string constant from `FirebaseFunctions`)

- **Firestore Error Codes:** Firestore uses gRPC-style error codes. Permission denied is code 7 in the `FIRFirestoreErrorDomain` domain. This is the same code for both "rule denied" and "missing index" errors, so context matters.

- **Firebase Auth Error Codes (NSError):**
  - Code 17021: `FIRAuthErrorCodeUserTokenExpired` -- token is expired
  - Code 17020: `FIRAuthErrorCodeNetworkError` -- network issue during auth
  - These are NSError codes in the `FIRAuthErrorDomain` domain

- **Token Refresh:** Firebase iOS SDK automatically refreshes tokens before they expire. However, if the user's account is disabled or deleted server-side, the refresh will fail. The app must handle this gracefully by catching the error and redirecting to sign-in.

- **AuthErrorAlert Pattern:** The `authErrorAlert` view modifier is designed to be used on any view that makes authenticated calls:
  ```swift
  SomeView()
      .authErrorAlert(error: $viewModel.authError) {
          // Navigate to sign-in
          appState.isAuthenticated = false
      }
  ```

- **No Force Unwraps:** All error handling code uses optional chaining and pattern matching. No force unwraps (`!`) are used anywhere in the error handling chain.

- **Testing Strategy:**
  - Cloud Functions auth rejection: Unit tested with mocked `CallableRequest` (no emulator needed)
  - Firestore rules rejection: Tested via Firebase Console Rules Playground or emulator with `@firebase/rules-unit-testing`
  - iOS error mapping: Verified by temporary test code in debug builds, then removed
  - The `AuthError` enum itself is pure Swift logic and can be unit tested in `WorkLifeBalanceTests/`

- **Coding Standards:**
  - Swift: PascalCase types (`AuthError`), camelCase properties (`notAuthenticated`), 4-space indent
  - All functions under 40 lines
  - One responsibility per file: `AuthError.swift` defines the enum, `Error+Auth.swift` provides extensions, `AuthErrorAlert.swift` provides the view modifier

### Project Structure Notes

After completion:

```
ios/WorkLifeBalance/
├── Models/
│   ├── AuthError.swift                 (NEW)
│   ├── User.swift                      (existing from Story 1-3)
│   ├── LeaveRequest.swift              (existing)
│   └── ConstraintValidationResult.swift (existing)
├── Extensions/
│   ├── Date+Extensions.swift           (existing placeholder)
│   └── Error+Auth.swift                (NEW)
├── Views/
│   ├── ContentView.swift               (existing)
│   └── Components/
│       └── AuthErrorAlert.swift        (NEW)
└── ...

functions/
├── test/
│   ├── callable/
│   │   ├── health-check.test.ts        (existing)
│   │   └── admin-test.test.ts          (NEW)
│   └── auth/
│       ├── verify-auth.test.ts         (existing from Story 2-6)
│       └── verify-role.test.ts         (existing from Story 2-6)
└── ...
```

### References

- [Firebase Functions Error Handling (iOS)](https://firebase.google.com/docs/functions/callable#handle_errors_on_the_client)
- [Firebase Auth Error Codes](https://firebase.google.com/docs/auth/admin/errors)
- [Firestore Error Codes (gRPC)](https://firebase.google.com/docs/firestore/use-rest-api#error_codes)
- [Swift LocalizedError Protocol](https://developer.apple.com/documentation/foundation/localizederror)
- Story 2-5: Firestore Security Rules with Claims (dependency)
- Story 2-6: Cloud Functions Auth Verification (dependency)

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
