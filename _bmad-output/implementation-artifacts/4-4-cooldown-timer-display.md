# Story 4.4: Cooldown Timer Display

Status: ready-for-dev

## Story

As an employee,
I want to see my PTO cooldown timer on my dashboard showing when I next become eligible,
so that I can plan my leave requests without manually counting days since my last PTO.

## Acceptance Criteria (BDD)

### AC1: Eligible Now — No Cooldown Active
**Given** the constraint context is loaded
**When** `lastPtoEndDate` is nil OR days since `lastPtoEndDate` > `ptoCooldownDays`
**Then** `CooldownTimerView` displays "Eligible now"
**And** uses a green color scheme consistent with `EligibilityBadge`

### AC2: Cooldown Active — Shows Eligibility Date
**Given** the constraint context is loaded
**When** the PTO cooldown is still active
**Then** `CooldownTimerView` displays the date when eligibility resumes
**And** the date format is "MMM d, yyyy" (e.g., "Apr 15, 2026")
**And** the label reads "Eligible from [date]"

### AC3: Cooldown Active — Shows Days Remaining
**Given** cooldown is active
**Then** a secondary line shows the number of days remaining in the cooldown
**Example:** "32 days remaining"

### AC4: Positioned Correctly on Dashboard
**Given** the dashboard is displayed
**Then** `CooldownTimerView` appears below `SickDayBalanceView`
**And** above the request history list (Story 4.5)

### AC5: Updates on Context Refresh
**Given** the dashboard performs a refresh
**When** the constraint context is updated
**Then** `CooldownTimerView` re-renders with the latest cooldown state

### AC6: Accessible Label
**Given** `CooldownTimerView` renders
**Then** eligibility state:
- "Eligible now" → accessibilityLabel: "PTO cooldown: Eligible now"
- Active cooldown → accessibilityLabel: "PTO cooldown: Eligible from [date], [N] days remaining"

### AC7: Edge Case — Cooldown Ends Today
**Given** `daysRemainingInCooldown` is exactly 0
**Then** the view displays "Eligible now" rather than "0 days remaining"

## Tasks / Subtasks

- [ ] Task 1: Add cooldown computed properties to `DashboardViewModel` (AC: 1, 2, 3, 7)
  - [ ] 1.1: Add to `DashboardViewModel.swift`:
    ```swift
    var isCooldownActive: Bool {
        guard let context = constraintContext,
              let lastPtoEndDate = context.user.lastPtoEndDate else {
            return false
        }
        let daysSince = Calendar.current.dateComponents(
            [.day], from: lastPtoEndDate, to: Date()
        ).day ?? 0
        return daysSince <= context.systemConfig.ptoCooldownDays
    }

    var cooldownEligibilityDate: Date? {
        guard isCooldownActive,
              let context = constraintContext,
              let lastPtoEndDate = context.user.lastPtoEndDate else {
            return nil
        }
        return Calendar.current.date(
            byAdding: .day,
            value: context.systemConfig.ptoCooldownDays + 1,
            to: lastPtoEndDate
        )
    }

    var daysRemainingInCooldown: Int {
        guard let eligibilityDate = cooldownEligibilityDate else { return 0 }
        let days = Calendar.current.dateComponents(
            [.day], from: Date(), to: eligibilityDate
        ).day ?? 0
        return max(0, days)
    }
    ```

- [ ] Task 2: Create `CooldownTimerView.swift` (AC: 1, 2, 3, 6, 7)
  - [ ] 2.1: Create `ios/WorkLifeBalance/Views/Dashboard/CooldownTimerView.swift`:
    ```swift
    import SwiftUI

    struct CooldownTimerView: View {
        let eligibilityDate: Date?      // nil = eligible now
        let daysRemaining: Int

        private var isEligibleNow: Bool { eligibilityDate == nil || daysRemaining == 0 }

        private var formattedEligibilityDate: String {
            guard let date = eligibilityDate else { return "" }
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d, yyyy"
            return formatter.string(from: date)
        }

        private var accessibilityText: String {
            if isEligibleNow {
                return "PTO cooldown: Eligible now"
            } else {
                return "PTO cooldown: Eligible from \(formattedEligibilityDate), \(daysRemaining) days remaining"
            }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("PTO Cooldown")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if isEligibleNow {
                        Text("Eligible now")
                            .font(.headline)
                            .foregroundStyle(.green)
                    } else {
                        Text("Eligible from \(formattedEligibilityDate)")
                            .font(.headline)
                            .foregroundStyle(.primary)
                    }
                }
                if !isEligibleNow {
                    Text("\(daysRemaining) days remaining")
                        .font(.caption)
                        .foregroundStyle(.secondary)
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
            CooldownTimerView(eligibilityDate: nil, daysRemaining: 0)
            CooldownTimerView(
                eligibilityDate: Calendar.current.date(byAdding: .day, value: 32, to: Date()),
                daysRemaining: 32
            )
        }
        .padding()
    }
    ```

