# Story 3.11: Constraint Engine Unit Tests

Status: ready-for-dev

## Story

As a developer,
I want comprehensive unit tests for every constraint engine component in both Swift (XCTest) and TypeScript (Jest),
so that all edge cases, boundary conditions, and regression scenarios are covered and both engines are verified independently before consistency testing.

## Acceptance Criteria (BDD)

### AC1: Business Day Calculator Tests -- Swift
**Given** the test file `BusinessDayCalculatorTests.swift` exists
**When** the XCTest suite runs
**Then** it covers: simple weekday ranges, ranges spanning weekends, ranges with US federal holidays, ranges overlapping EOY break, single-day requests, ranges starting/ending on weekends, empty ranges (same start and end date)
**And** all tests pass

### AC2: Business Day Calculator Tests -- TypeScript
**Given** the test file `business-day-calculator.test.ts` exists
**When** the Jest suite runs
**Then** it covers the same scenarios as AC1 with identical expected results
**And** all tests pass

### AC3: Cooldown Checker Tests -- Swift
**Given** the test file `CooldownCheckerTests.swift` exists
**When** the XCTest suite runs
**Then** it covers: no previous PTO (no cooldown), request within 60-day cooldown, request exactly on day 60 boundary, request on day 61 (just past cooldown), first-ever PTO request (no lastPtoEndDate), cooldown with non-PTO leave types (should not apply)
**And** all tests pass

### AC4: Cooldown Checker Tests -- TypeScript
**Given** the test file `cooldown-checker.test.ts` exists
**When** the Jest suite runs
**Then** it covers the same scenarios as AC3 with identical expected results
**And** all tests pass

### AC5: Pair Group Resolver Tests -- Swift
**Given** the test file `PairGroupResolverTests.swift` exists
**When** the XCTest suite runs
**Then** it covers: no pair group assigned, no overlap with pair member leave, full date overlap, partial date overlap, multiple pair members with staggered leave, employee not in any pair group
**And** all tests pass

### AC6: Pair Group Resolver Tests -- TypeScript
**Given** the test file `pair-group-resolver.test.ts` exists
**When** the Jest suite runs
**Then** it covers the same scenarios as AC5 with identical expected results
**And** all tests pass

### AC7: Event Zone Checker Tests -- Swift
**Given** the test file `EventZoneCheckerTests.swift` exists
**When** the XCTest suite runs
**Then** it covers: no events in range, leave in yellow zone before event, leave overlapping event dates directly, audience-targeted event (user in audience), audience-targeted event (user NOT in audience), all-company event, multiple overlapping events
**And** all tests pass

### AC8: Event Zone Checker Tests -- TypeScript
**Given** the test file `event-zone-checker.test.ts` exists
**When** the Jest suite runs
**Then** it covers the same scenarios as AC7 with identical expected results
**And** all tests pass

### AC9: Sick Day Pool Checker Tests -- Swift
**Given** the test file `SickDayPoolCheckerTests.swift` exists
**When** the XCTest suite runs
**Then** it covers: request fully within pool, request partially exceeding pool, pool fully exhausted, year boundary reset (request in new year), cross-year request, zero-day request, pool size of 0 (edge case)
**And** all tests pass

### AC10: Sick Day Pool Checker Tests -- TypeScript
**Given** the test file `sick-day-pool-checker.test.ts` exists
**When** the Jest suite runs
**Then** it covers the same scenarios as AC9 with identical expected results
**And** all tests pass

### AC11: Special Leave Duration Checker Tests -- Swift
**Given** the test file `SpecialLeaveDurationCheckerTests.swift` exists
**When** the XCTest suite runs
**Then** it covers: paternal leave within default, paternal leave exceeding default, maternal leave within default (60 days), maternal leave exceeding default, bereavement within default, bereavement exceeding default, PTO type returns nil, sick type returns nil, exact default duration boundary
**And** all tests pass

### AC12: Special Leave Duration Checker Tests -- TypeScript
**Given** the test file `special-leave-duration-checker.test.ts` exists
**When** the Jest suite runs
**Then** it covers the same scenarios as AC11 with identical expected results
**And** all tests pass

