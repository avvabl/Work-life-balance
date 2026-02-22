# Story 4.7: Adaptive Layout — iPhone and iPad

Status: ready-for-dev

## Story

As an employee using either an iPhone or iPad,
I want the dashboard to adapt its layout to make optimal use of the available screen space,
so that the information density and navigation feel native to my device.

## Acceptance Criteria (BDD)

### AC1: iPhone — Tab Bar Navigation
**Given** the app runs on iPhone (compact horizontal size class)
**When** the user is authenticated and the dashboard loads
**Then** `AppTabView` is the root navigation container
**And** it shows a tab bar with tabs: Dashboard, Calendar, Requests, Settings (Admin/Super Admin see additional tabs)
**And** the Dashboard tab is selected by default after sign-in

### AC2: iPad — Split View Navigation
**Given** the app runs on iPad (regular horizontal size class)
**When** the user is authenticated and the dashboard loads
**Then** `AppSplitView` is the root navigation container using `NavigationSplitView`
**And** the sidebar lists navigation items: Dashboard, Calendar, Requests, Settings
**And** Dashboard is the initially selected detail view

### AC3: `DashboardView` Adapts to Width
**Given** `DashboardView` renders on iPhone (narrower)
**Then** content cards display in a single column with full-width cards
**Given** `DashboardView` renders on iPad in regular size class
**Then** the eligibility badge, sick day balance, and cooldown timer arrange in a 2-column grid or wider card layout
**And** the request history list takes full available width

### AC4: iPhone — Navigation Title in Tab Context
**Given** `DashboardView` is embedded in `AppTabView`
**Then** the `NavigationStack` title "Dashboard" renders in the navigation bar
**And** it uses `.navigationBarTitleDisplayMode(.large)` on iPhone

### AC5: iPad — Detail Column Shows Dashboard
**Given** `AppSplitView` is displayed
**When** the user selects "Dashboard" in the sidebar
**Then** `DashboardView` renders in the detail column
**And** the sidebar can be collapsed using the standard iPadOS swipe/button behavior

### AC6: Tab Icons and Labels
**Given** `AppTabView` renders the tab bar
**Then** each tab has:
- Dashboard: `house.fill` SF Symbol
- Calendar: `calendar` SF Symbol
- Requests: `doc.text.fill` SF Symbol (or `list.bullet`)
- Settings: `gear` SF Symbol

### AC7: Size Class Detection Is Implicit via SwiftUI Containers
**Given** `ContentView` selects between `AppTabView` and `AppSplitView`
**Then** the decision is based on whether the device is iPhone vs. iPad at app initialization
**Or** use `@Environment(\.horizontalSizeClass)` to dynamically swap on iPad Split Screen multitasking

## Tasks / Subtasks

