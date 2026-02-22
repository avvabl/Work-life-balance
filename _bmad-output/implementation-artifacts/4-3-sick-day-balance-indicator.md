# Story 4.3: Sick Day Balance Indicator

Status: ready-for-dev

## Story

As an employee,
I want to see my current sick day balance displayed as X/10 on my dashboard,
so that I know exactly how many paid sick days I have remaining before planning sick leave.

## Acceptance Criteria (BDD)

### AC1: Balance Displayed as X/10 Format
**Given** the constraint context is loaded
**When** `DashboardView` renders
**Then** `SickDayBalanceView` displays the remaining sick days as "X/10"
**Where** X = `sickDaysTotal - sickDaysUsed` from the constraint context user data
**And** the denominator reflects `sickDaysTotal` (configurable, default 10)

### AC2: Visual Indicator for Healthy Balance
**Given** the employee has 6 or more sick days remaining
**When** `SickDayBalanceView` renders
**Then** the indicator uses a green color scheme
**And** a progress bar or similar visual shows the proportion remaining

### AC3: Visual Indicator for Low Balance
**Given** the employee has 3–5 sick days remaining
**When** `SickDayBalanceView` renders
**Then** the indicator uses an orange/yellow color scheme to signal caution

### AC4: Visual Indicator for Exhausted/Near-Exhausted Balance
**Given** the employee has 0–2 sick days remaining
**When** `SickDayBalanceView` renders
**Then** the indicator uses a red color scheme
**And** if balance is exactly 0, the label reads "0/10 — Additional sick leave will be unpaid"

### AC5: Balance Positioned Below Eligibility Badge
**Given** the dashboard is displayed
**Then** `SickDayBalanceView` appears below `EligibilityBadge` and above `CooldownTimerView`
**And** it is visible without scrolling on standard iPhone screen sizes

### AC6: Balance Reflects Latest Context
**Given** the dashboard performs a context refresh (e.g., foreground return)
**When** `constraintContext` is updated with new `sickDaysUsed`
**Then** `SickDayBalanceView` re-renders with the correct updated balance

### AC7: Accessible Label
**Given** `SickDayBalanceView` renders
**Then** it has an accessibility label: "Sick day balance: [X] of [total] remaining"

## Tasks / Subtasks

- [ ] Task 1: Add sick day computed properties to `DashboardViewModel` (AC: 1, 6)
  - [ ] 1.1: Add to `DashboardViewModel.swift`:
    ```swift
    var sickDaysRemaining: Int {
        guard let context = constraintContext else { return 0 }
        return max(0, context.user.sickDaysTotal - context.user.sickDaysUsed)
    }

    var sickDaysTotal: Int {
        constraintContext?.user.sickDaysTotal ?? 10
    }

    var sickDayBalanceFraction: Double {
        guard sickDaysTotal > 0 else { return 0 }
        return Double(sickDaysRemaining) / Double(sickDaysTotal)
    }
    ```

- [ ] Task 2: Create `SickDayBalanceView.swift` (AC: 1, 2, 3, 4, 7)
  - [ ] 2.1: Create `ios/WorkLifeBalance/Views/Dashboard/SickDayBalanceView.swift`:
    ```swift
    import SwiftUI

    struct SickDayBalanceView: View {
        let remaining: Int
        let total: Int

        private var fraction: Double {
            guard total > 0 else { return 0 }
            return Double(remaining) / Double(total)
        }

        private var indicatorColor: Color {
            switch remaining {
            case 6...: return .green
            case 3...5: return .orange
            default: return .red
            }
        }

        private var accessibilityText: String {
            "Sick day balance: \(remaining) of \(total) remaining"
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Sick Days")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(remaining)/\(total)")
                        .font(.headline)
                        .foregroundStyle(indicatorColor)
                }
                ProgressView(value: fraction)
                    .tint(indicatorColor)
                    .accessibilityHidden(true)

                if remaining == 0 {
                    Text("Additional sick leave will be unpaid")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            .padding(16)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityText)
        }
    }

    #Preview {
        VStack(spacing: 12) {
            SickDayBalanceView(remaining: 8, total: 10)
            SickDayBalanceView(remaining: 4, total: 10)
            SickDayBalanceView(remaining: 1, total: 10)
            SickDayBalanceView(remaining: 0, total: 10)
        }
        .padding()
    }
    ```