### AC13: Test Coverage Threshold
**Given** all constraint engine unit tests are implemented
**When** code coverage is measured
**Then** each constraint engine source file has at least 90% line coverage in both Swift and TypeScript

### AC14: Tests Use Shared Scenarios Where Applicable
**Given** the `shared-test-scenarios/constraint-scenarios.json` file exists (Story 3-10)
**When** individual checker test files reference applicable scenarios
**Then** the shared scenarios are used for baseline test cases
**And** additional edge cases beyond the shared scenarios are defined directly in the test files

## Tasks / Subtasks

- [ ] Task 1: Business Day Calculator Tests (AC: 1, 2)
  - [ ] 1.1: Create `ios/WorkLifeBalanceTests/ConstraintEngine/BusinessDayCalculatorTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class BusinessDayCalculatorTests: XCTestCase {
        private let calculator = BusinessDayCalculator()

        func testSimpleWeekdayRange() {
            // Mon Mar 2 to Fri Mar 6 = 5 business days
            let result = calculator.calculate(
                startDate: date("2026-03-02"),
                endDate: date("2026-03-06"),
                holidays: [],
                eoyBreakStart: nil,
                eoyBreakEnd: nil
            )
            XCTAssertEqual(result, 5)
        }

        func testRangeSpanningWeekend() {
            // Mon Mar 2 to Mon Mar 9 = 6 business days
            let result = calculator.calculate(
                startDate: date("2026-03-02"),
                endDate: date("2026-03-09"),
                holidays: [],
                eoyBreakStart: nil,
                eoyBreakEnd: nil
            )
            XCTAssertEqual(result, 6)
        }

        func testRangeWithHoliday() {
            // Wed Jul 1 to Tue Jul 7 with Jul 3 holiday
            let result = calculator.calculate(
                startDate: date("2026-07-01"),
                endDate: date("2026-07-07"),
                holidays: [date("2026-07-03")],
                eoyBreakStart: nil,
                eoyBreakEnd: nil
            )
            XCTAssertEqual(result, 4)
        }

        func testSingleDayWeekday() {
            let result = calculator.calculate(
                startDate: date("2026-03-02"),
                endDate: date("2026-03-02"),
                holidays: [],
                eoyBreakStart: nil,
                eoyBreakEnd: nil
            )
            XCTAssertEqual(result, 1)
        }

        func testSingleDayWeekend() {
            // Saturday
            let result = calculator.calculate(
                startDate: date("2026-03-07"),
                endDate: date("2026-03-07"),
                holidays: [],
                eoyBreakStart: nil,
                eoyBreakEnd: nil
            )
            XCTAssertEqual(result, 0)
        }

        func testRangeWithEOYBreak() {
            // Dec 21 to Jan 2, EOY break Dec 24-Jan 1
            let result = calculator.calculate(
                startDate: date("2026-12-21"),
                endDate: date("2027-01-02"),
                holidays: [date("2026-12-25")],
                eoyBreakStart: date("2026-12-24"),
                eoyBreakEnd: date("2027-01-01")
            )
            XCTAssertEqual(result, 3) // Dec 21, 22, 23 only
        }

        // Helper
        private func date(_ string: String) -> Date {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.timeZone = TimeZone(identifier: "UTC")
            return formatter.date(from: string)!
        }
    }
    ```
  - [ ] 1.2: Create `functions/test/constraint-engine/business-day-calculator.test.ts`:
    ```typescript
    import { calculateBusinessDays } from '../../src/constraint-engine/business-day-calculator';

    describe('BusinessDayCalculator', () => {
      it('should count simple weekday range', () => {
        expect(calculateBusinessDays('2026-03-02', '2026-03-06', [])).toBe(5);
      });

      it('should exclude weekends', () => {
        expect(calculateBusinessDays('2026-03-02', '2026-03-09', [])).toBe(6);
      });

      it('should exclude holidays', () => {
        expect(calculateBusinessDays('2026-07-01', '2026-07-07', ['2026-07-03'])).toBe(4);
      });

      it('should handle single weekday', () => {
        expect(calculateBusinessDays('2026-03-02', '2026-03-02', [])).toBe(1);
      });

      it('should return 0 for single weekend day', () => {
        expect(calculateBusinessDays('2026-03-07', '2026-03-07', [])).toBe(0);
      });

      it('should exclude EOY break days', () => {
        expect(calculateBusinessDays(
          '2026-12-21', '2027-01-02',
          ['2026-12-25'],
          '2026-12-24', '2027-01-01'
        )).toBe(3);
      });
    });
    ```

