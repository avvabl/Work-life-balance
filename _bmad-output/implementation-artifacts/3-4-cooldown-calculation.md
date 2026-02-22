# Story 3.4: Cooldown Calculation

Status: ready-for-dev

## Story

As a system,
I want to enforce a 60-day cooldown period between PTO requests,
so that employees receive an advisory warning when submitting PTO within 60 days of their last approved PTO's end date.

## Acceptance Criteria (BDD)

### AC1: Cooldown Warning Within Window
**Given** the user's last approved PTO ended on 2026-03-01
**And** the system cooldown is configured as 60 days
**When** the user requests PTO starting on 2026-04-15 (45 days later)
**Then** a `ConstraintWarning` is returned with type `cooldown` and severity `yellow`
**And** the message indicates the remaining cooldown days (15 days remaining)

### AC2: No Warning After Cooldown Expires
**Given** the user's last approved PTO ended on 2026-03-01
**And** the system cooldown is configured as 60 days
**When** the user requests PTO starting on 2026-05-01 (61 days later)
**Then** no cooldown warning is returned

### AC3: No Warning at Exact Boundary
**Given** the user's last approved PTO ended on 2026-03-01
**And** the system cooldown is configured as 60 days
**When** the user requests PTO starting on 2026-04-30 (exactly 60 days later)
**Then** no cooldown warning is returned (60 days is the minimum gap, inclusive)

### AC4: No Previous PTO
**Given** the user has no previous PTO (lastPtoEndDate is null)
**When** the user requests PTO
**Then** no cooldown warning is returned

### AC5: Cooldown Only Applies to PTO
**Given** the user's last PTO ended yesterday
**When** the user requests sick leave
**Then** no cooldown warning is returned

**Given** the user's last PTO ended yesterday
**When** the user requests bereavement leave
**Then** no cooldown warning is returned

### AC6: Configurable Cooldown Period
**Given** the system config has `ptoCooldownDays` set to 30
**And** the user's last PTO ended 25 days ago
**When** the user requests PTO
**Then** a cooldown warning is returned with 5 days remaining

**Given** the system config has `ptoCooldownDays` set to 30
**And** the user's last PTO ended 31 days ago
**When** the user requests PTO
**Then** no cooldown warning is returned

### AC7: Swift and TypeScript Produce Same Result
**Given** the shared cooldown test scenarios
**When** evaluated by both `CooldownChecker.swift` and `cooldown-checker.ts`
**Then** both produce identical warnings (same type, severity, and remaining days in message)

### AC8: Cooldown Uses Calendar Days Not Business Days
**Given** the user's last PTO ended on a Friday
**When** 60 calendar days are counted (including weekends)
**Then** the cooldown uses calendar days, not business days
**And** weekends and holidays within the cooldown window are counted

## Tasks / Subtasks

- [ ] Task 1: Implement Swift CooldownChecker (AC: 1, 2, 3, 4, 6, 8)
  - [ ] 1.1: Create `ios/WorkLifeBalance/ConstraintEngine/CooldownChecker.swift`:
    ```swift
    import Foundation

    /// Checks PTO cooldown: 60 calendar days between PTO requests.
    struct CooldownChecker: ConstraintChecker {
        private let calendar: Calendar

        init(calendar: Calendar = .current) {
            self.calendar = calendar
        }

        func check(context: ConstraintContext) -> [ConstraintWarning] {
            // Only applies to PTO
            guard context.leaveType == .pto else { return [] }

            // No previous PTO means no cooldown
            guard let lastPtoEndDate = context.lastPtoEndDate else {
                return []
            }

            let daysBetween = calendar.dateComponents(
                [.day],
                from: calendar.startOfDay(for: lastPtoEndDate),
                to: calendar.startOfDay(for: context.startDate)
            ).day ?? 0

            if daysBetween < context.ptoCooldownDays {
                let remaining = context.ptoCooldownDays - daysBetween
                return [
                    ConstraintWarning(
                        type: .cooldown,
                        message: "PTO request is within the \(context.ptoCooldownDays)-day cooldown period. \(remaining) day(s) remaining.",
                        severity: .yellow
                    )
                ]
            }

            return []
        }
    }
    ```

- [ ] Task 2: Implement TypeScript cooldown checker (AC: 1, 2, 3, 4, 6, 7, 8)
  - [ ] 2.1: Create `functions/src/constraint-engine/cooldown-checker.ts`:
    ```typescript
    import { ConstraintContext, ConstraintWarning } from './types';

    /**
     * Check PTO cooldown: configurable calendar days between PTO requests.
     * Uses the actual end date of the most recent approved PTO.
     */
    export function checkCooldown(
      context: ConstraintContext
    ): ConstraintWarning[] {
      // Only applies to PTO
      if (context.leaveType !== 'pto') return [];

      // No previous PTO
      if (!context.lastPtoEndDate) return [];

      const lastEnd = normalizeDate(context.lastPtoEndDate);
      const newStart = normalizeDate(context.startDate);

      const diffMs = newStart.getTime() - lastEnd.getTime();
      const daysBetween = Math.floor(diffMs / (1000 * 60 * 60 * 24));

      if (daysBetween < context.ptoCooldownDays) {
        const remaining = context.ptoCooldownDays - daysBetween;
        return [
          {
            type: 'cooldown',
            message: `PTO request is within the ${context.ptoCooldownDays}-day cooldown period. ${remaining} day(s) remaining.`,
            severity: 'yellow',
          },
        ];
      }

      return [];
    }

    function normalizeDate(date: Date): Date {
      const d = new Date(date);
      d.setHours(0, 0, 0, 0);
      return d;
    }
    ```

