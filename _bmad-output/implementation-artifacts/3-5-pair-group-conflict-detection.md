# Story 3.5: Pair Group Conflict Detection

Status: ready-for-dev

## Story

As a system,
I want to detect when members of the same pair group have overlapping leave requests,
so that employees and managers receive an advisory warning about potential team coverage gaps.

## Acceptance Criteria (BDD)

### AC1: Overlap Detected with Approved Leave
**Given** user A and user B are in the same pair group
**And** user B has an approved leave from 2026-06-10 to 2026-06-14
**When** user A requests leave from 2026-06-12 to 2026-06-16
**Then** a `ConstraintWarning` is returned with type `pairGroupConflict` and severity `yellow`
**And** the message includes user B's display name

### AC2: Overlap Detected with Pending Leave
**Given** user A and user B are in the same pair group
**And** user B has a pending leave from 2026-06-10 to 2026-06-14
**When** user A requests leave from 2026-06-12 to 2026-06-16
**Then** a `ConstraintWarning` is returned with type `pairGroupConflict` and severity `yellow`
**And** the message includes user B's display name and indicates their request is pending

### AC3: No Overlap Returns No Warning
**Given** user A and user B are in the same pair group
**And** user B has an approved leave from 2026-06-01 to 2026-06-05
**When** user A requests leave from 2026-06-10 to 2026-06-14
**Then** no pair group conflict warning is returned

### AC4: Adjacent Dates Are Not Overlapping
**Given** user B's leave ends on 2026-06-10
**When** user A requests leave starting on 2026-06-11
**Then** no pair group conflict warning is returned (end date of one and start date of next are not considered overlapping)

### AC5: User Not in a Pair Group
**Given** the user's `pairGroupId` is null
**When** the user requests any leave
**Then** no pair group conflict check is performed
**And** no warning is returned

### AC6: Multiple Overlapping Members
**Given** users A, B, and C are in the same pair group
**And** user B has approved leave from 2026-06-10 to 2026-06-14
**And** user C has pending leave from 2026-06-12 to 2026-06-16
**When** user A requests leave from 2026-06-11 to 2026-06-15
**Then** two `ConstraintWarning` items are returned (one for B, one for C)
**And** each warning includes the respective member's display name

### AC7: Withdrawn and SentBack Leave Ignored
**Given** user B has a withdrawn leave from 2026-06-10 to 2026-06-14
**And** user B has a sentBack leave from 2026-06-10 to 2026-06-14
**When** user A requests leave from 2026-06-12 to 2026-06-16
**Then** no pair group conflict warning is returned

### AC8: Applies to All Leave Types
**Given** user A requests sick leave
**And** user B in the same pair group has approved PTO overlapping with user A's dates
**When** the constraint engine evaluates user A's request
**Then** a pair group conflict warning is returned (conflict detection is leave-type agnostic)

### AC9: Swift and TypeScript Parity
**Given** the shared pair group conflict test scenarios
**When** evaluated by both `PairGroupResolver.swift` and `pair-group-resolver.ts`
**Then** both produce identical warnings for the same input data

## Tasks / Subtasks

- [ ] Task 1: Implement Swift PairGroupResolver (AC: 1, 2, 3, 4, 5, 6, 7, 8)
  - [ ] 1.1: Create `ios/WorkLifeBalance/ConstraintEngine/PairGroupResolver.swift`:
    ```swift
    import Foundation

    /// Detects overlapping leave among pair group members.
    struct PairGroupResolver: ConstraintChecker {
        func check(context: ConstraintContext) -> [ConstraintWarning] {
            // Skip if user is not in a pair group
            guard context.pairGroupId != nil else { return [] }

            let requestStart = context.startDate
            let requestEnd = context.endDate

            var warnings: [ConstraintWarning] = []

            for member in context.pairGroupMemberLeaves {
                // Only consider pending or approved leave
                guard member.status == .pending
                    || member.status == .approved else {
                    continue
                }

                // Check for date overlap (exclusive of adjacent)
                if datesOverlap(
                    start1: requestStart, end1: requestEnd,
                    start2: member.startDate, end2: member.endDate
                ) {
                    let statusText = member.status == .pending
                        ? " (pending)" : ""
                    warnings.append(ConstraintWarning(
                        type: .pairGroupConflict,
                        message: "Overlaps with \(member.displayName)'s leave\(statusText) (\(formatted(member.startDate)) - \(formatted(member.endDate))).",
                        severity: .yellow
                    ))
                }
            }

            return warnings
        }

        /// Two date ranges overlap if one starts before the other ends
        /// and vice versa. Adjacent dates (end == start) do NOT overlap.
        private func datesOverlap(
            start1: Date, end1: Date,
            start2: Date, end2: Date
        ) -> Bool {
            return start1 < end2 && start2 < end1
        }

        private func formatted(_ date: Date) -> String {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            return formatter.string(from: date)
        }
    }
    ```