- [ ] Task 2: Cooldown Checker Tests (AC: 3, 4)
  - [ ] 2.1: Create `ios/WorkLifeBalanceTests/ConstraintEngine/CooldownCheckerTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class CooldownCheckerTests: XCTestCase {
        private let checker = CooldownChecker()

        func testNoPreviousPTO() {
            let result = checker.evaluate(
                lastPtoEndDate: nil,
                requestStartDate: date("2026-03-02"),
                cooldownDays: 60
            )
            XCTAssertTrue(result.warnings.isEmpty)
        }

        func testWithinCooldownPeriod() {
            // Last PTO ended Feb 1, new request Mar 2 = 29 days (within 60)
            let result = checker.evaluate(
                lastPtoEndDate: date("2026-02-01"),
                requestStartDate: date("2026-03-02"),
                cooldownDays: 60
            )
            XCTAssertEqual(result.warnings.count, 1)
            XCTAssertEqual(result.warnings.first?.type, .cooldownViolation)
            XCTAssertEqual(result.warnings.first?.severity, .yellow)
        }

        func testExactlyAtBoundary() {
            // Last PTO ended Jan 1, request Mar 2 = exactly 60 days
            let result = checker.evaluate(
                lastPtoEndDate: date("2026-01-01"),
                requestStartDate: date("2026-03-02"),
                cooldownDays: 60
            )
            // Day 60 is the last day of cooldown; request on day 60 should warn
            XCTAssertEqual(result.warnings.count, 1)
        }

        func testJustPastCooldown() {
            // Last PTO ended Jan 1, request Mar 3 = 61 days
            let result = checker.evaluate(
                lastPtoEndDate: date("2026-01-01"),
                requestStartDate: date("2026-03-03"),
                cooldownDays: 60
            )
            XCTAssertTrue(result.warnings.isEmpty)
        }

        func testCooldownDoesNotApplyToSickLeave() {
            let result = checker.evaluate(
                lastPtoEndDate: date("2026-02-01"),
                requestStartDate: date("2026-02-15"),
                cooldownDays: 60,
                leaveType: .sick
            )
            XCTAssertTrue(result.warnings.isEmpty)
        }

        private func date(_ string: String) -> Date {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.timeZone = TimeZone(identifier: "UTC")
            return formatter.date(from: string)!
        }
    }
    ```
  - [ ] 2.2: Create `functions/test/constraint-engine/cooldown-checker.test.ts` with matching scenarios