- [ ] Task 3: Integrate into `DashboardView` (AC: 4)
  - [ ] 3.1: In `DashboardView.swift` `dashboardContent`, add below `SickDayBalanceView`:
    ```swift
    CooldownTimerView(
        eligibilityDate: viewModel.cooldownEligibilityDate,
        daysRemaining: viewModel.daysRemainingInCooldown
    )
    ```

- [ ] Task 4: Add ViewModel unit tests (AC: 1, 2, 3, 7)
  - [ ] 4.1: Extend `DashboardViewModelTests.swift`:
    ```swift
    func testCooldownNotActiveWhenNoLastPTO() {
        let vm = DashboardViewModel()
        vm.constraintContext = makeContext(lastPtoEndDate: nil, cooldownDays: 60)
        XCTAssertFalse(vm.isCooldownActive)
        XCTAssertNil(vm.cooldownEligibilityDate)
        XCTAssertEqual(vm.daysRemainingInCooldown, 0)
    }

    func testCooldownActiveWhenWithinPeriod() {
        let vm = DashboardViewModel()
        let thirtyDaysAgo = Calendar.current.date(byAdding: .day, value: -30, to: Date())!
        vm.constraintContext = makeContext(lastPtoEndDate: thirtyDaysAgo, cooldownDays: 60)
        XCTAssertTrue(vm.isCooldownActive)
        XCTAssertNotNil(vm.cooldownEligibilityDate)
        XCTAssertGreaterThan(vm.daysRemainingInCooldown, 0)
    }

    func testCooldownNotActiveAfterPeriodElapsed() {
        let vm = DashboardViewModel()
        let sixtytOneDaysAgo = Calendar.current.date(byAdding: .day, value: -61, to: Date())!
        vm.constraintContext = makeContext(lastPtoEndDate: sixtytOneDaysAgo, cooldownDays: 60)
        XCTAssertFalse(vm.isCooldownActive)
        XCTAssertNil(vm.cooldownEligibilityDate)
    }

    func testDaysRemainingDoesNotGoNegative() {
        let vm = DashboardViewModel()
        // Set to exactly boundary — 0 days remaining should clamp to 0
        let exactBoundary = Calendar.current.date(byAdding: .day, value: -60, to: Date())!
        vm.constraintContext = makeContext(lastPtoEndDate: exactBoundary, cooldownDays: 60)
        XCTAssertGreaterThanOrEqual(vm.daysRemainingInCooldown, 0)
    }
    ```

## Dev Notes

- **Date arithmetic must use `Calendar.current`:** Do not use raw `TimeInterval` arithmetic for day calculations — it breaks around DST transitions and timezone changes. `Calendar.dateComponents([.day], ...)` is the correct approach. [Source: docs/planning-artifacts/architecture/source-tree.md#Extensions/Date+BusinessDays.swift — see how the project handles date math]
- **`ptoCooldownDays` from system config:** Default is 60 days. The constraint context includes `systemConfig.ptoCooldownDays`. Use this rather than a hardcoded constant so it reflects any Super Admin configuration changes.
- **"Eligible from" date calculation:** `lastPtoEndDate + (cooldownDays + 1) days` is when eligibility resumes. The +1 is because day 60 is still in cooldown (per AC boundary established in Story 3.4: `daysElapsed > cooldownDays` means eligible, not `>=`).
- **`DateFormatter` reuse:** For production, consider creating a static `DateFormatter` instance rather than allocating a new one in each `body` render. However, since `body` is not called excessively, this is acceptable for now. A future refactor can address this.
- **Edge case — `daysRemaining == 0` means eligible now:** This handles the case where the eligibility date is today. Display "Eligible now" rather than a date string for 0-day cooldown.
- **No "timer" in the traditional sense:** Despite the name "Cooldown Timer", this does not tick in real time. It shows a static date computed from the constraint context at load time. Real-time countdown is not required.

### Project Structure Notes

After this story:
```
ios/WorkLifeBalance/
├── ViewModels/
│   └── DashboardViewModel.swift          # MODIFIED (adds cooldown properties)
├── Views/
│   └── Dashboard/
│       ├── DashboardView.swift           # MODIFIED (adds CooldownTimerView)
│       └── CooldownTimerView.swift       # NEW
├── WorkLifeBalanceTests/
│   └── ViewModels/
│       └── DashboardViewModelTests.swift # MODIFIED (adds cooldown tests)
```

### References

- [Source: docs/planning-artifacts/prd/functional-requirements.md#FR16]
- [Source: docs/planning-artifacts/architecture/data-models.md#users — lastPtoEndDate, systemConfig — ptoCooldownDays]
- [Source: docs/planning-artifacts/architecture/source-tree.md#Views/Dashboard/CooldownTimerView.swift]
- [Source: _bmad-output/implementation-artifacts/3-4-cooldown-calculation.md — cooldown boundary rules]
- [Source: docs/planning-artifacts/prd/user-journeys.md#Journey 1 — "cooldown cleared"]

## Dev Agent Record

### Agent Model Used

### Completion Notes List

### Change Log

### File List
