# Story 1.3: MVVM Architecture Scaffolding

Status: done

## Story

As a developer,
I want the MVVM architecture scaffolded with service layer and repository pattern,
so that I have a consistent structure for all features.

## Acceptance Criteria (BDD)

### AC1: Folder Structure Matches Source Tree Spec
**Given** the Xcode project from Story 1-1 exists
**When** I inspect the project navigator and filesystem
**Then** the following directories exist as both Xcode groups and filesystem folders:
  - `ios/WorkLifeBalance/App/`
  - `ios/WorkLifeBalance/Views/`
  - `ios/WorkLifeBalance/ViewModels/`
  - `ios/WorkLifeBalance/Models/`
  - `ios/WorkLifeBalance/Services/`
  - `ios/WorkLifeBalance/Repositories/`
  - `ios/WorkLifeBalance/ConstraintEngine/`
  - `ios/WorkLifeBalance/Extensions/`
  - `ios/WorkLifeBalance/Resources/`
**And** the `WorkLifeBalanceTests/` directory exists at the same level

### AC2: Placeholder Files Created for All Major Directories
**Given** the folder structure is established
**When** I inspect each directory
**Then** every directory contains at least one Swift file (placeholder or real)
**And** empty directories are not left without files (Xcode can lose empty groups)

### AC3: Service Protocol Definitions
**Given** the `Services/` directory exists
**When** I inspect the service protocol files
**Then** the following protocols are defined with placeholder method signatures:
  - `AuthServiceProtocol` in `ios/WorkLifeBalance/Services/AuthServiceProtocol.swift`
  - `LeaveRequestServiceProtocol` in `ios/WorkLifeBalance/Services/LeaveRequestServiceProtocol.swift`
  - `ConstraintServiceProtocol` in `ios/WorkLifeBalance/Services/ConstraintServiceProtocol.swift`
**And** each protocol uses `async throws` for all methods
**And** each protocol includes doc comments describing its responsibility

### AC4: Repository Protocol with Firestore Implementation Stub
**Given** the `Repositories/` directory exists
**When** I inspect the repository files
**Then** a `FirestoreRepositoryProtocol` is defined in `ios/WorkLifeBalance/Repositories/FirestoreRepositoryProtocol.swift`
**And** a `FirestoreRepository` stub class conforming to the protocol is defined in `ios/WorkLifeBalance/Repositories/FirestoreRepository.swift`
**And** the repository protocol includes generic CRUD method signatures (fetch, create, update, delete)
**And** the repository protocol methods use `async throws`

### AC5: Base ViewModel Pattern Established
**Given** the `ViewModels/` directory exists
**When** I inspect the ViewModel files
**Then** a base ViewModel pattern is established using the `@Observable` macro (iOS 17+ Observation framework)
**And** a sample/placeholder ViewModel demonstrates the pattern in `ios/WorkLifeBalance/ViewModels/DashboardViewModel.swift`
**And** the ViewModel shows proper separation: it does NOT import SwiftUI (only Foundation/Observation)
**And** the ViewModel demonstrates injecting a service protocol dependency

### AC6: Dependency Injection Approach Defined
**Given** the architecture scaffolding is complete
**When** I inspect the dependency injection setup
**Then** the DI approach uses SwiftUI `@Environment` with custom `EnvironmentKey` definitions
**And** a `ServiceContainer` or equivalent is defined in `ios/WorkLifeBalance/App/ServiceContainer.swift` that creates and holds service instances
**And** the root `WorkLifeBalanceApp.swift` injects the container into the environment
**And** the approach supports swapping real services for mock implementations in tests

## Tasks / Subtasks

- [x] Task 1: Verify and complete folder structure (AC: 1)
  - [x] 1.1: Confirm all directories from Story 1-1 exist on the filesystem
  - [x] 1.2: Create any missing directories as Xcode groups with matching filesystem folders