- [ ] Task 3: Pair Group Resolver Tests (AC: 5, 6)
  - [ ] 3.1: Create `ios/WorkLifeBalanceTests/ConstraintEngine/PairGroupResolverTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class PairGroupResolverTests: XCTestCase {
        private let resolver = PairGroupResolver()

        func testNoPairGroup() {
            let result = resolver.evaluate(
                pairGroupId: nil,
                pairMembers: [],
                requestStartDate: date("2026-03-02"),
                requestEndDate: date("2026-03-06")
            )
            XCTAssertTrue(result.warnings.isEmpty)
        }

        func testNoOverlap() {
            let result = resolver.evaluate(
                pairGroupId: "pg1",
                pairMembers: [
                    PairMemberLeave(
                        userId: "user2",
                        startDate: date("2026-03-09"),
                        endDate: date("2026-03-13")
                    )
                ],
                requestStartDate: date("2026-03-02"),
                requestEndDate: date("2026-03-06")
            )
            XCTAssertTrue(result.warnings.isEmpty)
        }

        func testFullOverlap() {
            let result = resolver.evaluate(
                pairGroupId: "pg1",
                pairMembers: [
                    PairMemberLeave(
                        userId: "user2",
                        startDate: date("2026-03-02"),
                        endDate: date("2026-03-06")
                    )
                ],
                requestStartDate: date("2026-03-02"),
                requestEndDate: date("2026-03-06")
            )
            XCTAssertEqual(result.warnings.count, 1)
            XCTAssertEqual(result.warnings.first?.type, .pairGroupOverlap)
        }

        func testPartialOverlap() {
            let result = resolver.evaluate(
                pairGroupId: "pg1",
                pairMembers: [
                    PairMemberLeave(
                        userId: "user2",
                        startDate: date("2026-03-04"),
                        endDate: date("2026-03-10")
                    )
                ],
                requestStartDate: date("2026-03-02"),
                requestEndDate: date("2026-03-06")
            )
            XCTAssertEqual(result.warnings.count, 1)
        }

        func testMultiplePairMembersStaggered() {
            let result = resolver.evaluate(
                pairGroupId: "pg1",
                pairMembers: [
                    PairMemberLeave(
                        userId: "user2",
                        startDate: date("2026-03-02"),
                        endDate: date("2026-03-03")
                    ),
                    PairMemberLeave(
                        userId: "user3",
                        startDate: date("2026-03-05"),
                        endDate: date("2026-03-06")
                    )
                ],
                requestStartDate: date("2026-03-02"),
                requestEndDate: date("2026-03-06")
            )
            XCTAssertEqual(result.warnings.count, 2)
        }

        private func date(_ string: String) -> Date {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.timeZone = TimeZone(identifier: "UTC")
            return formatter.date(from: string)!
        }
    }
    ```
  - [ ] 3.2: Create `functions/test/constraint-engine/pair-group-resolver.test.ts` with matching scenarios

- [ ] Task 4: Event Zone Checker Tests (AC: 7, 8)
  - [ ] 4.1: Create `ios/WorkLifeBalanceTests/ConstraintEngine/EventZoneCheckerTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class EventZoneCheckerTests: XCTestCase {
        private let checker = EventZoneChecker()

        func testNoEventsInRange() {
            let result = checker.evaluate(
                events: [],
                requestStartDate: date("2026-03-02"),
                requestEndDate: date("2026-03-06"),
                userId: "user1"
            )
            XCTAssertTrue(result.warnings.isEmpty)
        }

        func testLeaveInYellowZone() {
            let event = EventInput(
                name: "Company Retreat",
                startDate: date("2026-03-16"),
                endDate: date("2026-03-20"),
                yellowZoneStart: date("2026-03-09"),
                audienceType: "all",
                audienceUserIds: []
            )
            let result = checker.evaluate(
                events: [event],
                requestStartDate: date("2026-03-09"),
                requestEndDate: date("2026-03-13"),
                userId: "user1"
            )
            XCTAssertEqual(result.warnings.count, 1)
            XCTAssertEqual(result.warnings.first?.type, .eventZoneConflict)
        }

        func testAudienceTargetedUserIncluded() {
            let event = EventInput(
                name: "Team Meeting",
                startDate: date("2026-03-16"),
                endDate: date("2026-03-16"),
                yellowZoneStart: date("2026-03-09"),
                audienceType: "specific",
                audienceUserIds: ["user1", "user2"]
            )
            let result = checker.evaluate(
                events: [event],
                requestStartDate: date("2026-03-10"),
                requestEndDate: date("2026-03-12"),
                userId: "user1"
            )
            XCTAssertEqual(result.warnings.count, 1)
        }

        func testAudienceTargetedUserExcluded() {
            let event = EventInput(
                name: "Team Meeting",
                startDate: date("2026-03-16"),
                endDate: date("2026-03-16"),
                yellowZoneStart: date("2026-03-09"),
                audienceType: "specific",
                audienceUserIds: ["user2", "user3"]
            )
            let result = checker.evaluate(
                events: [event],
                requestStartDate: date("2026-03-10"),
                requestEndDate: date("2026-03-12"),
                userId: "user1"
            )
            XCTAssertTrue(result.warnings.isEmpty)
        }

        private func date(_ string: String) -> Date {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.timeZone = TimeZone(identifier: "UTC")
            return formatter.date(from: string)!
        }
    }
    ```
  - [ ] 4.2: Create `functions/test/constraint-engine/event-zone-checker.test.ts` with matching scenarios