- [ ] Task 3: Integrate into `DashboardView` (AC: 5)
  - [ ] 3.1: In `DashboardView.swift` `dashboardContent`, add below `EligibilityBadge`:
    ```swift
    SickDayBalanceView(
        remaining: viewModel.sickDaysRemaining,
        total: viewModel.sickDaysTotal
    )
    ```

- [ ] Task 4: Add ViewModel unit tests (AC: 1, 2, 3, 4)
  - [ ] 4.1: Extend `DashboardViewModelTests.swift`:
    ```swift
    func testSickDaysRemainingCalculation() {
        let vm = DashboardViewModel()
        vm.constraintContext = makeContext(sickDaysUsed: 3, sickDaysTotal: 10)
        XCTAssertEqual(vm.sickDaysRemaining, 7)
    }

    func testSickDaysRemainingDoesNotGoNegative() {
        let vm = DashboardViewModel()
        vm.constraintContext = makeContext(sickDaysUsed: 12, sickDaysTotal: 10)
        XCTAssertEqual(vm.sickDaysRemaining, 0)
    }

    func testSickDayFractionFullPool() {
        let vm = DashboardViewModel()
        vm.constraintContext = makeContext(sickDaysUsed: 0, sickDaysTotal: 10)
        XCTAssertEqual(vm.sickDayBalanceFraction, 1.0, accuracy: 0.001)
    }

    func testSickDayFractionExhausted() {
        let vm = DashboardViewModel()
        vm.constraintContext = makeContext(sickDaysUsed: 10, sickDaysTotal: 10)
        XCTAssertEqual(vm.sickDayBalanceFraction, 0.0, accuracy: 0.001)
    }
    ```

## Dev Notes

- **Source of truth:** Sick day data comes from `constraintContext.user.sickDaysUsed` and `constraintContext.user.sickDaysTotal`. Do NOT make a separate Firestore read to `users/{uid}` — the constraint context payload already includes this data.
- **`max(0, ...)` guard:** Edge case: if `sickDaysUsed > sickDaysTotal` (admin manually corrected or data inconsistency), clamp to 0 rather than showing a negative value.
- **Color thresholds:**
  - 6+: green (healthy)
  - 3–5: orange (caution)
  - 0–2: red (critical / exhausted)
  These are defined in the view component, not the ViewModel, so they can be adjusted without model changes.
- **Progress bar:** Use SwiftUI native `ProgressView(value:)` with `.tint()`. This is available from iOS 15+. Our minimum is iOS 17, so no compatibility concerns.
- **`sickDaysTotal` is configurable:** `systemConfig.sickDaysPerYear` is the source. Default is 10. Surface it via the constraint context so the view dynamically adjusts if Super Admin changes the pool size.
- **"Unpaid" note:** Only show the unpaid note when `remaining == 0`. At balance 1, the employee still has 1 paid sick day — only when it hits 0 is the next request immediately unpaid.
- **Year boundary:** On January 1, the scheduled Cloud Function resets `sickDaysUsed` to 0. The next `getConstraintContext()` call will reflect the reset automatically. No client-side handling needed.

### Project Structure Notes

After this story:
```
ios/WorkLifeBalance/
├── ViewModels/
│   └── DashboardViewModel.swift          # MODIFIED (adds sick day properties)
├── Views/
│   └── Dashboard/
│       ├── DashboardView.swift           # MODIFIED (adds SickDayBalanceView)
│       └── SickDayBalanceView.swift      # NEW
├── WorkLifeBalanceTests/
│   └── ViewModels/
│       └── DashboardViewModelTests.swift # MODIFIED (adds sick day tests)
```

### References

- [Source: docs/planning-artifacts/prd/functional-requirements.md#FR15]
- [Source: docs/planning-artifacts/architecture/data-models.md#users — sickDaysUsed, sickDaysTotal, systemConfig — sickDaysPerYear]
- [Source: docs/planning-artifacts/architecture/source-tree.md#Views/Dashboard/SickDayBalanceView.swift]
- [Source: docs/planning-artifacts/architecture/core-workflows.md#Workflow 6 — Year Boundary Handling]
- [Source: docs/planning-artifacts/prd/user-journeys.md#Journey 3 — "1/10 sick days remaining"]

## Dev Agent Record

### Agent Model Used

### Completion Notes List

### Change Log

### File List