- [ ] Task 2: Implement TypeScript pair group resolver (AC: 1, 2, 3, 4, 5, 6, 7, 8, 9)
  - [ ] 2.1: Create `functions/src/constraint-engine/pair-group-resolver.ts`:
    ```typescript
    import { ConstraintContext, ConstraintWarning } from './types';

    /**
     * Detect overlapping leave among pair group members.
     * Only considers pending or approved leave.
     */
    export function checkPairGroupConflict(
      context: ConstraintContext
    ): ConstraintWarning[] {
      if (!context.pairGroupId) return [];

      const requestStart = context.startDate;
      const requestEnd = context.endDate;
      const warnings: ConstraintWarning[] = [];

      for (const member of context.pairGroupMemberLeaves) {
        if (
          member.status !== 'pending' &&
          member.status !== 'approved'
        ) {
          continue;
        }

        if (
          datesOverlap(
            requestStart, requestEnd,
            member.startDate, member.endDate
          )
        ) {
          const statusText =
            member.status === 'pending' ? ' (pending)' : '';
          const startStr = formatDate(member.startDate);
          const endStr = formatDate(member.endDate);
          warnings.push({
            type: 'pairGroupConflict',
            message: `Overlaps with ${member.displayName}'s leave${statusText} (${startStr} - ${endStr}).`,
            severity: 'yellow',
          });
        }
      }

      return warnings;
    }

    /**
     * Two date ranges overlap if one starts before the other ends
     * and vice versa. Adjacent dates (end === start) do NOT overlap.
     */
    function datesOverlap(
      start1: Date, end1: Date,
      start2: Date, end2: Date
    ): boolean {
      return start1 < end2 && start2 < end1;
    }

    function formatDate(date: Date): string {
      return date.toLocaleDateString('en-US', {
        month: 'short',
        day: 'numeric',
      });
    }
    ```

- [ ] Task 3: Create Swift unit tests (AC: 1, 2, 3, 4, 5, 6, 7, 8)
  - [ ] 3.1: Create `ios/WorkLifeBalanceTests/ConstraintEngine/PairGroupResolverTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class PairGroupResolverTests: XCTestCase {
        private var resolver: PairGroupResolver!
        private var calendar: Calendar!

        override func setUp() {
            super.setUp()
            resolver = PairGroupResolver()
            calendar = Calendar.current
        }

        func testOverlapWithApprovedLeave() {
            let context = makeContext(
                startDate: makeDate(2026, 6, 12),
                endDate: makeDate(2026, 6, 16),
                pairGroupMemberLeaves: [
                    PairMemberLeave(
                        userId: "b", displayName: "Bob",
                        startDate: makeDate(2026, 6, 10),
                        endDate: makeDate(2026, 6, 14),
                        status: .approved
                    )
                ]
            )
            let warnings = resolver.check(context: context)
            XCTAssertEqual(warnings.count, 1)
            XCTAssertEqual(warnings.first?.type, .pairGroupConflict)
            XCTAssertTrue(
                warnings.first?.message.contains("Bob") ?? false
            )
        }

        func testOverlapWithPendingLeave() {
            let context = makeContext(
                startDate: makeDate(2026, 6, 12),
                endDate: makeDate(2026, 6, 16),
                pairGroupMemberLeaves: [
                    PairMemberLeave(
                        userId: "b", displayName: "Bob",
                        startDate: makeDate(2026, 6, 10),
                        endDate: makeDate(2026, 6, 14),
                        status: .pending
                    )
                ]
            )
            let warnings = resolver.check(context: context)
            XCTAssertEqual(warnings.count, 1)
            XCTAssertTrue(
                warnings.first?.message.contains("(pending)") ?? false
            )
        }

        func testNoOverlap() {
            let context = makeContext(
                startDate: makeDate(2026, 6, 15),
                endDate: makeDate(2026, 6, 19),
                pairGroupMemberLeaves: [
                    PairMemberLeave(
                        userId: "b", displayName: "Bob",
                        startDate: makeDate(2026, 6, 1),
                        endDate: makeDate(2026, 6, 5),
                        status: .approved
                    )
                ]
            )
            let warnings = resolver.check(context: context)
            XCTAssertTrue(warnings.isEmpty)
        }

        func testAdjacentDatesNotOverlapping() {
            let context = makeContext(
                startDate: makeDate(2026, 6, 11),
                endDate: makeDate(2026, 6, 15),
                pairGroupMemberLeaves: [
                    PairMemberLeave(
                        userId: "b", displayName: "Bob",
                        startDate: makeDate(2026, 6, 5),
                        endDate: makeDate(2026, 6, 11),
                        status: .approved
                    )
                ]
            )
            // end2 == start1, strict < means no overlap
            let warnings = resolver.check(context: context)
            XCTAssertTrue(warnings.isEmpty)
        }

        func testNoPairGroup() {
            let context = makeContext(
                pairGroupId: nil,
                startDate: makeDate(2026, 6, 12),
                endDate: makeDate(2026, 6, 16),
                pairGroupMemberLeaves: []
            )
            let warnings = resolver.check(context: context)
            XCTAssertTrue(warnings.isEmpty)
        }

        func testMultipleConflicts() {
            let context = makeContext(
                startDate: makeDate(2026, 6, 11),
                endDate: makeDate(2026, 6, 15),
                pairGroupMemberLeaves: [
                    PairMemberLeave(
                        userId: "b", displayName: "Bob",
                        startDate: makeDate(2026, 6, 10),
                        endDate: makeDate(2026, 6, 14),
                        status: .approved
                    ),
                    PairMemberLeave(
                        userId: "c", displayName: "Carol",
                        startDate: makeDate(2026, 6, 12),
                        endDate: makeDate(2026, 6, 16),
                        status: .pending
                    )
                ]
            )
            let warnings = resolver.check(context: context)
            XCTAssertEqual(warnings.count, 2)
        }

        func testWithdrawnLeaveIgnored() {
            let context = makeContext(
                startDate: makeDate(2026, 6, 12),
                endDate: makeDate(2026, 6, 16),
                pairGroupMemberLeaves: [
                    PairMemberLeave(
                        userId: "b", displayName: "Bob",
                        startDate: makeDate(2026, 6, 10),
                        endDate: makeDate(2026, 6, 14),
                        status: .withdrawn
                    )
                ]
            )
            let warnings = resolver.check(context: context)
            XCTAssertTrue(warnings.isEmpty)
        }

        // MARK: - Helpers

        private func makeDate(
            _ year: Int, _ month: Int, _ day: Int
        ) -> Date {
            calendar.date(
                from: DateComponents(year: year, month: month, day: day)
            )!
        }

        private func makeContext(
            pairGroupId: String? = "group1",
            startDate: Date,
            endDate: Date,
            pairGroupMemberLeaves: [PairMemberLeave]
        ) -> ConstraintContext {
            ConstraintContext(
                leaveType: .pto,
                startDate: startDate,
                endDate: endDate,
                lastPtoEndDate: nil,
                sickDaysUsed: 0,
                sickDaysTotal: 10,
                pairGroupId: pairGroupId,
                pairGroupMemberLeaves: pairGroupMemberLeaves,
                events: [],
                holidays: [],
                eoyBreakStart: nil,
                eoyBreakEnd: nil,
                ptoCooldownDays: 60,
                ptoMaxBusinessDays: 10,
                sickDaysPerYear: 10,
                specialLeaveDurations: SpecialLeaveDurations(
                    paternal: 10, maternal: 60, bereavement: 5
                )
            )
        }
    }
    ```

- [ ] Task 4: Create TypeScript unit tests (AC: 1, 2, 3, 4, 5, 6, 7, 9)
  - [ ] 4.1: Create `functions/test/constraint-engine/pair-group-resolver.test.ts`:
    ```typescript
    import { checkPairGroupConflict } from '../../src/constraint-engine/pair-group-resolver';
    import { ConstraintContext } from '../../src/constraint-engine/types';

    function makeContext(
      overrides: Partial<ConstraintContext> = {}
    ): ConstraintContext {
      return {
        leaveType: 'pto',
        startDate: new Date('2026-06-12'),
        endDate: new Date('2026-06-16'),
        lastPtoEndDate: null,
        sickDaysUsed: 0,
        sickDaysTotal: 10,
        pairGroupId: 'group1',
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

    describe('checkPairGroupConflict', () => {
      it('detects overlap with approved leave', () => {
        const context = makeContext({
          pairGroupMemberLeaves: [{
            userId: 'b', displayName: 'Bob',
            startDate: new Date('2026-06-10'),
            endDate: new Date('2026-06-14'),
            status: 'approved',
          }],
        });
        const warnings = checkPairGroupConflict(context);
        expect(warnings).toHaveLength(1);
        expect(warnings[0].type).toBe('pairGroupConflict');
        expect(warnings[0].message).toContain('Bob');
      });

      it('detects overlap with pending leave', () => {
        const context = makeContext({
          pairGroupMemberLeaves: [{
            userId: 'b', displayName: 'Bob',
            startDate: new Date('2026-06-10'),
            endDate: new Date('2026-06-14'),
            status: 'pending',
          }],
        });
        const warnings = checkPairGroupConflict(context);
        expect(warnings).toHaveLength(1);
        expect(warnings[0].message).toContain('(pending)');
      });

      it('returns no warning when no overlap', () => {
        const context = makeContext({
          startDate: new Date('2026-06-20'),
          endDate: new Date('2026-06-24'),
          pairGroupMemberLeaves: [{
            userId: 'b', displayName: 'Bob',
            startDate: new Date('2026-06-01'),
            endDate: new Date('2026-06-05'),
            status: 'approved',
          }],
        });
        const warnings = checkPairGroupConflict(context);
        expect(warnings).toHaveLength(0);
      });

      it('skips when no pair group', () => {
        const context = makeContext({ pairGroupId: null });
        const warnings = checkPairGroupConflict(context);
        expect(warnings).toHaveLength(0);
      });

      it('ignores withdrawn leave', () => {
        const context = makeContext({
          pairGroupMemberLeaves: [{
            userId: 'b', displayName: 'Bob',
            startDate: new Date('2026-06-10'),
            endDate: new Date('2026-06-14'),
            status: 'withdrawn',
          }],
        });
        const warnings = checkPairGroupConflict(context);
        expect(warnings).toHaveLength(0);
      });

      it('detects multiple overlapping members', () => {
        const context = makeContext({
          startDate: new Date('2026-06-11'),
          endDate: new Date('2026-06-15'),
          pairGroupMemberLeaves: [
            {
              userId: 'b', displayName: 'Bob',
              startDate: new Date('2026-06-10'),
              endDate: new Date('2026-06-14'),
              status: 'approved',
            },
            {
              userId: 'c', displayName: 'Carol',
              startDate: new Date('2026-06-12'),
              endDate: new Date('2026-06-16'),
              status: 'pending',
            },
          ],
        });
        const warnings = checkPairGroupConflict(context);
        expect(warnings).toHaveLength(2);
      });
    });
    ```

- [ ] Task 5: Add shared test scenarios (AC: 9)
  - [ ] 5.1: Add pair group conflict scenarios to `shared-test-scenarios/constraint-scenarios.json`

- [ ] Task 6: Wire PairGroupResolver into ConstraintEngine (AC: 1)
  - [ ] 6.1: Replace stub pair group resolver in `ConstraintEngine.swift` with real `PairGroupResolver`
  - [ ] 6.2: Replace stub in `constraint-engine.ts` with real `checkPairGroupConflict` import

## Dev Notes

- **Overlap Logic:** Two date ranges overlap when `start1 < end2 AND start2 < end1`. Using strict `<` means adjacent dates (one ends on the same day the other starts) are NOT considered overlapping. This is intentional: if Bob's leave ends Monday and Alice's starts Monday, there is no coverage gap.
- **Data Source:** On the client, pair group member leave data is pre-fetched and passed via `ConstraintContext.pairGroupMemberLeaves`. On the server, the context builder queries `leaveRequests` for pair group members with status `pending` or `approved`.
- **Status Filtering:** Only `pending` and `approved` leave counts as conflicting. `withdrawn` and `sentBack` leave is ignored since those requests are no longer active.
- **Message Content:** The warning message includes the conflicting member's display name, their leave dates, and whether their request is pending or approved. This helps the requesting employee understand the conflict.
- **One Warning Per Conflict:** Each overlapping member generates a separate warning. If two members overlap, the user sees two warnings, each identifying the specific member.
- **Leave-Type Agnostic:** Pair group conflict detection applies regardless of leave type. If Alice requests sick leave that overlaps Bob's PTO, a conflict warning is still raised.
- **Pair Group Size:** Pair groups are typically small (2-4 members). The linear scan through member leaves is efficient for this size.

### Project Structure Notes

After completion, new and modified files:

```
ios/WorkLifeBalance/
├── ConstraintEngine/
│   └── PairGroupResolver.swift              (NEW)

ios/WorkLifeBalanceTests/
├── ConstraintEngine/
│   └── PairGroupResolverTests.swift         (NEW)

functions/src/
├── constraint-engine/
│   └── pair-group-resolver.ts               (MODIFIED - replace stub)

functions/test/
├── constraint-engine/
│   └── pair-group-resolver.test.ts          (NEW)

shared-test-scenarios/
└── constraint-scenarios.json                (MODIFIED - add pair group scenarios)
```

### References

- FR41: Pair group conflict advisory warnings
- Data model: `pairGroups` collection with `memberIds` array
- Data model: `leaveRequests` collection with `userId`, `status`, `startDate`, `endDate`

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