- [ ] Task 5: Sick Day Pool Checker Tests (AC: 9, 10)
  - [ ] 5.1: Create `ios/WorkLifeBalanceTests/ConstraintEngine/SickDayPoolCheckerTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class SickDayPoolCheckerTests: XCTestCase {
        private let checker = SickDayPoolChecker()

        func testFullyWithinPool() {
            let result = checker.evaluate(input: SickDayPoolInput(
                sickDaysUsed: 3,
                sickDaysTotal: 10,
                requestedBusinessDays: 2,
                requestStartDate: date("2026-03-02"),
                requestEndDate: date("2026-03-03")
            ))
            XCTAssertEqual(result.paidDays, 2)
            XCTAssertEqual(result.unpaidDays, 0)
            XCTAssertTrue(result.autoApproveEligible)
            XCTAssertTrue(result.warnings.isEmpty)
        }

        func testPartialExceed() {
            let result = checker.evaluate(input: SickDayPoolInput(
                sickDaysUsed: 8,
                sickDaysTotal: 10,
                requestedBusinessDays: 4,
                requestStartDate: date("2026-03-02"),
                requestEndDate: date("2026-03-05")
            ))
            XCTAssertEqual(result.paidDays, 2)
            XCTAssertEqual(result.unpaidDays, 2)
            XCTAssertFalse(result.autoApproveEligible)
            XCTAssertEqual(result.warnings.count, 1)
        }

        func testPoolFullyExhausted() {
            let result = checker.evaluate(input: SickDayPoolInput(
                sickDaysUsed: 10,
                sickDaysTotal: 10,
                requestedBusinessDays: 3,
                requestStartDate: date("2026-03-02"),
                requestEndDate: date("2026-03-04")
            ))
            XCTAssertEqual(result.paidDays, 0)
            XCTAssertEqual(result.unpaidDays, 3)
            XCTAssertFalse(result.autoApproveEligible)
        }

        func testYearBoundaryReset() {
            // Data year is 2025 but request is in 2026
            let result = checker.evaluate(input: SickDayPoolInput(
                sickDaysUsed: 0, // Reset for 2026
                sickDaysTotal: 10,
                requestedBusinessDays: 2,
                requestStartDate: date("2026-01-05"),
                requestEndDate: date("2026-01-06")
            ))
            XCTAssertEqual(result.paidDays, 2)
            XCTAssertEqual(result.unpaidDays, 0)
            XCTAssertTrue(result.autoApproveEligible)
        }

        func testZeroDayRequest() {
            let result = checker.evaluate(input: SickDayPoolInput(
                sickDaysUsed: 5,
                sickDaysTotal: 10,
                requestedBusinessDays: 0,
                requestStartDate: date("2026-03-07"),
                requestEndDate: date("2026-03-07")
            ))
            XCTAssertEqual(result.paidDays, 0)
            XCTAssertEqual(result.unpaidDays, 0)
            XCTAssertTrue(result.autoApproveEligible)
        }

        private func date(_ string: String) -> Date {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.timeZone = TimeZone(identifier: "UTC")
            return formatter.date(from: string)!
        }
    }
    ```
  - [ ] 5.2: Create `functions/test/constraint-engine/sick-day-pool-checker.test.ts` with matching scenarios

