# Story 3.8: Special Leave Auto-Approval

Status: ready-for-dev

## Story

As an employee requesting special leave (paternal, maternal, or bereavement),
I want the system to automatically determine whether my request falls within the configured default duration,
so that requests within the default duration are auto-approve eligible and any extension days are flagged as unpaid requiring admin approval.

## Acceptance Criteria (BDD)

### AC1: Request Within Default Duration
**Given** the system config has `specialLeaveDurations.paternal = 10` business days
**And** an employee submits a paternal leave request for 10 business days
**When** the constraint engine evaluates the request
**Then** the result indicates all days are within default duration
**And** `autoApproveEligible = true`
**And** no constraint warning is generated (green status)

### AC2: Request Exceeding Default Duration
**Given** the system config has `specialLeaveDurations.paternal = 10` business days
**And** an employee submits a paternal leave request for 15 business days
**When** the constraint engine evaluates the request
**Then** the result indicates 10 days are within default duration (paid) and 5 days are extension (unpaid)
**And** a yellow advisory warning is generated with type `specialLeaveExtension`
**And** the warning message includes the extension days count (e.g., "5 of 15 paternal leave days exceed the default 10-day duration and will be unpaid, requiring admin approval")
**And** `autoApproveEligible = false`

### AC3: Maternal Leave Default Duration
**Given** the system config has `specialLeaveDurations.maternal = 60` business days
**And** an employee submits a maternal leave request for 60 business days
**When** the constraint engine evaluates the request
**Then** all days are within default duration
**And** `autoApproveEligible = true`
**And** no warning is generated

### AC4: Bereavement Leave Default Duration
**Given** the system config has `specialLeaveDurations.bereavement = 5` business days
**And** an employee submits a bereavement leave request for 7 business days
**When** the constraint engine evaluates the request
**Then** 5 days are within default (paid) and 2 days are extension (unpaid)
**And** a yellow advisory warning is generated with type `specialLeaveExtension`
**And** `autoApproveEligible = false`

### AC5: Non-Special Leave Types Ignored
**Given** a leave request with `leaveType = "pto"`
**When** the constraint engine evaluates the request through the special leave checker
**Then** the checker returns an empty result with no warnings
**And** `autoApproveEligible` is not set by this checker (deferred to other checkers)

### AC6: Configurable Durations from SystemConfig
**Given** a super admin changes `specialLeaveDurations.paternal` from 10 to 15 in systemConfig
**When** the constraint engine evaluates a new paternal leave request for 12 business days
**Then** the evaluation uses the updated value of 15
**And** the request is within default duration (no warning)

### AC7: Swift and TypeScript Produce Identical Results
**Given** the shared test scenario `special-leave-paternal-exceed` with inputs `{leaveType: "paternal", requestedDays: 15, defaultDuration: 10}`
**When** the scenario is executed against both `SpecialLeaveDurationChecker.swift` and `special-leave-duration-checker.ts`
**Then** both produce identical output: type `specialLeaveExtension`, severity `yellow`, paidDays `10`, unpaidDays `5`

## Tasks / Subtasks

- [ ] Task 1: Implement `SpecialLeaveDurationChecker.swift` (AC: 1, 2, 3, 4, 5, 6)
  - [ ] 1.1: Create the struct in `ios/WorkLifeBalance/ConstraintEngine/SpecialLeaveDurationChecker.swift`
    ```swift
    import Foundation

    struct SpecialLeaveDurationInput {
        let leaveType: LeaveType
        let requestedBusinessDays: Int
        let defaultDurations: SpecialLeaveDurations
    }

    struct SpecialLeaveDurations {
        let paternal: Int
        let maternal: Int
        let bereavement: Int
    }

    struct SpecialLeaveDurationResult {
        let paidDays: Int
        let unpaidDays: Int
        let autoApproveEligible: Bool
        let warnings: [ConstraintWarning]
    }

    struct SpecialLeaveDurationChecker {
        func evaluate(
            input: SpecialLeaveDurationInput
        ) -> SpecialLeaveDurationResult?
    }
    ```
  - [ ] 1.2: Implement `evaluate`: return `nil` for non-special leave types (`pto`, `sick`)
  - [ ] 1.3: Look up the default duration for the specific leave type from `defaultDurations`
  - [ ] 1.4: Compute `paidDays = min(defaultDuration, requestedBusinessDays)` and `unpaidDays = max(0, requestedBusinessDays - defaultDuration)`
  - [ ] 1.5: Generate `ConstraintWarning` with type `.specialLeaveExtension` when `unpaidDays > 0`
  - [ ] 1.6: Set `autoApproveEligible = (unpaidDays == 0)`

- [ ] Task 2: Implement `special-leave-duration-checker.ts` (AC: 1, 2, 3, 4, 5, 6)
  - [ ] 2.1: Create `functions/src/constraint-engine/special-leave-duration-checker.ts`
    ```typescript
    export interface SpecialLeaveDurationInput {
      leaveType: LeaveType;
      requestedBusinessDays: number;
      defaultDurations: {
        paternal: number;
        maternal: number;
        bereavement: number;
      };
    }

    export interface SpecialLeaveDurationResult {
      paidDays: number;
      unpaidDays: number;
      autoApproveEligible: boolean;
      warnings: ConstraintWarning[];
    }

    export function evaluateSpecialLeaveDuration(
      input: SpecialLeaveDurationInput
    ): SpecialLeaveDurationResult | null {
      // Return null for non-special leave types
    }
    ```
  - [ ] 2.2: Mirror the Swift logic exactly: guard for special leave types, compute paid/unpaid split
  - [ ] 2.3: Use a lookup map for leave type to duration: `{ paternal: input.defaultDurations.paternal, ... }`
  - [ ] 2.4: Generate warning when `unpaidDays > 0`

