# Story 3.3: Business Day Calculator

Status: ready-for-dev

## Story

As a system,
I want to accurately calculate business days between two dates excluding weekends, US Federal holidays, and EOY break,
so that leave duration is computed consistently across client and server for PTO maximum enforcement and display.

## Acceptance Criteria (BDD)

### AC1: Weekends Excluded
**Given** a date range from Monday 2026-06-01 to Friday 2026-06-05
**When** business days are calculated
**Then** the result is 5 (Monday through Friday)

**Given** a date range from Monday 2026-06-01 to Sunday 2026-06-07
**When** business days are calculated
**Then** the result is 5 (Saturday and Sunday excluded)

### AC2: US Federal Holidays Excluded
**Given** a date range that includes July 4, 2026 (a Saturday, observed Friday July 3)
**When** business days are calculated with holidays list containing 2026-07-03
**Then** the observed holiday date is excluded from the count

**Given** a date range that includes Monday January 19, 2026 (MLK Day)
**When** business days are calculated with holidays list containing 2026-01-19
**Then** that Monday is excluded from the count

### AC3: EOY Break Period Excluded
**Given** a date range spanning December 22, 2026 to January 2, 2027
**And** the EOY break is configured as December 24 to January 1
**When** business days are calculated
**Then** all dates falling within the EOY break range are excluded
**And** December 22 and 23 are counted (if weekdays)
**And** January 2 is counted (if weekday, and if not a holiday)

### AC4: Combined Exclusions
**Given** a date range that includes a weekend, a federal holiday, and falls partially within EOY break
**When** business days are calculated
**Then** all three exclusion types are applied
**And** a date is only subtracted once even if it matches multiple exclusion criteria (e.g., a holiday that falls on a weekend)

### AC5: Single Day Request
**Given** a start date and end date that are the same weekday
**When** business days are calculated
**Then** the result is 1

**Given** a start date and end date that are the same Saturday
**When** business days are calculated
**Then** the result is 0

### AC6: Swift and TypeScript Parity
**Given** the shared test scenario `business_day_spanning_eoy_with_holidays`
**When** the Swift `BusinessDayCalculator.count(from:to:holidays:eoyBreakStart:eoyBreakEnd:)` is called
**And** the TypeScript `countBusinessDays(startDate, endDate, holidays, eoyBreakStart, eoyBreakEnd)` is called
**Then** both return the same integer result

### AC7: Business Day Max Warning for PTO
**Given** a PTO request spanning 12 business days
**And** the system config `ptoMaxBusinessDays` is 10
**When** the business day calculator determines the count exceeds the max
**Then** a `ConstraintWarning` with type `businessDayMax` and severity `yellow` is returned
**And** the message includes the actual count and the maximum

### AC8: Inclusive Date Range
**Given** startDate is 2026-03-02 (Monday) and endDate is 2026-03-06 (Friday)
**When** business days are calculated
**Then** both the start date and end date are included in the count
**And** the result is 5

## Tasks / Subtasks

- [ ] Task 1: Implement Swift BusinessDayCalculator (AC: 1, 2, 3, 4, 5, 8)
  - [ ] 1.1: Create `ios/WorkLifeBalance/ConstraintEngine/BusinessDayCalculator.swift`:
    ```swift
    import Foundation

    /// Calculates business days excluding weekends, holidays, and EOY break.
    struct BusinessDayCalculator {
        private let calendar: Calendar

        init(calendar: Calendar = .current) {
            var cal = calendar
            cal.timeZone = TimeZone(identifier: "America/New_York")!
            self.calendar = cal
        }

        /// Count business days between startDate and endDate (inclusive).
        func count(
            from startDate: Date,
            to endDate: Date,
            holidays: [Date],
            eoyBreakStart: Date?,
            eoyBreakEnd: Date?
        ) -> Int {
            guard startDate <= endDate else { return 0 }

            let startDay = calendar.startOfDay(for: startDate)
            let endDay = calendar.startOfDay(for: endDate)

            let holidaySet = Set(holidays.map { calendar.startOfDay(for: $0) })

            var count = 0
            var current = startDay

            while current <= endDay {
                if isBusinessDay(
                    current,
                    holidaySet: holidaySet,
                    eoyBreakStart: eoyBreakStart,
                    eoyBreakEnd: eoyBreakEnd
                ) {
                    count += 1
                }
                guard let next = calendar.date(
                    byAdding: .day, value: 1, to: current
                ) else { break }
                current = next
            }

            return count
        }

        /// Check if a date is a business day.
        func isBusinessDay(
            _ date: Date,
            holidaySet: Set<Date>,
            eoyBreakStart: Date?,
            eoyBreakEnd: Date?
        ) -> Bool {
            let day = calendar.startOfDay(for: date)

            // Exclude weekends
            let weekday = calendar.component(.weekday, from: day)
            if weekday == 1 || weekday == 7 { return false }

            // Exclude holidays
            if holidaySet.contains(day) { return false }

            // Exclude EOY break
            if let breakStart = eoyBreakStart,
               let breakEnd = eoyBreakEnd {
                let breakStartDay = calendar.startOfDay(for: breakStart)
                let breakEndDay = calendar.startOfDay(for: breakEnd)
                if day >= breakStartDay && day <= breakEndDay {
                    return false
                }
            }

            return true
        }
    }
    ```

