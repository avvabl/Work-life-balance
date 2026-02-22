# Story 3.7: Sick Day Pool Tracking

Status: ready-for-dev

## Story

As an employee,
I want the system to track my sick day usage against my annual pool so I know how many paid sick days remain,
so that I am warned when a sick leave request would exceed my pool and result in unpaid days requiring admin approval.

## Acceptance Criteria (BDD)

### AC1: Sick Day Pool Balance Calculation
**Given** an employee has `sickDaysTotal = 10` and `sickDaysUsed = 3` for the current year
**When** the constraint engine evaluates a sick leave request for 2 business days
**Then** the result indicates the request is within pool (5 remaining after this request)
**And** no constraint warning is generated (green status)

### AC2: Request Exceeding Pool Partially
**Given** an employee has `sickDaysTotal = 10` and `sickDaysUsed = 8` for the current year
**When** the constraint engine evaluates a sick leave request for 4 business days
**Then** the result indicates 2 days are within pool (paid) and 2 days exceed pool (unpaid)
**And** a yellow advisory warning is generated with type `sickDayPoolExceeded`
**And** the warning message includes the number of unpaid days (e.g., "2 of 4 sick days exceed your annual pool and will be unpaid, requiring admin approval")
**And** the warning severity is `yellow`

### AC3: Request Fully Beyond Pool
**Given** an employee has `sickDaysTotal = 10` and `sickDaysUsed = 10` for the current year
**When** the constraint engine evaluates a sick leave request for 3 business days
**Then** the result indicates all 3 days exceed pool (unpaid)
**And** a yellow advisory warning is generated with type `sickDayPoolExceeded`
**And** the warning message indicates all days are unpaid requiring admin approval

### AC4: Year Boundary Reset
**Given** an employee has `sickDaysUsed = 9` for year 2025
**And** the system date context is January 2026
**When** the constraint engine evaluates a sick leave request starting January 5, 2026
**Then** the pool is calculated against the 2026 year (reset to 0 used)
**And** no pool exceeded warning is generated

### AC5: Cross-Year Request Handling
**Given** an employee has `sickDaysUsed = 8` for year 2025 and `sickDaysUsed = 0` for year 2026
**When** the constraint engine evaluates a sick leave request spanning December 29, 2025 to January 2, 2026
**Then** the days in 2025 are counted against the 2025 pool
**And** the days in 2026 are counted against the 2026 pool
**And** warnings are generated appropriately for each year's pool status

### AC6: Auto-Approve Eligibility Within Pool
**Given** an employee has `sickDaysTotal = 10` and `sickDaysUsed = 5`
**When** the constraint engine evaluates a sick leave request for 3 business days (within pool)
**Then** the result includes `autoApproveEligible = true`
**And** no constraint warning is generated

### AC7: Auto-Approve Ineligible Beyond Pool
**Given** an employee has `sickDaysTotal = 10` and `sickDaysUsed = 9`
**When** the constraint engine evaluates a sick leave request for 3 business days (exceeds pool)
**Then** the result includes `autoApproveEligible = false`
**And** a yellow advisory warning is generated

### AC8: Swift and TypeScript Produce Identical Results
**Given** the shared test scenario `sick-pool-partial-exceed` with inputs `{sickDaysUsed: 8, sickDaysTotal: 10, requestedDays: 4}`
**When** the scenario is executed against both `SickDayPoolChecker.swift` and `sick-day-pool-checker.ts`
**Then** both produce identical warning output: type `sickDayPoolExceeded`, severity `yellow`, paidDays `2`, unpaidDays `2`

## Tasks / Subtasks

- [ ] Task 1: Implement `SickDayPoolChecker.swift` (AC: 1, 2, 3, 4, 5, 6, 7)
  - [ ] 1.1: Create the `SickDayPoolChecker` struct in `ios/WorkLifeBalance/ConstraintEngine/SickDayPoolChecker.swift`
    ```swift
    import Foundation

    struct SickDayPoolInput {
        let sickDaysUsed: Int
        let sickDaysTotal: Int
        let requestedBusinessDays: Int
        let requestStartDate: Date
        let requestEndDate: Date
    }

    struct SickDayPoolResult {
        let paidDays: Int
        let unpaidDays: Int
        let remainingAfter: Int
        let autoApproveEligible: Bool
        let warnings: [ConstraintWarning]
    }

    struct SickDayPoolChecker {
        func evaluate(input: SickDayPoolInput) -> SickDayPoolResult
    }
    ```
  - [ ] 1.2: Implement the `evaluate` method computing `remaining = sickDaysTotal - sickDaysUsed`, then `paidDays = min(remaining, requestedBusinessDays)` and `unpaidDays = requestedBusinessDays - paidDays`
  - [ ] 1.3: Implement year boundary detection using `Calendar.current.component(.year, from:)` on start and end dates; if they span years, split business days proportionally per year
  - [ ] 1.4: Generate `ConstraintWarning` with type `.sickDayPoolExceeded`, severity `.yellow`, and descriptive message when `unpaidDays > 0`
  - [ ] 1.5: Set `autoApproveEligible = (unpaidDays == 0)`