- [ ] Task 3: Add shared test scenarios (AC: 7)
  - [ ] 3.1: Add scenarios to `shared-test-scenarios/constraint-scenarios.json` under `specialLeaveDuration`:
    ```json
    {
      "specialLeaveDuration": [
        {
          "name": "paternal-within-default",
          "input": { "leaveType": "paternal", "requestedBusinessDays": 8, "defaultDuration": 10 },
          "expected": { "paidDays": 8, "unpaidDays": 0, "autoApproveEligible": true, "warningCount": 0 }
        },
        {
          "name": "paternal-exceed-default",
          "input": { "leaveType": "paternal", "requestedBusinessDays": 15, "defaultDuration": 10 },
          "expected": { "paidDays": 10, "unpaidDays": 5, "autoApproveEligible": false, "warningCount": 1, "warningType": "specialLeaveExtension" }
        },
        {
          "name": "maternal-within-default",
          "input": { "leaveType": "maternal", "requestedBusinessDays": 60, "defaultDuration": 60 },
          "expected": { "paidDays": 60, "unpaidDays": 0, "autoApproveEligible": true, "warningCount": 0 }
        },
        {
          "name": "bereavement-exceed-default",
          "input": { "leaveType": "bereavement", "requestedBusinessDays": 7, "defaultDuration": 5 },
          "expected": { "paidDays": 5, "unpaidDays": 2, "autoApproveEligible": false, "warningCount": 1 }
        },
        {
          "name": "pto-ignored",
          "input": { "leaveType": "pto", "requestedBusinessDays": 5, "defaultDuration": 10 },
          "expected": { "result": null }
        }
      ]
    }
    ```

- [ ] Task 4: Integrate with `ConstraintEngine.swift` (AC: 1, 5)
  - [ ] 4.1: Add `SpecialLeaveDurationChecker` invocation in `ConstraintEngine.evaluate()` for all leave types (checker self-filters)
  - [ ] 4.2: If result is non-nil, merge warnings and auto-approve flag into overall result

- [ ] Task 5: Integrate with `constraint-engine.ts` (AC: 1, 5)
  - [ ] 5.1: Import and invoke `evaluateSpecialLeaveDuration` in the server-side evaluator
  - [ ] 5.2: If result is non-null, merge warnings into overall constraint result

## Dev Notes

- **Pure Swift Requirement:** `SpecialLeaveDurationChecker.swift` has zero Firebase imports. Default durations are passed in as plain values from the ViewModel layer, which reads them from Firestore.
- **Nil/Null Return Pattern:** When the leave type is not a special leave type, the checker returns `nil` (Swift) / `null` (TypeScript). The calling engine checks for this and skips merging. This keeps the checker focused on its responsibility.
- **Default Duration Source:** Values come from `systemConfig/global.specialLeaveDurations` document:
  ```json
  {
    "specialLeaveDurations": {
      "paternal": 10,
      "maternal": 60,
      "bereavement": 5
    }
  }
  ```
- **Auto-Approval Path:** Like sick days (Story 3-7), auto-approval eligibility is signaled by the checker but acted upon by the submission Cloud Function in Epic 5 (FR40).
- **Extension Days = Unpaid:** Days beyond the default duration are flagged as unpaid. The server submission flow uses this to set `isPaid = false` for extension portion and route to admin queue.
- **LeaveType Enum:** Ensure consistency between Swift (`LeaveType` enum) and TypeScript (`LeaveType` type alias). Both should include: `pto`, `sick`, `paternal`, `maternal`, `bereavement`.
- **Warning Message Clarity:** Messages should name the leave type and include both the requested and default duration numbers for user clarity.

### Project Structure Notes

After completion:
```
ios/WorkLifeBalance/ConstraintEngine/
├── ConstraintEngine.swift
├── BusinessDayCalculator.swift
├── CooldownChecker.swift
├── PairGroupResolver.swift
├── EventZoneChecker.swift
├── SickDayPoolChecker.swift
└── SpecialLeaveDurationChecker.swift     # NEW

functions/src/constraint-engine/
├── constraint-engine.ts
├── business-day-calculator.ts
├── cooldown-checker.ts
├── pair-group-resolver.ts
├── event-zone-checker.ts
├── sick-day-pool-checker.ts
└── special-leave-duration-checker.ts     # NEW

shared-test-scenarios/
└── constraint-scenarios.json             # MODIFIED (specialLeaveDuration section added)
```

### References

- FR40: Auto-approve special leave within default durations
- FR41: Special leave extension days flagged as unpaid
- Story 3-3: Business Day Calculator (dependency for business day count)
- Story 3-1: Client-Side Constraint Engine (integration point)
- Story 3-2: Server-Side Constraint Validation (integration point)
- Story 9-9: Special Leave Duration Configuration (super admin configures durations)

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
