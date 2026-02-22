# Story 4.1: Dashboard Post Sign-In

Status: ready-for-dev

## Story

As an authenticated employee,
I want to see my dashboard immediately after signing in,
so that I have instant visibility into my leave status without any additional navigation.

## Acceptance Criteria (BDD)

### AC1: Dashboard Navigation After Sign-In
**Given** a user has successfully signed in via Google SSO
**When** the authentication state becomes `.authenticated`
**Then** `ContentView` routes to `AppTabView` (iPhone) or `AppSplitView` (iPad)
**And** the Dashboard tab is selected by default

### AC2: Constraint Context Loaded on Appear
**Given** the `DashboardView` appears on screen
**When** `onAppear` fires
**Then** `DashboardViewModel.loadDashboard()` is called
**And** `ConstraintContextService.getConstraintContext()` is invoked (Callable Function)
**And** the returned payload is stored in `DashboardViewModel.constraintContext`

### AC3: Loading State Displayed During Fetch
**Given** `DashboardView` has appeared and context fetch is in progress
**When** the network call is pending
**Then** a loading indicator (`LoadingView`) is shown in place of dashboard content
**And** no stale data from a prior session is displayed

### AC4: Dashboard Content Shown After Successful Load
**Given** `getConstraintContext` returns successfully
**When** `DashboardViewModel.isLoading` transitions to `false`
**Then** all dashboard sections render: eligibility badge, sick day balance, cooldown timer, and request history list
**And** the loading indicator is dismissed

### AC5: Error State on Network Failure
**Given** `getConstraintContext` throws an error
**When** the failure is caught in `DashboardViewModel`
**Then** `DashboardViewModel.errorMessage` is set
**And** `ErrorBannerView` is shown at the top of the screen with the error message
**And** a "Retry" button is available that calls `loadDashboard()` again

### AC6: Refresh on Foreground
**Given** the app was backgrounded while the dashboard was visible
**When** the app returns to the foreground
**Then** `loadDashboard()` is called again to refresh constraint context
**And** the dashboard displays updated data

## Tasks / Subtasks

- [ ] Task 1: Create `DashboardViewModel.swift` with context loading (AC: 2, 3, 4, 5)
  - [ ] 1.1: Create `ios/WorkLifeBalance/ViewModels/DashboardViewModel.swift`:
    ```swift
    import Foundation
    import FirebaseFunctions

    @Observable
    final class DashboardViewModel {
        var constraintContext: ConstraintContext?
        var isLoading: Bool = false
        var errorMessage: String?

        private let constraintContextService: ConstraintContextService

        init(constraintContextService: ConstraintContextService = ConstraintContextService()) {
            self.constraintContextService = constraintContextService
        }

        func loadDashboard() async {
            isLoading = true
            errorMessage = nil
            do {
                constraintContext = try await constraintContextService.getConstraintContext()
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }
    ```
  - [ ] 1.2: Inject `DashboardViewModel` into the environment in `ContentView.swift` or at the tab level so all Dashboard sub-views can access it via `@Environment`

- [ ] Task 2: Create `DashboardView.swift` scaffold with loading and error states (AC: 3, 4, 5)
  - [ ] 2.1: Create `ios/WorkLifeBalance/Views/Dashboard/DashboardView.swift`:
    ```swift
    import SwiftUI

    struct DashboardView: View {
        @Environment(DashboardViewModel.self) private var viewModel

        var body: some View {
            NavigationStack {
                ZStack {
                    if viewModel.isLoading && viewModel.constraintContext == nil {
                        LoadingView()
                    } else {
                        dashboardContent
                    }
                }
                .navigationTitle("Dashboard")
                .task { await viewModel.loadDashboard() }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                    Task { await viewModel.loadDashboard() }
                }
                .overlay(alignment: .top) {
                    if let error = viewModel.errorMessage {
                        ErrorBannerView(message: error) {
                            Task { await viewModel.loadDashboard() }
                        }
                    }
                }
            }
        }

        @ViewBuilder
        private var dashboardContent: some View {
            ScrollView {
                VStack(spacing: 16) {
                    // Populated in Stories 4.2 - 4.5
                }
                .padding()
            }
        }
    }
    ```

- [ ] Task 3: Wire navigation in `ContentView.swift` (AC: 1)
  - [ ] 3.1: Confirm `ContentView.swift` switches from `SignInView` to `AppTabView`/`AppSplitView` when `AuthViewModel.isAuthenticated == true`
  - [ ] 3.2: Ensure `DashboardViewModel` is injected at the root of the authenticated view hierarchy:
    ```swift
    // In ContentView or AppTabView
    @State private var dashboardViewModel = DashboardViewModel()

    // Applied as:
    AppTabView()
        .environment(dashboardViewModel)
    ```

- [ ] Task 4: Foreground refresh (AC: 6)
  - [ ] 4.1: The `.onReceive(NotificationCenter...)` approach shown in Task 2.1 handles this. Verify `UIApplication.willEnterForegroundNotification` fires reliably during testing by backgrounding the app and returning.

## Dev Notes

- **Constraint Context is the source of truth:** `DashboardViewModel` fetches a single `ConstraintContext` payload via the `getConstraintContext` Callable Function. All dashboard data (eligibility, sick days, cooldown) is derived from this payload — do NOT make separate Firestore reads for user profile fields in this epic.
- **`@Observable` macro:** Use `@Observable` (Swift 5.9+), not `ObservableObject` + `@Published`. This is the project standard. [Source: docs/planning-artifacts/architecture/tech-stack.md#State Management]
- **No Firebase imports in ViewModel:** `DashboardViewModel` delegates all Firebase calls to `ConstraintContextService`. Keep the ViewModel pure and testable.
- **Loading state guard:** Only show `LoadingView` when `constraintContext == nil` (first load). Subsequent refreshes (foreground) should keep existing content visible while the fetch completes to avoid flash-of-empty.
- **Error banner:** `ErrorBannerView` is a shared component in `Views/Shared/ErrorBannerView.swift`. It should accept a `message: String` and a retry action closure. [Source: docs/planning-artifacts/architecture/source-tree.md]
- **`ConstraintContext` model:** `ConstraintContext.swift` is defined in Epic 3. Verify the model is available before implementing this story — it should contain fields sufficient for eligibility, cooldown state, sick day pool, and leave history.
- **async/await exclusively:** No completion handlers. `loadDashboard()` is `async` and called via `.task {}` modifier. [Source: docs/planning-artifacts/architecture/coding-standards.md]

### Project Structure Notes

After this story:
```
ios/WorkLifeBalance/
├── ViewModels/
│   └── DashboardViewModel.swift          # NEW
├── Views/
│   └── Dashboard/
│       └── DashboardView.swift           # NEW (scaffold, content in 4.2–4.5)
```

No new files outside this scope. `ContentView.swift` and `AppTabView.swift`/`AppSplitView.swift` are modified, not created.

### References

- [Source: docs/planning-artifacts/architecture/source-tree.md#ViewModels, Views/Dashboard]
- [Source: docs/planning-artifacts/architecture/tech-stack.md#State Management]
- [Source: docs/planning-artifacts/architecture/coding-standards.md#Swift]
- [Source: docs/planning-artifacts/architecture/core-workflows.md#Workflow 1, Step 1]
- [Source: docs/planning-artifacts/prd/user-journeys.md#Journey 1]

## Dev Agent Record

### Agent Model Used

### Completion Notes List

### Change Log

### File List
