# Story 4.2: Eligibility Status Display

Status: ready-for-dev

## Story

As an employee,
I want to see my current PTO eligibility status prominently on my dashboard,
so that I know at a glance whether I can submit a PTO request without reading through constraint rules.

## Acceptance Criteria (BDD)

### AC1: Eligible State — Green Badge
**Given** the constraint context is loaded
**When** the employee's PTO cooldown has elapsed (days since `lastPtoEndDate` > `ptoCooldownDays`)
**And** no other hard blocking condition exists
**Then** `EligibilityBadge` displays with a green background
**And** the label reads "Eligible"

### AC2: Not Eligible State — Red Badge
**Given** the constraint context is loaded
**When** the employee's PTO cooldown is still active (days since `lastPtoEndDate` ≤ `ptoCooldownDays`)
**Then** `EligibilityBadge` displays with a red background
**And** the label reads "Not Eligible"

### AC3: First-Time User (No Prior PTO)
**Given** the constraint context is loaded
**When** `lastPtoEndDate` is `nil` (employee has never taken PTO)
**Then** `EligibilityBadge` displays with a green background and "Eligible" label
**And** no cooldown warning is shown

### AC4: Badge Is Prominently Positioned
**Given** the dashboard is displayed
**When** the screen loads
**Then** `EligibilityBadge` appears at the top of the dashboard content, above sick day balance and cooldown timer
**And** it is visible without scrolling on any supported iPhone screen size

### AC5: Badge Reflects Context Refresh
**Given** the dashboard has loaded and shows a badge state
**When** `loadDashboard()` completes a subsequent refresh (e.g., foreground return)
**Then** `EligibilityBadge` updates to reflect the latest constraint context
**And** no stale state is shown

### AC6: Badge Accessible
**Given** the `EligibilityBadge` is rendered
**Then** it includes an accessibility label: "Eligibility status: [Eligible / Not Eligible]"
**And** it passes minimum contrast ratio requirements (WCAG AA)

## Tasks / Subtasks

- [ ] Task 1: Add eligibility computed property to `DashboardViewModel` (AC: 1, 2, 3)
  - [ ] 1.1: Add to `DashboardViewModel.swift`:
    ```swift
    var isEligibleForPTO: Bool {
        guard let context = constraintContext else { return false }
        guard let lastPtoEndDate = context.user.lastPtoEndDate else {
            return true // No prior PTO — eligible
        }
        let daysSince = Calendar.current.dateComponents(
            [.day],
            from: lastPtoEndDate,
            to: Date()
        ).day ?? 0
        return daysSince > context.systemConfig.ptoCooldownDays
    }
    ```
  - [ ] 1.2: Verify `ConstraintContext` exposes `user.lastPtoEndDate` (as `Date?`) and `systemConfig.ptoCooldownDays` (as `Int`). If the field names differ in the actual model, adapt accordingly.

- [ ] Task 2: Create `EligibilityBadge.swift` view component (AC: 1, 2, 3, 6)
  - [ ] 2.1: Create `ios/WorkLifeBalance/Views/Dashboard/EligibilityBadge.swift`:
    ```swift
    import SwiftUI

    struct EligibilityBadge: View {
        let isEligible: Bool

        private var label: String { isEligible ? "Eligible" : "Not Eligible" }
        private var badgeColor: Color { isEligible ? .green : .red }

        var body: some View {
            HStack(spacing: 8) {
                Circle()
                    .fill(badgeColor)
                    .frame(width: 12, height: 12)
                Text(label)
                    .font(.headline)
                    .foregroundStyle(badgeColor)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(badgeColor.opacity(0.12))
            .clipShape(Capsule())
            .accessibilityLabel("Eligibility status: \(label)")
        }
    }

    #Preview {
        VStack(spacing: 16) {
            EligibilityBadge(isEligible: true)
            EligibilityBadge(isEligible: false)
        }
        .padding()
    }
    ```

- [ ] Task 3: Integrate `EligibilityBadge` into `DashboardView` (AC: 4, 5)
  - [ ] 3.1: In `DashboardView.swift`, add `EligibilityBadge` as the first element in `dashboardContent`:
    ```swift
    private var dashboardContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                EligibilityBadge(isEligible: viewModel.isEligibleForPTO)
                // Stories 4.3, 4.4, 4.5 add more content below
            }
            .padding()
        }
    }
    ```