- [x] Task 2: Create service protocols (AC: 3)
  - [x] 2.1: Create `ios/WorkLifeBalance/Services/AuthServiceProtocol.swift`:
    ```swift
    import Foundation

    /// Manages user authentication state and sign-in/sign-out operations.
    /// Wraps Firebase Auth interactions behind a testable protocol.
    protocol AuthServiceProtocol: Sendable {
        /// The currently authenticated user, or nil if not signed in.
        var currentUser: User? { get async }

        /// Signs in using Google Sign-In.
        /// - Returns: The authenticated user.
        /// - Throws: AuthError if sign-in fails.
        func signInWithGoogle() async throws -> User

        /// Signs out the current user.
        /// - Throws: AuthError if sign-out fails.
        func signOut() async throws

        /// Observes authentication state changes.
        /// - Returns: An AsyncStream of optional User values.
        func authStateChanges() -> AsyncStream<User?>
    }
    ```
  - [x] 2.2: Create `ios/WorkLifeBalance/Services/LeaveRequestServiceProtocol.swift`:
    ```swift
    import Foundation

    /// Manages leave request operations including submission, retrieval, and cancellation.
    /// Coordinates with Cloud Functions for server-validated operations.
    protocol LeaveRequestServiceProtocol: Sendable {
        /// Submits a new leave request.
        /// - Parameter request: The leave request to submit.
        /// - Returns: The created leave request with server-assigned ID.
        /// - Throws: LeaveRequestError if submission fails.
        func submitRequest(_ request: LeaveRequest) async throws -> LeaveRequest

        /// Fetches leave requests for the specified user.
        /// - Parameter userId: The user's unique identifier.
        /// - Returns: An array of leave requests.
        func fetchRequests(for userId: String) async throws -> [LeaveRequest]

        /// Cancels a pending or approved leave request.
        /// - Parameter requestId: The ID of the request to cancel.
        /// - Throws: LeaveRequestError if cancellation fails.
        func cancelRequest(_ requestId: String) async throws
    }
    ```
  - [x] 2.3: Create `ios/WorkLifeBalance/Services/ConstraintServiceProtocol.swift`:
    ```swift
    import Foundation

    /// Evaluates leave request constraints on the client side.
    /// Provides real-time validation feedback before server submission.
    protocol ConstraintServiceProtocol: Sendable {
        /// Validates a leave request against all constraints.
        /// - Parameter request: The leave request to validate.
        /// - Returns: A validation result containing any violations or warnings.
        func validate(_ request: LeaveRequest) async throws -> ConstraintValidationResult

        /// Checks if a specific date range is eligible for leave.
        /// - Parameters:
        ///   - startDate: The proposed start date.
        ///   - endDate: The proposed end date.
        ///   - userId: The user requesting leave.
        /// - Returns: An eligibility result with any advisory warnings.
        func checkEligibility(
            startDate: Date,
            endDate: Date,
            userId: String
        ) async throws -> EligibilityResult
    }
    ```

- [x] Task 3: Create placeholder model types (AC: 2, 3)
  - [x] 3.1: Create `ios/WorkLifeBalance/Models/User.swift`
  - [x] 3.2: Create `ios/WorkLifeBalance/Models/LeaveRequest.swift`
  - [x] 3.3: Create `ios/WorkLifeBalance/Models/ConstraintValidationResult.swift`

- [x] Task 4: Create repository protocol and stub (AC: 4)
  - [x] 4.1: Create `ios/WorkLifeBalance/Repositories/FirestoreRepositoryProtocol.swift`
  - [x] 4.2: Create `ios/WorkLifeBalance/Repositories/FirestoreRepository.swift`

- [x] Task 5: Create base ViewModel pattern (AC: 5)
  - [x] 5.1: Create `ios/WorkLifeBalance/ViewModels/DashboardViewModel.swift`

- [x] Task 6: Create dependency injection container (AC: 6)
  - [x] 6.1: Create `ios/WorkLifeBalance/App/ServiceContainer.swift`
  - [x] 6.2: Create stub service implementations for compilation in `ios/WorkLifeBalance/Services/Stubs/`:
    - `StubAuthService.swift`
    - `StubLeaveRequestService.swift`
    - `StubConstraintService.swift`
    Each should conform to its respective protocol with placeholder implementations that return empty/default values or throw "not implemented" errors.
  - [x] 6.3: Update `WorkLifeBalanceApp.swift` to inject the container:
    ```swift
    import SwiftUI

    @main
    struct WorkLifeBalanceApp: App {
        @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

        @State private var serviceContainer = ServiceContainer()

        var body: some Scene {
            WindowGroup {
                ContentView()
                    .environment(serviceContainer)
            }
        }
    }
    ```

- [x] Task 7: Create placeholder files for remaining directories (AC: 2)
  - [x] 7.1: Create `ios/WorkLifeBalance/ConstraintEngine/ConstraintEngine.swift`
  - [x] 7.2: Create `ios/WorkLifeBalance/Extensions/Date+Extensions.swift`
  - [x] 7.3: Ensure `ios/WorkLifeBalance/Views/ContentView.swift` exists from Story 1-1

- [x] Task 8: Verify build and architecture (AC: 1, 2, 3, 4, 5, 6)
  - [x] 8.1: Build the project (Cmd+B) and verify zero errors
  - [x] 8.2: Verify all Xcode groups match filesystem folders
  - [x] 8.3: Verify no SwiftUI imports in ViewModel or Service files
  - [x] 8.4: Verify all service methods use `async throws`
  - [x] 8.5: Verify the `@Observable` macro compiles correctly on the DashboardViewModel

## Dev Notes