- [ ] Task 2: Implement TypeScript business day calculator (AC: 1, 2, 3, 4, 5, 6, 8)
  - [ ] 2.1: Create `functions/src/constraint-engine/business-day-calculator.ts`:
    ```typescript
    import { ConstraintContext, ConstraintWarning } from './types';

    /**
     * Count business days between startDate and endDate (inclusive),
     * excluding weekends, holidays, and EOY break.
     */
    export function countBusinessDays(
      startDate: Date,
      endDate: Date,
      holidays: Date[],
      eoyBreakStart: Date | null,
      eoyBreakEnd: Date | null
    ): number {
      if (startDate > endDate) return 0;

      const holidaySet = new Set(
        holidays.map((d) => normalizeDate(d).getTime())
      );

      let count = 0;
      const current = normalizeDate(startDate);
      const end = normalizeDate(endDate);

      while (current <= end) {
        if (
          isBusinessDay(
            current,
            holidaySet,
            eoyBreakStart,
            eoyBreakEnd
          )
        ) {
          count++;
        }
        current.setDate(current.getDate() + 1);
      }

      return count;
    }

    function isBusinessDay(
      date: Date,
      holidaySet: Set<number>,
      eoyBreakStart: Date | null,
      eoyBreakEnd: Date | null
    ): boolean {
      const day = date.getDay();

      // Exclude weekends (0 = Sunday, 6 = Saturday)
      if (day === 0 || day === 6) return false;

      // Exclude holidays
      if (holidaySet.has(date.getTime())) return false;

      // Exclude EOY break
      if (eoyBreakStart && eoyBreakEnd) {
        const breakStart = normalizeDate(eoyBreakStart);
        const breakEnd = normalizeDate(eoyBreakEnd);
        if (date >= breakStart && date <= breakEnd) return false;
      }

      return true;
    }

    function normalizeDate(date: Date): Date {
      const d = new Date(date);
      d.setHours(0, 0, 0, 0);
      return d;
    }

    /**
     * Check if PTO request exceeds business day maximum.
     * Returns a warning if count > ptoMaxBusinessDays.
     */
    export function checkBusinessDayMax(
      context: ConstraintContext
    ): ConstraintWarning[] {
      const businessDays = countBusinessDays(
        context.startDate,
        context.endDate,
        context.holidays,
        context.eoyBreakStart,
        context.eoyBreakEnd
      );

      if (businessDays > context.ptoMaxBusinessDays) {
        return [
          {
            type: 'businessDayMax',
            message: `Request is ${businessDays} business days, exceeding the ${context.ptoMaxBusinessDays}-day maximum.`,
            severity: 'yellow',
          },
        ];
      }

      return [];
    }
    ```