- [ ] Task 6: Special Leave Duration Checker Tests (AC: 11, 12)
  - [ ] 6.1: Create `ios/WorkLifeBalanceTests/ConstraintEngine/SpecialLeaveDurationCheckerTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class SpecialLeaveDurationCheckerTests: XCTestCase {
        private let checker = SpecialLeaveDurationChecker()
        private let defaults = SpecialLeaveDurations(
            paternal: 10,
            maternal: 60,
            bereavement: 5
        )

        func testPaternalWithinDefault() {
            let result = checker.evaluate(input: SpecialLeaveDurationInput(
                leaveType: .paternal,
                requestedBusinessDays: 8,
                defaultDurations: defaults
            ))
            XCTAssertNotNil(result)
            XCTAssertEqual(result?.paidDays, 8)
            XCTAssertEqual(result?.unpaidDays, 0)
            XCTAssertTrue(result?.autoApproveEligible ?? false)
        }

        func testPaternalExceedDefault() {
            let result = checker.evaluate(input: SpecialLeaveDurationInput(
                leaveType: .paternal,
                requestedBusinessDays: 15,
                defaultDurations: defaults
            ))
            XCTAssertNotNil(result)
            XCTAssertEqual(result?.paidDays, 10)
            XCTAssertEqual(result?.unpaidDays, 5)
            XCTAssertFalse(result?.autoApproveEligible ?? true)
            XCTAssertEqual(result?.warnings.count, 1)
        }

        func testMaternalWithinDefault() {
            let result = checker.evaluate(input: SpecialLeaveDurationInput(
                leaveType: .maternal,
                requestedBusinessDays: 60,
                defaultDurations: defaults
            ))
            XCTAssertNotNil(result)
            XCTAssertEqual(result?.paidDays, 60)
            XCTAssertEqual(result?.unpaidDays, 0)
            XCTAssertTrue(result?.autoApproveEligible ?? false)
        }

        func testBereavementExceedDefault() {
            let result = checker.evaluate(input: SpecialLeaveDurationInput(
                leaveType: .bereavement,
                requestedBusinessDays: 7,
                defaultDurations: defaults
            ))
            XCTAssertNotNil(result)
            XCTAssertEqual(result?.paidDays, 5)
            XCTAssertEqual(result?.unpaidDays, 2)
            XCTAssertFalse(result?.autoApproveEligible ?? true)
        }

        func testPTOReturnsNil() {
            let result = checker.evaluate(input: SpecialLeaveDurationInput(
                leaveType: .pto,
                requestedBusinessDays: 5,
                defaultDurations: defaults
            ))
            XCTAssertNil(result)
        }

        func testSickReturnsNil() {
            let result = checker.evaluate(input: SpecialLeaveDurationInput(
                leaveType: .sick,
                requestedBusinessDays: 3,
                defaultDurations: defaults
            ))
            XCTAssertNil(result)
        }

        func testExactDefaultBoundary() {
            let result = checker.evaluate(input: SpecialLeaveDurationInput(
                leaveType: .paternal,
                requestedBusinessDays: 10,
                defaultDurations: defaults
            ))
            XCTAssertNotNil(result)
            XCTAssertEqual(result?.paidDays, 10)
            XCTAssertEqual(result?.unpaidDays, 0)
            XCTAssertTrue(result?.autoApproveEligible ?? false)
            XCTAssertTrue(result?.warnings.isEmpty ?? false)
        }
    }
    ```
  - [ ] 6.2: Create `functions/test/constraint-engine/special-leave-duration-checker.test.ts` with matching scenarios:
    ```typescript
    import { evaluateSpecialLeaveDuration } from '../../src/constraint-engine/special-leave-duration-checker';

    const defaults = { paternal: 10, maternal: 60, bereavement: 5 };

    describe('SpecialLeaveDurationChecker', () => {
      it('should return all paid for paternal within default', () => {
        const result = evaluateSpecialLeaveDuration({
          leaveType: 'paternal',
          requestedBusinessDays: 8,
          defaultDurations: defaults,
        });
        expect(result).not.toBeNull();
        expect(result!.paidDays).toBe(8);
        expect(result!.unpaidDays).toBe(0);
        expect(result!.autoApproveEligible).toBe(true);
      });

      it('should flag extension for paternal exceeding default', () => {
        const result = evaluateSpecialLeaveDuration({
          leaveType: 'paternal',
          requestedBusinessDays: 15,
          defaultDurations: defaults,
        });
        expect(result!.paidDays).toBe(10);
        expect(result!.unpaidDays).toBe(5);
        expect(result!.autoApproveEligible).toBe(false);
        expect(result!.warnings).toHaveLength(1);
        expect(result!.warnings[0].type).toBe('specialLeaveExtension');
      });

      it('should return null for PTO', () => {
        const result = evaluateSpecialLeaveDuration({
          leaveType: 'pto',
          requestedBusinessDays: 5,
          defaultDurations: defaults,
        });
        expect(result).toBeNull();
      });

      it('should handle exact boundary', () => {
        const result = evaluateSpecialLeaveDuration({
          leaveType: 'paternal',
          requestedBusinessDays: 10,
          defaultDurations: defaults,
        });
        expect(result!.paidDays).toBe(10);
        expect(result!.unpaidDays).toBe(0);
        expect(result!.autoApproveEligible).toBe(true);
        expect(result!.warnings).toHaveLength(0);
      });
    });
    ```