- **@Observable vs ObservableObject:** This project uses the iOS 17+ `@Observable` macro from the `Observation` framework exclusively. Do NOT use `ObservableObject`, `@Published`, `@StateObject`, or `@ObservedObject`. These are replaced by:
  - `@Observable` on the class (replaces `ObservableObject`)
  - Direct property access (replaces `@Published`)
  - `@State` in views to own a ViewModel (replaces `@StateObject`)
  - `@Environment` or `@Bindable` in views to reference a ViewModel (replaces `@ObservedObject`)
- **ViewModel Rules:**
  - NEVER import SwiftUI in a ViewModel. Only import `Foundation` and `Observation`.
  - Use `private(set)` for state properties that views read but only the ViewModel mutates.
  - Inject all dependencies via initializer (constructor injection).
  - Keep all functions under 40 lines per coding standards.
  - Mark ViewModels as `final class` (not struct, because `@Observable` requires class).
- **Service Protocol Rules:**
  - One protocol per file, one responsibility per protocol.
  - All methods must be `async throws`.
  - Protocols must conform to `Sendable` for structured concurrency safety.
  - Real implementations come in later epics; stubs exist only to make the project compile.
- **Repository Pattern:**
  - The `FirestoreRepository` is the ONLY place in the app that imports `FirebaseFirestore`.
  - All other code interacts with Firestore through the `FirestoreRepositoryProtocol`.
  - This isolation makes unit testing possible without Firebase SDK mocking.
- **ConstraintEngine Isolation:**
  - The `ConstraintEngine/` directory must NEVER import Firebase or any networking framework.
  - It is pure Swift logic that mirrors the server-side TypeScript constraint engine.
  - This allows running constraint checks offline and ensures UI responsiveness.
- **Dependency Injection:**
  - The `ServiceContainer` is injected at the app root via `.environment()`.
  - Views access it via `@Environment(ServiceContainer.self)`.
  - For SwiftUI previews and tests, create a `ServiceContainer` with mock implementations using the test initializer.
- **Coding Standards Enforcement:**
  - PascalCase for types (`ServiceContainer`, `LeaveRequest`).
  - camelCase for properties and functions (`isLoading`, `fetchRequests`).
  - 4-space indentation.
  - Explicit access control on all declarations (`private`, `internal`, `public`).
  - No force unwraps (`!`). Use `guard let` or optional chaining.
  - Functions must stay under 40 lines.
  - Maximum 3 parameters per function (use parameter objects if needed).

### Project Structure Notes

After completion, the full `ios/WorkLifeBalance/` structure:

```
ios/WorkLifeBalance/
├── App/
│   ├── WorkLifeBalanceApp.swift      (MODIFIED: environment injection)
│   ├── AppDelegate.swift             (from Story 1-2)
│   └── ServiceContainer.swift        (NEW)
├── Views/
│   └── ContentView.swift             (from Story 1-1)
├── ViewModels/
│   └── DashboardViewModel.swift      (NEW: pattern example)
├── Models/
│   ├── User.swift                    (NEW)
│   ├── LeaveRequest.swift            (NEW)
│   └── ConstraintValidationResult.swift (NEW)
├── Services/
│   ├── AuthServiceProtocol.swift     (NEW)
│   ├── LeaveRequestServiceProtocol.swift (NEW)
│   ├── ConstraintServiceProtocol.swift (NEW)
│   └── Stubs/
│       ├── StubAuthService.swift     (NEW)
│       ├── StubLeaveRequestService.swift (NEW)
│       └── StubConstraintService.swift (NEW)
├── Repositories/
│   ├── FirestoreRepositoryProtocol.swift (NEW)
│   └── FirestoreRepository.swift     (NEW)
├── ConstraintEngine/
│   └── ConstraintEngine.swift        (NEW: placeholder)
├── Extensions/
│   └── Date+Extensions.swift         (NEW: placeholder)
└── Resources/
    ├── GoogleService-Info.plist      (from Story 1-2)
    └── Assets.xcassets
```

### References