- [ ] Task 3: Create Swift unit tests (AC: 1, 2, 3, 4, 5, 8)
  - [ ] 3.1: Create `ios/WorkLifeBalanceTests/ConstraintEngine/BusinessDayCalculatorTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class BusinessDayCalculatorTests: XCTestCase {
        private var calculator: BusinessDayCalculator!
        private var calendar: Calendar!

        override func setUp() {
            super.setUp()
            calendar = Calendar.current
            calendar.timeZone = TimeZone(identifier: "America/New_York")!
            calculator = BusinessDayCalculator(calendar: calendar)
        }

        func testWeekdaysOnlyMonToFri() {
            // 2026-06-01 (Mon) to 2026-06-05 (Fri) = 5 days
            let start = makeDate(2026, 6, 1)
            let end = makeDate(2026, 6, 5)
            let result = calculator.count(
                from: start, to: end,
                holidays: [], eoyBreakStart: nil, eoyBreakEnd: nil
            )
            XCTAssertEqual(result, 5)
        }

        func testWeekendExcluded() {
            // 2026-06-01 (Mon) to 2026-06-07 (Sun) = 5 business days
            let start = makeDate(2026, 6, 1)
            let end = makeDate(2026, 6, 7)
            let result = calculator.count(
                from: start, to: end,
                holidays: [], eoyBreakStart: nil, eoyBreakEnd: nil
            )
            XCTAssertEqual(result, 5)
        }

        func testHolidayExcluded() {
            // 2026-01-19 is MLK Day (Monday)
            // 2026-01-19 (Mon) to 2026-01-23 (Fri) = 4 business days
            let start = makeDate(2026, 1, 19)
            let end = makeDate(2026, 1, 23)
            let holidays = [makeDate(2026, 1, 19)]
            let result = calculator.count(
                from: start, to: end,
                holidays: holidays, eoyBreakStart: nil, eoyBreakEnd: nil
            )
            XCTAssertEqual(result, 4)
        }

        func testEoyBreakExcluded() {
            // Dec 22 (Mon) to Jan 2 (Fri)
            // EOY break Dec 24 - Jan 1
            // Business days: Dec 22, 23, Jan 2 = 3
            let start = makeDate(2026, 12, 22)
            let end = makeDate(2027, 1, 2)
            let eoyStart = makeDate(2026, 12, 24)
            let eoyEnd = makeDate(2027, 1, 1)
            let result = calculator.count(
                from: start, to: end,
                holidays: [],
                eoyBreakStart: eoyStart, eoyBreakEnd: eoyEnd
            )
            // Dec 22 (Tue), 23 (Wed), Jan 2 (Fri) = 3
            XCTAssertEqual(result, 3)
        }

        func testSingleWeekday() {
            let date = makeDate(2026, 6, 1) // Monday
            let result = calculator.count(
                from: date, to: date,
                holidays: [], eoyBreakStart: nil, eoyBreakEnd: nil
            )
            XCTAssertEqual(result, 1)
        }

        func testSingleWeekend() {
            let date = makeDate(2026, 6, 6) // Saturday
            let result = calculator.count(
                from: date, to: date,
                holidays: [], eoyBreakStart: nil, eoyBreakEnd: nil
            )
            XCTAssertEqual(result, 0)
        }

        func testStartAfterEndReturnsZero() {
            let start = makeDate(2026, 6, 5)
            let end = makeDate(2026, 6, 1)
            let result = calculator.count(
                from: start, to: end,
                holidays: [], eoyBreakStart: nil, eoyBreakEnd: nil
            )
            XCTAssertEqual(result, 0)
        }

        // MARK: - Helpers

        private func makeDate(
            _ year: Int, _ month: Int, _ day: Int
        ) -> Date {
            calendar.date(
                from: DateComponents(year: year, month: month, day: day)
            )!
        }
    }
    ```

- [ ] Task 4: Create TypeScript unit tests (AC: 1, 2, 3, 4, 5, 6, 8)
  - [ ] 4.1: Create `functions/test/constraint-engine/business-day-calculator.test.ts`:
    ```typescript
    import {
      countBusinessDays,
      checkBusinessDayMax,
    } from '../../src/constraint-engine/business-day-calculator';

    describe('countBusinessDays', () => {
      it('counts Mon-Fri as 5 business days', () => {
        const result = countBusinessDays(
          new Date('2026-06-01'), // Mon
          new Date('2026-06-05'), // Fri
          [], null, null
        );
        expect(result).toBe(5);
      });

      it('excludes weekends', () => {
        const result = countBusinessDays(
          new Date('2026-06-01'), // Mon
          new Date('2026-06-07'), // Sun
          [], null, null
        );
        expect(result).toBe(5);
      });

      it('excludes holidays', () => {
        const result = countBusinessDays(
          new Date('2026-01-19'), // Mon (MLK Day)
          new Date('2026-01-23'), // Fri
          [new Date('2026-01-19')],
          null, null
        );
        expect(result).toBe(4);
      });

      it('excludes EOY break period', () => {
        const result = countBusinessDays(
          new Date('2026-12-22'),
          new Date('2027-01-02'),
          [],
          new Date('2026-12-24'),
          new Date('2027-01-01')
        );
        expect(result).toBe(3);
      });

      it('returns 1 for single weekday', () => {
        const result = countBusinessDays(
          new Date('2026-06-01'),
          new Date('2026-06-01'),
          [], null, null
        );
        expect(result).toBe(1);
      });

      it('returns 0 for single weekend day', () => {
        const result = countBusinessDays(
          new Date('2026-06-06'), // Sat
          new Date('2026-06-06'),
          [], null, null
        );
        expect(result).toBe(0);
      });

      it('returns 0 when start > end', () => {
        const result = countBusinessDays(
          new Date('2026-06-05'),
          new Date('2026-06-01'),
          [], null, null
        );
        expect(result).toBe(0);
      });
    });

    describe('checkBusinessDayMax', () => {
      it('returns warning when exceeding max', () => {
        const warnings = checkBusinessDayMax({
          leaveType: 'pto',
          startDate: new Date('2026-06-01'),
          endDate: new Date('2026-06-19'), // 15 business days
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
        });
        expect(warnings).toHaveLength(1);
        expect(warnings[0].type).toBe('businessDayMax');
        expect(warnings[0].severity).toBe('yellow');
      });

      it('returns no warning when within max', () => {
        const warnings = checkBusinessDayMax({
          leaveType: 'pto',
          startDate: new Date('2026-06-01'),
          endDate: new Date('2026-06-05'),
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
        });
        expect(warnings).toHaveLength(0);
      });
    });
    ```