- [ ] Task 4: Write ViewModel unit tests for eligibility logic (AC: 1, 2, 3)
  - [ ] 4.1: Create `ios/WorkLifeBalanceTests/ViewModels/DashboardViewModelTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class DashboardViewModelTests: XCTestCase {

        func testEligibleWhenNoPriorPTO() {
            let vm = DashboardViewModel()
            vm.constraintContext = makeContext(lastPtoEndDate: nil, cooldownDays: 60)
            XCTAssertTrue(vm.isEligibleForPTO)
        }

        func testNotEligibleWithinCooldown() {
            let vm = DashboardViewModel()
            let recentDate = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
            vm.constraintContext = makeContext(lastPtoEndDate: recentDate, cooldownDays: 60)
            XCTAssertFalse(vm.isEligibleForPTO)
        }

        func testEligibleAfterCooldownElapsed() {
            let vm = DashboardViewModel()
            let oldDate = Calendar.current.date(byAdding: .day, value: -61, to: Date())!
            vm.constraintContext = makeContext(lastPtoEndDate: oldDate, cooldownDays: 60)
            XCTAssertTrue(vm.isEligibleForPTO)
        }

        func testBoundaryOnExactCooldownDay() {
            let vm = DashboardViewModel()
            let exactBoundary = Calendar.current.date(byAdding: .day, value: -60, to: Date())!
            vm.constraintContext = makeContext(lastPtoEndDate: exactBoundary, cooldownDays: 60)
            XCTAssertFalse(vm.isEligibleForPTO) // day 60 is still in cooldown
        }

        // MARK: - Helpers
        private func makeContext(lastPtoEndDate: Date?, cooldownDays: Int) -> ConstraintContext {
            // Construct a minimal ConstraintContext with the given values
            // Use PreviewData.swift mock builder or a local factory method
            fatalError("Replace with actual ConstraintContext mock builder matching your model")
        }
    }
    ```
  - [ ] 4.2: Replace the `makeContext` helper with the actual `ConstraintContext` mock builder (from `Preview Content/PreviewData.swift` or a dedicated test factory) once the model is confirmed.

## Dev Notes

- **Color semantics:** Use `Color.green` / `Color.red` for now. If a design system color palette is established via `Color+Theme.swift`, switch to the theme colors (e.g., `Color.eligibleGreen`, `Color.ineligibleRed`). [Source: docs/planning-artifacts/architecture/source-tree.md#Extensions/Color+Theme.swift]
- **Eligibility = cooldown only at this stage:** Epic 4 is the dashboard display layer. The constraint engine (Epic 3) already computes warnings. For the badge, derive eligibility from `lastPtoEndDate` + `ptoCooldownDays` via the constraint context. Do not re-run the full constraint engine in the ViewModel.
- **Threshold:** Day 60 is still within cooldown (not eligible). Day 61+ is eligible. This matches the `CooldownCheckerTests.testExactlyAtBoundary()` from Story 3-4.
- **No `nil` guard needed in view:** `EligibilityBadge` always receives a `Bool` from `DashboardViewModel.isEligibleForPTO`. The ViewModel returns `false` when context is nil, so the badge always has a value to display. During loading, `LoadingView` covers the dashboard content anyway.
- **Accessibility:** The `accessibilityLabel` must fully replace the visual representation for VoiceOver users. The colored circle is decorative and should be ignored by screen readers (`accessibilityHidden(true)` on the Circle).
- **PreviewData.swift:** Add `ConstraintContext` preview fixtures (eligible and not eligible) to `ios/WorkLifeBalance/Preview Content/PreviewData.swift` for the `#Preview` macro.

### Project Structure Notes

After this story:
```
ios/WorkLifeBalance/
├── ViewModels/
│   └── DashboardViewModel.swift          # MODIFIED (adds isEligibleForPTO)
├── Views/
│   └── Dashboard/
│       ├── DashboardView.swift           # MODIFIED (adds EligibilityBadge)
│       └── EligibilityBadge.swift        # NEW
├── WorkLifeBalanceTests/
│   └── ViewModels/
│       └── DashboardViewModelTests.swift # NEW
```

### References

- [Source: docs/planning-artifacts/architecture/source-tree.md#Views/Dashboard, ViewModels, WorkLifeBalanceTests/ViewModels]
- [Source: docs/planning-artifacts/prd/functional-requirements.md#FR14]
- [Source: docs/planning-artifacts/prd/user-journeys.md#Journey 1 — "green eligibility status"]
- [Source: docs/planning-artifacts/architecture/data-models.md#users — lastPtoEndDate, systemConfig — ptoCooldownDays]
- [Source: _bmad-output/implementation-artifacts/3-4-cooldown-calculation.md — boundary behavior (day 60 still in cooldown)]

## Dev Agent Record

### Agent Model Used

### Completion Notes List

### Change Log

### File List