- [ ] Task 1: Create `AppTabView.swift` for iPhone (AC: 1, 4, 6)
  - [ ] 1.1: Create `ios/WorkLifeBalance/Navigation/AppTabView.swift`:
    ```swift
    import SwiftUI

    struct AppTabView: View {
        @Environment(DashboardViewModel.self) private var dashboardViewModel

        var body: some View {
            TabView {
                Tab("Dashboard", systemImage: "house.fill") {
                    DashboardView()
                }
                Tab("Calendar", systemImage: "calendar") {
                    // CalendarView — Epic 6
                    Text("Calendar — Coming Soon")
                }
                Tab("Requests", systemImage: "doc.text.fill") {
                    // LeaveRequestFormView — Epic 5
                    Text("Requests — Coming Soon")
                }
                Tab("Settings", systemImage: "gear") {
                    // Admin/Settings — Epic 7+
                    Text("Settings — Coming Soon")
                }
            }
        }
    }
    ```
  - [ ] 1.2: Use the iOS 18 `Tab` API (available in Xcode 16 / iOS 18). If targeting iOS 17 as minimum, use `TabView` with `.tabItem {}` modifier instead:
    ```swift
    // iOS 17-compatible alternative:
    TabView {
        DashboardView()
            .tabItem { Label("Dashboard", systemImage: "house.fill") }
        // ...
    }
    ```
    Check the minimum deployment target set in the Xcode project (target is iOS 17+). [Source: docs/planning-artifacts/architecture/tech-stack.md#SwiftUI iOS 17+]

- [ ] Task 2: Create `AppSplitView.swift` for iPad (AC: 2, 5)
  - [ ] 2.1: Create `ios/WorkLifeBalance/Navigation/AppSplitView.swift`:
    ```swift
    import SwiftUI

    struct AppSplitView: View {
        @State private var selectedItem: SidebarItem? = .dashboard

        enum SidebarItem: String, CaseIterable, Identifiable {
            case dashboard, calendar, requests, settings
            var id: String { rawValue }

            var label: String {
                switch self {
                case .dashboard: "Dashboard"
                case .calendar: "Calendar"
                case .requests: "Requests"
                case .settings: "Settings"
                }
            }

            var icon: String {
                switch self {
                case .dashboard: "house.fill"
                case .calendar: "calendar"
                case .requests: "doc.text.fill"
                case .settings: "gear"
                }
            }
        }

        var body: some View {
            NavigationSplitView {
                List(SidebarItem.allCases, selection: $selectedItem) { item in
                    Label(item.label, systemImage: item.icon)
                }
                .navigationTitle("WorkLifeBalance")
            } detail: {
                switch selectedItem {
                case .dashboard, nil:
                    DashboardView()
                case .calendar:
                    Text("Calendar — Coming Soon")
                case .requests:
                    Text("Requests — Coming Soon")
                case .settings:
                    Text("Settings — Coming Soon")
                }
            }
        }
    }
    ```

- [ ] Task 3: Update `ContentView.swift` to select container based on device (AC: 7)
  - [ ] 3.1: Update `ios/WorkLifeBalance/App/ContentView.swift`:
    ```swift
    import SwiftUI

    struct ContentView: View {
        @Environment(AuthViewModel.self) private var authViewModel
        @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        @State private var dashboardViewModel = DashboardViewModel()

        var body: some View {
            if authViewModel.isAuthenticated {
                if horizontalSizeClass == .regular {
                    AppSplitView()
                        .environment(dashboardViewModel)
                } else {
                    AppTabView()
                        .environment(dashboardViewModel)
                }
            } else {
                SignInView()
            }
        }
    }
    ```
  - [ ] 3.2: `@Environment(\.horizontalSizeClass)` handles both:
    - iPhone (always `.compact`)
    - iPad full-screen (`.regular`)
    - iPad Split Screen / Slide Over (may switch to `.compact`) — this is handled automatically

- [ ] Task 4: Adapt `DashboardView` layout for wide screens (AC: 3)
  - [ ] 4.1: Add responsive grid layout to `DashboardView.swift` for the metric cards:
    ```swift
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @ViewBuilder
    private var metricsSection: some View {
        if horizontalSizeClass == .regular {
            // iPad: 2-column grid for eligibility, sick days, cooldown
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                EligibilityBadge(isEligible: viewModel.isEligibleForPTO)
                SickDayBalanceView(
                    remaining: viewModel.sickDaysRemaining,
                    total: viewModel.sickDaysTotal
                )
                CooldownTimerView(
                    eligibilityDate: viewModel.cooldownEligibilityDate,
                    daysRemaining: viewModel.daysRemainingInCooldown
                )
            }
        } else {
            // iPhone: single column
            VStack(spacing: 12) {
                EligibilityBadge(isEligible: viewModel.isEligibleForPTO)
                SickDayBalanceView(
                    remaining: viewModel.sickDaysRemaining,
                    total: viewModel.sickDaysTotal
                )
                CooldownTimerView(
                    eligibilityDate: viewModel.cooldownEligibilityDate,
                    daysRemaining: viewModel.daysRemainingInCooldown
                )
            }
        }
    }
    ```
  - [ ] 4.2: Update `dashboardContent` to call `metricsSection` instead of individual views.

- [ ] Task 5: Manual testing matrix (AC: 1, 2, 3, 4, 5)
  - [ ] 5.1: Test on iPhone 15 Pro simulator — tab bar visible, single column layout
  - [ ] 5.2: Test on iPad Pro 12.9" simulator — split view, 2-column metrics
  - [ ] 5.3: Test iPad Split Screen: drag another app to 50% split — sidebar collapses, `DashboardView` single-column
  - [ ] 5.4: Test rotation on iPad — portrait sidebar collapsed → landscape sidebar visible

## Dev Notes

- **`NavigationSplitView` is iOS 16+ / iPadOS 16+:** Minimum target is iOS 17, so this is safe to use unconditionally. [Source: docs/planning-artifacts/architecture/tech-stack.md#SwiftUI iOS 17+]
- **`Tab` vs `.tabItem`:** iOS 18 introduced the new `Tab` API in `TabView`. Since the project targets iOS 17+, use the `.tabItem` modifier approach unless the project explicitly adopts iOS 18 as minimum. Check `IPHONEOS_DEPLOYMENT_TARGET` in the Xcode project settings before choosing.
- **`DashboardViewModel` injection:** `dashboardViewModel` is created once in `ContentView` and passed via `.environment()` to both `AppTabView` and `AppSplitView`. This ensures the same instance is shared across the navigation hierarchy. Do NOT create separate instances in the sub-containers.
- **`horizontalSizeClass` in DashboardView:** The view reads `horizontalSizeClass` from the environment to adapt layout. This works correctly even in iPad Split Screen where the size class can dynamically change while the app is running.
- **Placeholder tabs:** Calendar (Epic 6), Requests (Epic 5), Settings (Epic 7+) are stubs for now. Use `Text("... — Coming Soon")` placeholder views. Do NOT implement these — they will be replaced in their respective epics.
- **`AppRouter.swift`:** The architecture lists `AppRouter.swift` for programmatic navigation. This is a future concern — for Epic 4, the navigation needs are fully covered by `AppTabView`/`AppSplitView` and `NavigationStack` inside `DashboardView`. Do not implement `AppRouter` in this story.
- **No landscape-specific layouts for iPhone:** The responsive layout applies to iPad only. iPhone landscape is handled by the standard `NavigationStack` + scroll behavior and does not require special treatment.

### Project Structure Notes

After this story:
```
ios/WorkLifeBalance/
├── App/
│   └── ContentView.swift                 # MODIFIED (adds size class check, environment injection)
├── Navigation/
│   ├── AppTabView.swift                  # NEW
│   └── AppSplitView.swift                # NEW
├── Views/
│   └── Dashboard/
│       └── DashboardView.swift           # MODIFIED (adds horizontalSizeClass grid layout)
```

### References

- [Source: docs/planning-artifacts/architecture/source-tree.md#Navigation — AppTabView.swift, AppSplitView.swift, AppRouter.swift]
- [Source: docs/planning-artifacts/architecture/tech-stack.md#SwiftUI iOS 17+ / iPadOS 17+, NavigationStack / NavigationSplitView iOS 16+]
- [Source: docs/planning-artifacts/architecture/high-level-architecture.md — iOS App (iPhone) + iPadOS App (iPad) shared SwiftUI codebase]
- [Source: docs/planning-artifacts/epics/epic-04-employee-dashboard.md — "Dashboard adapts layout for iPhone and iPad screen sizes"]

## Dev Agent Record

### Agent Model Used

### Completion Notes List

### Change Log

### File List