- [ ] Task 5: Add shared test scenarios for business day calculator (AC: 6)
  - [ ] 5.1: Add business day scenarios to `shared-test-scenarios/constraint-scenarios.json`:
    ```json
    {
      "name": "business_day_two_full_weeks",
      "input": {
        "startDate": "2026-06-01",
        "endDate": "2026-06-12",
        "holidays": [],
        "eoyBreakStart": null,
        "eoyBreakEnd": null
      },
      "expectedBusinessDays": 10
    }
    ```
  - [ ] 5.2: Create scenario-driven test in both Swift and TypeScript that load from shared JSON

- [ ] Task 6: Update ConstraintEngine to use BusinessDayCalculator (AC: 7)
  - [ ] 6.1: Replace the stub business day logic in `ConstraintEngine.swift` with a call to `BusinessDayCalculator.count()`
  - [ ] 6.2: Replace the stub in `constraint-engine.ts` with `checkBusinessDayMax()`

## Dev Notes

- **Date Normalization:** Both implementations must normalize dates to midnight (start of day) before comparison. Swift uses `Calendar.startOfDay(for:)`, TypeScript uses manual `setHours(0,0,0,0)`. Timezone differences can cause off-by-one errors if not handled carefully.
- **Timezone:** The calculator uses Eastern Time (`America/New_York`) as the canonical timezone. All date comparisons should use this timezone to avoid ambiguity. Holiday dates in Firestore are stored as timestamps at midnight ET.
- **Inclusive Range:** Both start and end dates are included in the count. A single-day request (startDate == endDate) returns 1 if it is a business day, 0 if it is not.
- **Holiday Overlap:** A holiday that falls on a weekend should not be double-counted. The `isBusinessDay` check already handles this since weekends are excluded first, and the holiday check only matters for weekdays.
- **EOY Break as Config:** The EOY break start/end dates come from `systemConfig/global`. They are not hardcoded. If the config does not specify EOY break dates, the break is not applied (null check).
- **Performance:** For typical leave requests (1-30 days), the day-by-day iteration is efficient. For very long ranges, a mathematical approach could be used, but the simplicity of iteration is preferred for correctness and maintainability.
- **US Federal Holidays List:** The holidays are stored in the `holidays` collection in Firestore and passed to the calculator. The calculator does not determine which holidays exist; it only checks against the provided list. Holiday management is a separate admin concern.

### Project Structure Notes

After completion, new and modified files:

```
ios/WorkLifeBalance/
├── ConstraintEngine/
│   └── BusinessDayCalculator.swift          (NEW)

ios/WorkLifeBalanceTests/
├── ConstraintEngine/
│   └── BusinessDayCalculatorTests.swift     (NEW)

functions/src/
├── constraint-engine/
│   └── business-day-calculator.ts           (MODIFIED - replace stub)

functions/test/
├── constraint-engine/
│   └── business-day-calculator.test.ts      (NEW)

shared-test-scenarios/
└── constraint-scenarios.json                (MODIFIED - add scenarios)
```

### References

- FR34: Business day calculation excluding weekends, holidays, EOY break
- FR36: 10 business day maximum for PTO
- [US Federal Holidays](https://www.opm.gov/policy-data-oversight/pay-leave/federal-holidays/)
- FR44: Year boundary transitions

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