- [ ] Task 2: Implement `sick-day-pool-checker.ts` (AC: 1, 2, 3, 4, 5, 6, 7)
  - [ ] 2.1: Create `functions/src/constraint-engine/sick-day-pool-checker.ts`
    ```typescript
    export interface SickDayPoolInput {
      sickDaysUsed: number;
      sickDaysTotal: number;
      requestedBusinessDays: number;
      requestStartDate: string; // ISO date
      requestEndDate: string;   // ISO date
    }

    export interface SickDayPoolResult {
      paidDays: number;
      unpaidDays: number;
      remainingAfter: number;
      autoApproveEligible: boolean;
      warnings: ConstraintWarning[];
    }

    export function evaluateSickDayPool(
      input: SickDayPoolInput
    ): SickDayPoolResult {
      // Implementation
    }
    ```
  - [ ] 2.2: Mirror the Swift logic exactly: compute remaining, paidDays, unpaidDays
  - [ ] 2.3: Implement year boundary detection using date parsing and year comparison
  - [ ] 2.4: Generate warning objects matching the shared `ConstraintWarning` interface when `unpaidDays > 0`

- [ ] Task 3: Add shared test scenarios for sick day pool (AC: 8)
  - [ ] 3.1: Add scenarios to `shared-test-scenarios/constraint-scenarios.json` under a `sickDayPool` key:
    ```json
    {
      "sickDayPool": [
        {
          "name": "within-pool",
          "input": { "sickDaysUsed": 3, "sickDaysTotal": 10, "requestedBusinessDays": 2 },
          "expected": { "paidDays": 2, "unpaidDays": 0, "autoApproveEligible": true, "warningCount": 0 }
        },
        {
          "name": "partial-exceed",
          "input": { "sickDaysUsed": 8, "sickDaysTotal": 10, "requestedBusinessDays": 4 },
          "expected": { "paidDays": 2, "unpaidDays": 2, "autoApproveEligible": false, "warningCount": 1, "warningType": "sickDayPoolExceeded" }
        },
        {
          "name": "fully-exhausted",
          "input": { "sickDaysUsed": 10, "sickDaysTotal": 10, "requestedBusinessDays": 3 },
          "expected": { "paidDays": 0, "unpaidDays": 3, "autoApproveEligible": false, "warningCount": 1 }
        },
        {
          "name": "year-boundary-reset",
          "input": { "sickDaysUsed": 9, "sickDaysTotal": 10, "requestedBusinessDays": 2, "requestYear": 2026, "dataYear": 2025 },
          "expected": { "paidDays": 2, "unpaidDays": 0, "autoApproveEligible": true, "warningCount": 0 }
        }
      ]
    }
    ```

- [ ] Task 4: Integrate with `ConstraintEngine.swift` (AC: 1, 6, 7)
  - [ ] 4.1: Add `SickDayPoolChecker` invocation in `ConstraintEngine.evaluate()` when `leaveType == .sick`
  - [ ] 4.2: Pass `sickDaysUsed` and `sickDaysTotal` from user data, `requestedBusinessDays` from the computed business days
  - [ ] 4.3: Merge `SickDayPoolResult.warnings` into the engine's overall warnings array

- [ ] Task 5: Integrate with `constraint-engine.ts` (AC: 1, 6, 7)
  - [ ] 5.1: Import and invoke `evaluateSickDayPool` in the server-side `evaluateConstraints()` function when `leaveType === "sick"`
  - [ ] 5.2: Merge returned warnings into the overall constraint result

## Dev Notes

- **Pure Swift Requirement:** `SickDayPoolChecker.swift` must have zero Firebase imports. It receives all data as plain struct inputs, keeping it testable and deterministic.
- **Default Pool Size:** `sickDaysTotal` defaults to 10 per year (FR37), sourced from `systemConfig/global.sickDaysPerYear`. The value is passed into the checker; the checker does not read Firestore.
- **Year Reset Logic:** The sick day pool resets on January 1 each year (FR37). The checker must determine which year(s) the request falls in. For single-year requests, compare against that year's pool. For cross-year requests, split the business days by year and evaluate each year's portion separately.
- **Auto-Approval Path:** When all requested sick days are within pool, the server-side submission flow can auto-approve (FR38) without routing to admin queue. This flag is set by the checker but acted upon by the submission Cloud Function (Epic 5).
- **Unpaid Flagging:** Days beyond pool are flagged as unpaid (FR39). The `isPaid` field on the leave request should reflect this. The constraint engine signals it; the submission flow applies it.
- **Warning Message Format:** Use clear, user-facing language. Example: "2 of 4 sick days exceed your annual pool of 10 and will be unpaid, requiring admin approval."
- **Business Days Input:** The `requestedBusinessDays` is pre-computed by `BusinessDayCalculator` (Story 3-3) before being passed to this checker. This checker does not recalculate business days.

### Project Structure Notes

After completion:
```
ios/WorkLifeBalance/ConstraintEngine/
├── ConstraintEngine.swift
├── BusinessDayCalculator.swift
├── CooldownChecker.swift
├── PairGroupResolver.swift
├── EventZoneChecker.swift
├── SickDayPoolChecker.swift              # NEW
└── SpecialLeaveDurationChecker.swift

functions/src/constraint-engine/
├── constraint-engine.ts
├── business-day-calculator.ts
├── cooldown-checker.ts
├── pair-group-resolver.ts
├── event-zone-checker.ts
├── sick-day-pool-checker.ts              # NEW
└── special-leave-duration-checker.ts

shared-test-scenarios/
└── constraint-scenarios.json             # MODIFIED (sickDayPool section added)
```

### References

- FR37: 10-day annual sick day pool, reset January 1
- FR38: Auto-approve sick days within pool
- FR39: Sick days beyond pool flagged as unpaid requiring approval
- FR44: Year boundary transitions
- Story 3-3: Business Day Calculator (dependency for business day count)
- Story 3-1: Client-Side Constraint Engine (integration point)
- Story 3-2: Server-Side Constraint Validation (integration point)

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