- [Apple: Observation framework](https://developer.apple.com/documentation/observation)
- [Apple: Managing model data in your app](https://developer.apple.com/documentation/swiftui/managing-model-data-in-your-app)
- [Apple: Environment values](https://developer.apple.com/documentation/swiftui/environment)
- [Source: docs/planning-artifacts/architecture/source-tree.md]
- [Source: docs/planning-artifacts/architecture/coding-standards.md]

## Dev Agent Record

### Agent Model Used
claude-sonnet-4-6

### Completion Notes List
- All 9 required directories already existed from Story 1-1 (AC1 satisfied without changes).
- All service protocols defined with `Sendable` conformance and `async throws` methods (AC3).
- Model types (`User`, `LeaveRequest`, `ConstraintValidationResult`) are `Codable` and `Sendable` (AC2, AC3).
- `FirestoreRepositoryProtocol` uses generic `<T: Codable & Sendable>` constraints throughout (AC4).
- `FirestoreRepository` uses lazy Firestore initialization (`_firestore: Firestore?` with computed `db` accessor) to prevent crash when `Firestore.firestore()` is called before `FirebaseApp.configure()` during app launch. This is a required deviation from the story's default-parameter init pattern to ensure tests and app startup work correctly.
- `DashboardViewModel` uses `@Observable` macro, imports only `Foundation`+`Observation`, uses `private(set)` state properties, and constructor-injects service protocols (AC5).
- `ServiceContainer` provides both production and test/preview inits; injected into root via `.environment(serviceContainer)` (AC6).
- Stub services (`StubAuthService`, `StubLeaveRequestService`, `StubConstraintService`) are marked `@unchecked Sendable` as they have mutable state.
- XcodeGen run successfully after all file creation to update `.xcodeproj`.
- Build: **SUCCEEDED** with zero errors (`xcodebuild build`).
- Tests: **20/20 PASSED** with zero failures (`xcodebuild test`).
  - `DashboardViewModelTests`: 5 tests covering authenticated load, unauthenticated error, service throw error, loading state, initial state.
  - `ModelCodableTests`: 12 tests covering Codable round-trips and raw value verification for all model types.
  - `ServiceContainerTests`: 2 tests covering test-init dependency injection.
- No SwiftUI imports in ViewModel or Service files (AC5, 8.3 verified).
- All service protocol methods use `async throws` (8.4 verified).

### Change Log
- 2026-02-22: Implemented MVVM architecture scaffolding (Story 1-3). Created 16 new Swift source files, 7 test support files. Updated WorkLifeBalanceApp.swift to inject ServiceContainer. Ran XcodeGen. Build and 20 tests passing.
- 2026-02-22: Code review fixes applied — `DashboardViewModel.loadDashboard()` marked `@MainActor`; `FirestoreRepository` fatalErrors replaced with `throw RepositoryError.notImplemented`; `@unchecked Sendable` safety rationale comments added to all stub services and `FirestoreRepository`; `ConstraintValidationResult`, `ConstraintViolation`, `ConstraintWarning`, `EligibilityResult` now conform to `Codable`; `MockAuthService.signInWithGoogle()` uses `XCTFail` + throw instead of `fatalError`; `StubAuthService.signOut()` now throws `StubError.notImplemented` for consistency. Tests: 20/20 PASSED.

### File List
**New Files:**
- `ios/WorkLifeBalance/Services/AuthServiceProtocol.swift`
- `ios/WorkLifeBalance/Services/LeaveRequestServiceProtocol.swift`
- `ios/WorkLifeBalance/Services/ConstraintServiceProtocol.swift`
- `ios/WorkLifeBalance/Services/Stubs/StubAuthService.swift`
- `ios/WorkLifeBalance/Services/Stubs/StubLeaveRequestService.swift`
- `ios/WorkLifeBalance/Services/Stubs/StubConstraintService.swift`
- `ios/WorkLifeBalance/Models/User.swift`
- `ios/WorkLifeBalance/Models/LeaveRequest.swift`
- `ios/WorkLifeBalance/Models/ConstraintValidationResult.swift`
- `ios/WorkLifeBalance/Repositories/FirestoreRepositoryProtocol.swift`
- `ios/WorkLifeBalance/Repositories/FirestoreRepository.swift`
- `ios/WorkLifeBalance/ViewModels/DashboardViewModel.swift`
- `ios/WorkLifeBalance/App/ServiceContainer.swift`
- `ios/WorkLifeBalance/ConstraintEngine/ConstraintEngine.swift`
- `ios/WorkLifeBalance/Extensions/Date+Extensions.swift`
- `ios/WorkLifeBalanceTests/Mocks/MockAuthService.swift`
- `ios/WorkLifeBalanceTests/Mocks/MockLeaveRequestService.swift`
- `ios/WorkLifeBalanceTests/Mocks/MockConstraintService.swift`
- `ios/WorkLifeBalanceTests/Mocks/MockFirestoreRepository.swift`
- `ios/WorkLifeBalanceTests/Architecture/DashboardViewModelTests.swift`
- `ios/WorkLifeBalanceTests/Architecture/ModelCodableTests.swift`
- `ios/WorkLifeBalanceTests/Architecture/ServiceContainerTests.swift`

**Modified Files:**
- `ios/WorkLifeBalance/App/WorkLifeBalanceApp.swift` (added @State serviceContainer + .environment injection)
- `ios/WorkLifeBalance.xcodeproj/project.pbxproj` (regenerated via XcodeGen)
- `_bmad-output/implementation-artifacts/sprint-status.yaml` (status: in-progress → review)