- [ ] Task 7: Configure test execution (AC: 13)
  - [ ] 7.1: Ensure all Swift test files are added to the `WorkLifeBalanceTests` target in Xcode
  - [ ] 7.2: Ensure all TypeScript test files are discovered by Jest configuration in `functions/jest.config.js`
  - [ ] 7.3: Add code coverage configuration:
    - Swift: Enable code coverage in the Xcode test scheme
    - TypeScript: Add `--coverage` flag and threshold to Jest config:
      ```json
      {
        "coverageThreshold": {
          "global": {
            "lines": 90
          }
        }
      }
      ```
  - [ ] 7.4: Verify all tests pass with `xcodebuild test` and `npm test` respectively

## Dev Notes

- **Test Isolation:** Each test must be fully independent. Do not share mutable state between tests. Use fresh instances of checkers in `setUp` or at the test level.
- **Date Helper:** Both Swift and TypeScript tests need a consistent date parsing helper. In Swift, use a `DateFormatter` with `yyyy-MM-dd` format and UTC timezone. In TypeScript, use ISO string parsing.
- **Shared Scenarios vs Direct Tests:** Story 3-10 creates the shared scenario infrastructure. This story (3-11) creates direct unit tests that may overlap with shared scenarios but also include additional edge cases that are language-specific or too granular for the shared file. Both approaches complement each other.
- **Test Naming Convention:**
  - Swift: `testDescriptiveName()` (e.g., `testPartialExceedPool`)
  - TypeScript: `it('should describe expected behavior', ...)` (e.g., `it('should flag 2 unpaid days when pool partially exceeded')`)
- **No Mocking Required:** Because the constraint engine is pure (no external dependencies), tests do not need mocks. All inputs are plain data structures. This is a direct benefit of the pure Swift / no-Firebase-import architectural decision.
- **Edge Cases to Prioritize:**
  - Boundary values (exactly at limit, one below, one above)
  - Zero/empty inputs (0 business days, empty arrays, nil/null dates)
  - Year boundaries (December 31 to January 1)
  - Weekend-only date ranges
  - Holidays falling on weekends (should not double-count exclusion)
- **Coverage Measurement:** Use Xcode's built-in code coverage for Swift (enable in scheme editor). Use Jest's `--coverage` for TypeScript. Target 90% line coverage per source file, not just globally.
- **Test Execution Order:** Tests within a class/describe block should not depend on execution order. XCTest and Jest both randomize order by default.

### Project Structure Notes

After completion:
```
ios/WorkLifeBalanceTests/ConstraintEngine/
├── BusinessDayCalculatorTests.swift      # NEW
├── CooldownCheckerTests.swift            # NEW
├── PairGroupResolverTests.swift          # NEW
├── EventZoneCheckerTests.swift           # NEW
├── SickDayPoolCheckerTests.swift         # NEW
├── SpecialLeaveDurationCheckerTests.swift # NEW
└── ConstraintConsistencyTests.swift      # From Story 3-10

functions/test/constraint-engine/
├── business-day-calculator.test.ts       # NEW
├── cooldown-checker.test.ts              # NEW
├── pair-group-resolver.test.ts           # NEW
├── event-zone-checker.test.ts            # NEW
├── sick-day-pool-checker.test.ts         # NEW
├── special-leave-duration-checker.test.ts # NEW
└── constraint-consistency.test.ts        # From Story 3-10
```

### References

- Story 3-3: Business Day Calculator (source under test)
- Story 3-4: Cooldown Calculation (source under test)
- Story 3-5: Pair Group Conflict Detection (source under test)
- Story 3-6: Event Yellow Zone Generation (source under test)
- Story 3-7: Sick Day Pool Tracking (source under test)
- Story 3-8: Special Leave Auto-Approval (source under test)
- Story 3-10: Client-Server Consistency (shared scenario infrastructure)
- Coding Standards: Swift -- XCTest, 4-space indent; TypeScript -- Jest, 2-space indent

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