- [ ] Task 3: Create Swift unit tests (AC: 1, 2, 3, 4, 5, 8)
  - [ ] 3.1: Create `ios/WorkLifeBalanceTests/ConstraintEngine/CooldownCheckerTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class CooldownCheckerTests: XCTestCase {
        private var checker: CooldownChecker!
        private var calendar: Calendar!

        override func setUp() {
            super.setUp()
            calendar = Calendar.current
            checker = CooldownChecker(calendar: calendar)
        }

        func testWarningWithinCooldown() {
            let context = makeContext(
                lastPtoEndDate: daysAgo(45),
                startDate: Date()
            )
            let warnings = checker.check(context: context)
            XCTAssertEqual(warnings.count, 1)
            XCTAssertEqual(warnings.first?.type, .cooldown)
            XCTAssertEqual(warnings.first?.severity, .yellow)
        }

        func testNoWarningAfterCooldown() {
            let context = makeContext(
                lastPtoEndDate: daysAgo(61),
                startDate: Date()
            )
            let warnings = checker.check(context: context)
            XCTAssertTrue(warnings.isEmpty)
        }

        func testNoWarningAtExactBoundary() {
            let context = makeContext(
                lastPtoEndDate: daysAgo(60),
                startDate: Date()
            )
            let warnings = checker.check(context: context)
            XCTAssertTrue(warnings.isEmpty)
        }

        func testNoWarningNoPreviousPto() {
            let context = makeContext(
                lastPtoEndDate: nil,
                startDate: Date()
            )
            let warnings = checker.check(context: context)
            XCTAssertTrue(warnings.isEmpty)
        }

        func testCooldownNotAppliedToSickLeave() {
            let context = makeContext(
                leaveType: .sick,
                lastPtoEndDate: Date(),
                startDate: Date()
            )
            let warnings = checker.check(context: context)
            XCTAssertTrue(warnings.isEmpty)
        }

        func testCustomCooldownPeriod() {
            let context = makeContext(
                lastPtoEndDate: daysAgo(25),
                startDate: Date(),
                ptoCooldownDays: 30
            )
            let warnings = checker.check(context: context)
            XCTAssertEqual(warnings.count, 1)
            XCTAssertTrue(
                warnings.first?.message.contains("5 day(s) remaining") ?? false
            )
        }

        // MARK: - Helpers

        private func daysAgo(_ days: Int) -> Date {
            calendar.date(byAdding: .day, value: -days, to: Date())!
        }

        private func makeContext(
            leaveType: LeaveType = .pto,
            lastPtoEndDate: Date?,
            startDate: Date,
            ptoCooldownDays: Int = 60
        ) -> ConstraintContext {
            ConstraintContext(
                leaveType: leaveType,
                startDate: startDate,
                endDate: calendar.date(
                    byAdding: .day, value: 3, to: startDate
                )!,
                lastPtoEndDate: lastPtoEndDate,
                sickDaysUsed: 0,
                sickDaysTotal: 10,
                pairGroupId: nil,
                pairGroupMemberLeaves: [],
                events: [],
                holidays: [],
                eoyBreakStart: nil,
                eoyBreakEnd: nil,
                ptoCooldownDays: ptoCooldownDays,
                ptoMaxBusinessDays: 10,
                sickDaysPerYear: 10,
                specialLeaveDurations: SpecialLeaveDurations(
                    paternal: 10, maternal: 60, bereavement: 5
                )
            )
        }
    }
    ```

- [ ] Task 4: Create TypeScript unit tests (AC: 1, 2, 3, 4, 6, 7)
  - [ ] 4.1: Create `functions/test/constraint-engine/cooldown-checker.test.ts`:
    ```typescript
    import { checkCooldown } from '../../src/constraint-engine/cooldown-checker';
    import { ConstraintContext } from '../../src/constraint-engine/types';

    function daysAgo(days: number): Date {
      const d = new Date();
      d.setDate(d.getDate() - days);
      d.setHours(0, 0, 0, 0);
      return d;
    }

    function makeContext(
      overrides: Partial<ConstraintContext> = {}
    ): ConstraintContext {
      return {
        leaveType: 'pto',
        startDate: new Date(),
        endDate: new Date(),
        lastPtoEndDate: null,
        sickDaysUsed: 0,
        sickDaysTotal: 10,
        pairGroupId: null,
        pairGroupMemberLeaves: [],
        events: [],
        holidays: [],
        eoyBreakStart: null,
        eoyBreakEnd: null,
        ptoCooldownDays: 60,
        ptoMaxBusinessDays: 10,
        sickDaysPerYear: 10,
        specialLeaveDurations: {
          paternal: 10, maternal: 60, bereavement: 5,
        },
        ...overrides,
      };
    }

    describe('checkCooldown', () => {
      it('returns warning within cooldown window', () => {
        const context = makeContext({
          lastPtoEndDate: daysAgo(45),
        });
        const warnings = checkCooldown(context);
        expect(warnings).toHaveLength(1);
        expect(warnings[0].type).toBe('cooldown');
        expect(warnings[0].severity).toBe('yellow');
      });

      it('returns no warning after cooldown expires', () => {
        const context = makeContext({
          lastPtoEndDate: daysAgo(61),
        });
        const warnings = checkCooldown(context);
        expect(warnings).toHaveLength(0);
      });

      it('returns no warning at exact boundary', () => {
        const context = makeContext({
          lastPtoEndDate: daysAgo(60),
        });
        const warnings = checkCooldown(context);
        expect(warnings).toHaveLength(0);
      });

      it('returns no warning when no previous PTO', () => {
        const context = makeContext({
          lastPtoEndDate: null,
        });
        const warnings = checkCooldown(context);
        expect(warnings).toHaveLength(0);
      });

      it('does not apply to sick leave', () => {
        const context = makeContext({
          leaveType: 'sick',
          lastPtoEndDate: new Date(),
        });
        const warnings = checkCooldown(context);
        expect(warnings).toHaveLength(0);
      });

      it('respects configurable cooldown period', () => {
        const context = makeContext({
          lastPtoEndDate: daysAgo(25),
          ptoCooldownDays: 30,
        });
        const warnings = checkCooldown(context);
        expect(warnings).toHaveLength(1);
        expect(warnings[0].message).toContain('5 day(s) remaining');
      });
    });
    ```

- [ ] Task 5: Add shared test scenarios (AC: 7)
  - [ ] 5.1: Add cooldown scenarios to `shared-test-scenarios/constraint-scenarios.json`:
    ```json
    {
      "name": "cooldown_within_window",
      "input": {
        "leaveType": "pto",
        "lastPtoEndDate": "2026-03-01",
        "startDate": "2026-04-15",
        "ptoCooldownDays": 60
      },
      "expectedWarnings": [{
        "type": "cooldown",
        "severity": "yellow"
      }]
    }
    ```

- [ ] Task 6: Wire CooldownChecker into ConstraintEngine (AC: 1)
  - [ ] 6.1: Replace stub cooldown checker in `ConstraintEngine.swift` with real `CooldownChecker`
  - [ ] 6.2: Replace stub in `constraint-engine.ts` with real `checkCooldown` import

## Dev Notes

- **Calendar Days, Not Business Days:** The cooldown uses calendar days. This is intentional: a 60-calendar-day gap means exactly 60 days on the calendar, including weekends and holidays. This simplifies the calculation and is more intuitive for employees.
- **lastPtoEndDate Source:** On the client, `lastPtoEndDate` comes from the user's Firestore document (cached locally). On the server, it is fetched fresh from `users/{userId}.lastPtoEndDate`. This field is updated whenever a PTO request is approved.
- **Boundary Condition:** The cooldown is satisfied when `daysBetween >= ptoCooldownDays`. At exactly 60 days, no warning is produced. At 59 days, a warning with "1 day(s) remaining" is shown.
- **Date Normalization:** Both implementations normalize dates to start-of-day before computing the difference. This prevents time-of-day from affecting the day count.
- **Configurable Cooldown:** The cooldown period comes from `systemConfig/global.ptoCooldownDays` (default 60). This allows admins to adjust the policy without code changes.
- **Message Format Parity:** Both Swift and TypeScript must produce identical message strings for the same inputs. The format is: `"PTO request is within the {N}-day cooldown period. {remaining} day(s) remaining."`
- **Advisory Only:** The cooldown warning is yellow severity. It does not block submission.

### Project Structure Notes

After completion, new and modified files:

```
ios/WorkLifeBalance/
├── ConstraintEngine/
│   └── CooldownChecker.swift                (NEW)

ios/WorkLifeBalanceTests/
├── ConstraintEngine/
│   └── CooldownCheckerTests.swift           (NEW)

functions/src/
├── constraint-engine/
│   └── cooldown-checker.ts                  (MODIFIED - replace stub)

functions/test/
├── constraint-engine/
│   └── cooldown-checker.test.ts             (NEW)

shared-test-scenarios/
└── constraint-scenarios.json                (MODIFIED - add cooldown scenarios)
```

### References

- FR35: 60-day cooldown between PTO requests
- Story 3-1: ConstraintChecker protocol / orchestrator integration
- Story 3-2: Server-side cooldown check during submission validation

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
