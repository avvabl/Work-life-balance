# Story 3.6: Event Yellow Zone Generation

Status: ready-for-dev

## Story

As a system,
I want to detect when requested leave overlaps with an event's yellow zone (the event period plus one week prior),
so that employees receive an advisory warning about taking leave near important company events.

## Acceptance Criteria (BDD)

### AC1: Leave Overlapping Event Date Range
**Given** an event "Company Summit" from 2026-07-15 to 2026-07-17
**And** the yellow zone starts on 2026-07-08 (1 week before event start)
**When** the user requests leave from 2026-07-16 to 2026-07-18
**Then** a `ConstraintWarning` is returned with type `eventYellowZone` and severity `yellow`
**And** the message includes the event name "Company Summit"

### AC2: Leave Overlapping Yellow Zone Pre-Period
**Given** an event "Company Summit" from 2026-07-15 to 2026-07-17
**And** the yellow zone starts on 2026-07-08
**When** the user requests leave from 2026-07-09 to 2026-07-11
**Then** a `ConstraintWarning` is returned with type `eventYellowZone`
**And** the message indicates the leave is near the event

### AC3: Leave Outside Yellow Zone
**Given** an event "Company Summit" from 2026-07-15 to 2026-07-17
**And** the yellow zone starts on 2026-07-08
**When** the user requests leave from 2026-06-25 to 2026-06-27
**Then** no event yellow zone warning is returned

### AC4: Event With Audience Type "all"
**Given** an event with `audienceType: "all"`
**When** any user requests leave overlapping the event's yellow zone
**Then** a yellow zone warning is returned regardless of the user's ID

### AC5: Event With Audience Type "specific"
**Given** an event with `audienceType: "specific"` and `audienceUserIds: ["user1", "user2"]`
**When** user1 requests leave overlapping the event's yellow zone
**Then** a yellow zone warning is returned

**When** user3 (not in the audience) requests leave overlapping the event's yellow zone
**Then** no yellow zone warning is returned

### AC6: Multiple Events in Yellow Zone
**Given** two events whose yellow zones both overlap the requested leave
**When** the user requests leave
**Then** two separate `ConstraintWarning` items are returned, one per event
**And** each warning includes its respective event name

### AC7: Yellow Zone Calculation
**Given** an event starting on 2026-07-15
**When** the yellow zone is computed
**Then** the yellow zone start is 2026-07-08 (exactly 7 calendar days before event start)
**And** the yellow zone end is the event's end date
**And** the full yellow zone range is [yellowZoneStart, eventEndDate]

### AC8: Adjacent Dates Not Overlapping
**Given** an event's yellow zone ends on 2026-07-17
**When** the user requests leave starting on 2026-07-18
**Then** no yellow zone warning is returned

### AC9: Swift and TypeScript Parity
**Given** the shared event yellow zone test scenarios
**When** evaluated by both `EventZoneChecker.swift` and `event-zone-checker.ts`
**Then** both produce identical warnings for the same input data

### AC10: User ID Context for Audience Filtering
**Given** the constraint context includes the requesting user's ID
**When** event audience filtering is performed
**Then** the engine correctly filters events by audience type and user membership
**And** the user ID is available in the `ConstraintContext`

## Tasks / Subtasks

- [ ] Task 1: Update ConstraintContext with userId (AC: 10)
  - [ ] 1.1: Add `userId: String` field to `ConstraintContext` in Swift
  - [ ] 1.2: Add `userId: string` field to `ConstraintContext` interface in TypeScript `types.ts`
  - [ ] 1.3: Update all existing context construction sites (tests, context builders) to include `userId`

- [ ] Task 2: Implement Swift EventZoneChecker (AC: 1, 2, 3, 4, 5, 6, 7, 8)
  - [ ] 2.1: Create `ios/WorkLifeBalance/ConstraintEngine/EventZoneChecker.swift`:
    ```swift
    import Foundation

    /// Detects leave requests that overlap with event yellow zones.
    /// Yellow zone = 1 week before event start through event end.
    struct EventZoneChecker: ConstraintChecker {
        func check(context: ConstraintContext) -> [ConstraintWarning] {
            var warnings: [ConstraintWarning] = []

            for event in context.events {
                // Audience filtering
                if !isUserInAudience(
                    userId: context.userId,
                    event: event
                ) {
                    continue
                }

                // Check overlap with yellow zone
                // Yellow zone: [yellowZoneStart, eventEndDate]
                if datesOverlap(
                    start1: context.startDate,
                    end1: context.endDate,
                    start2: event.yellowZoneStart,
                    end2: event.endDate
                ) {
                    warnings.append(ConstraintWarning(
                        type: .eventYellowZone,
                        message: "Leave overlaps with the yellow zone for \"\(event.name)\" (\(formatted(event.startDate)) - \(formatted(event.endDate))).",
                        severity: .yellow
                    ))
                }
            }

            return warnings
        }

        private func isUserInAudience(
            userId: String,
            event: EventData
        ) -> Bool {
            switch event.audienceType {
            case .all:
                return true
            case .specific:
                return event.audienceUserIds.contains(userId)
            }
        }

        /// Two date ranges overlap when start1 < end2 AND start2 < end1.
        /// Uses strict < so adjacent dates are not overlapping.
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

- [ ] Task 3: Implement TypeScript event zone checker (AC: 1, 2, 3, 4, 5, 6, 7, 8, 9)
  - [ ] 3.1: Create `functions/src/constraint-engine/event-zone-checker.ts`:
    ```typescript
    import { ConstraintContext, ConstraintWarning, EventData } from './types';

    /**
     * Detect leave requests that overlap with event yellow zones.
     * Yellow zone = 1 week before event start through event end.
     */
    export function checkEventYellowZone(
      context: ConstraintContext
    ): ConstraintWarning[] {
      const warnings: ConstraintWarning[] = [];

      for (const event of context.events) {
        // Audience filtering
        if (!isUserInAudience(context.userId, event)) {
          continue;
        }

        // Check overlap with yellow zone range
        if (
          datesOverlap(
            context.startDate, context.endDate,
            event.yellowZoneStart, event.endDate
          )
        ) {
          const startStr = formatDate(event.startDate);
          const endStr = formatDate(event.endDate);
          warnings.push({
            type: 'eventYellowZone',
            message: `Leave overlaps with the yellow zone for "${event.name}" (${startStr} - ${endStr}).`,
            severity: 'yellow',
          });
        }
      }

      return warnings;
    }

    function isUserInAudience(
      userId: string,
      event: EventData
    ): boolean {
      if (event.audienceType === 'all') return true;
      return event.audienceUserIds.includes(userId);
    }

    /**
     * Two date ranges overlap when start1 < end2 AND start2 < end1.
     * Adjacent dates are not overlapping.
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

- [ ] Task 4: Create Swift unit tests (AC: 1, 2, 3, 4, 5, 6, 7, 8)
  - [ ] 4.1: Create `ios/WorkLifeBalanceTests/ConstraintEngine/EventZoneCheckerTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class EventZoneCheckerTests: XCTestCase {
        private var checker: EventZoneChecker!
        private var calendar: Calendar!

        override func setUp() {
            super.setUp()
            checker = EventZoneChecker()
            calendar = Calendar.current
        }

        func testOverlapWithEventDates() {
            let context = makeContext(
                startDate: makeDate(2026, 7, 16),
                endDate: makeDate(2026, 7, 18),
                events: [makeSummitEvent()]
            )
            let warnings = checker.check(context: context)
            XCTAssertEqual(warnings.count, 1)
            XCTAssertEqual(warnings.first?.type, .eventYellowZone)
            XCTAssertTrue(
                warnings.first?.message.contains("Company Summit") ?? false
            )
        }

        func testOverlapWithYellowZonePrePeriod() {
            let context = makeContext(
                startDate: makeDate(2026, 7, 9),
                endDate: makeDate(2026, 7, 11),
                events: [makeSummitEvent()]
            )
            let warnings = checker.check(context: context)
            XCTAssertEqual(warnings.count, 1)
        }

        func testNoOverlapOutsideYellowZone() {
            let context = makeContext(
                startDate: makeDate(2026, 6, 25),
                endDate: makeDate(2026, 6, 27),
                events: [makeSummitEvent()]
            )
            let warnings = checker.check(context: context)
            XCTAssertTrue(warnings.isEmpty)
        }

        func testAudienceTypeAll() {
            let event = EventData(
                name: "All Hands",
                startDate: makeDate(2026, 7, 15),
                endDate: makeDate(2026, 7, 17),
                yellowZoneStart: makeDate(2026, 7, 8),
                audienceType: .all,
                audienceUserIds: []
            )
            let context = makeContext(
                userId: "anyUser",
                startDate: makeDate(2026, 7, 10),
                endDate: makeDate(2026, 7, 12),
                events: [event]
            )
            let warnings = checker.check(context: context)
            XCTAssertEqual(warnings.count, 1)
        }

        func testAudienceTypeSpecificIncluded() {
            let event = EventData(
                name: "Team Meeting",
                startDate: makeDate(2026, 7, 15),
                endDate: makeDate(2026, 7, 17),
                yellowZoneStart: makeDate(2026, 7, 8),
                audienceType: .specific,
                audienceUserIds: ["user1", "user2"]
            )
            let context = makeContext(
                userId: "user1",
                startDate: makeDate(2026, 7, 10),
                endDate: makeDate(2026, 7, 12),
                events: [event]
            )
            let warnings = checker.check(context: context)
            XCTAssertEqual(warnings.count, 1)
        }

        func testAudienceTypeSpecificExcluded() {
            let event = EventData(
                name: "Team Meeting",
                startDate: makeDate(2026, 7, 15),
                endDate: makeDate(2026, 7, 17),
                yellowZoneStart: makeDate(2026, 7, 8),
                audienceType: .specific,
                audienceUserIds: ["user1", "user2"]
            )
            let context = makeContext(
                userId: "user3",
                startDate: makeDate(2026, 7, 10),
                endDate: makeDate(2026, 7, 12),
                events: [event]
            )
            let warnings = checker.check(context: context)
            XCTAssertTrue(warnings.isEmpty)
        }

        func testMultipleEventsInYellowZone() {
            let event1 = makeSummitEvent()
            let event2 = EventData(
                name: "Training Day",
                startDate: makeDate(2026, 7, 16),
                endDate: makeDate(2026, 7, 16),
                yellowZoneStart: makeDate(2026, 7, 9),
                audienceType: .all,
                audienceUserIds: []
            )
            let context = makeContext(
                startDate: makeDate(2026, 7, 10),
                endDate: makeDate(2026, 7, 12),
                events: [event1, event2]
            )
            let warnings = checker.check(context: context)
            XCTAssertEqual(warnings.count, 2)
        }

        func testAdjacentDatesNotOverlapping() {
            let context = makeContext(
                startDate: makeDate(2026, 7, 18),
                endDate: makeDate(2026, 7, 20),
                events: [makeSummitEvent()] // ends 7/17
            )
            // start1 (7/18) < end2 (7/17) is false -> no overlap
            let warnings = checker.check(context: context)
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

        private func makeSummitEvent() -> EventData {
            EventData(
                name: "Company Summit",
                startDate: makeDate(2026, 7, 15),
                endDate: makeDate(2026, 7, 17),
                yellowZoneStart: makeDate(2026, 7, 8),
                audienceType: .all,
                audienceUserIds: []
            )
        }

        private func makeContext(
            userId: String = "currentUser",
            startDate: Date,
            endDate: Date,
            events: [EventData]
        ) -> ConstraintContext {
            ConstraintContext(
                userId: userId,
                leaveType: .pto,
                startDate: startDate,
                endDate: endDate,
                lastPtoEndDate: nil,
                sickDaysUsed: 0,
                sickDaysTotal: 10,
                pairGroupId: nil,
                pairGroupMemberLeaves: [],
                events: events,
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

- [ ] Task 5: Create TypeScript unit tests (AC: 1, 2, 3, 4, 5, 6, 7, 8, 9)
  - [ ] 5.1: Create `functions/test/constraint-engine/event-zone-checker.test.ts`:
    ```typescript
    import { checkEventYellowZone } from '../../src/constraint-engine/event-zone-checker';
    import { ConstraintContext, EventData } from '../../src/constraint-engine/types';

    const summitEvent: EventData = {
      name: 'Company Summit',
      startDate: new Date('2026-07-15'),
      endDate: new Date('2026-07-17'),
      yellowZoneStart: new Date('2026-07-08'),
      audienceType: 'all',
      audienceUserIds: [],
    };

    function makeContext(
      overrides: Partial<ConstraintContext> = {}
    ): ConstraintContext {
      return {
        userId: 'currentUser',
        leaveType: 'pto',
        startDate: new Date('2026-07-10'),
        endDate: new Date('2026-07-12'),
        lastPtoEndDate: null,
        sickDaysUsed: 0,
        sickDaysTotal: 10,
        pairGroupId: null,
        pairGroupMemberLeaves: [],
        events: [summitEvent],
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

    describe('checkEventYellowZone', () => {
      it('warns when leave overlaps event dates', () => {
        const context = makeContext({
          startDate: new Date('2026-07-16'),
          endDate: new Date('2026-07-18'),
        });
        const warnings = checkEventYellowZone(context);
        expect(warnings).toHaveLength(1);
        expect(warnings[0].type).toBe('eventYellowZone');
        expect(warnings[0].message).toContain('Company Summit');
      });

      it('warns when leave overlaps yellow zone pre-period', () => {
        const context = makeContext({
          startDate: new Date('2026-07-09'),
          endDate: new Date('2026-07-11'),
        });
        const warnings = checkEventYellowZone(context);
        expect(warnings).toHaveLength(1);
      });

      it('no warning when leave is outside yellow zone', () => {
        const context = makeContext({
          startDate: new Date('2026-06-25'),
          endDate: new Date('2026-06-27'),
        });
        const warnings = checkEventYellowZone(context);
        expect(warnings).toHaveLength(0);
      });

      it('audience all includes every user', () => {
        const context = makeContext({ userId: 'anyUser' });
        const warnings = checkEventYellowZone(context);
        expect(warnings).toHaveLength(1);
      });

      it('audience specific includes targeted user', () => {
        const event: EventData = {
          ...summitEvent,
          audienceType: 'specific',
          audienceUserIds: ['user1', 'user2'],
        };
        const context = makeContext({
          userId: 'user1',
          events: [event],
        });
        const warnings = checkEventYellowZone(context);
        expect(warnings).toHaveLength(1);
      });

      it('audience specific excludes non-targeted user', () => {
        const event: EventData = {
          ...summitEvent,
          audienceType: 'specific',
          audienceUserIds: ['user1', 'user2'],
        };
        const context = makeContext({
          userId: 'user3',
          events: [event],
        });
        const warnings = checkEventYellowZone(context);
        expect(warnings).toHaveLength(0);
      });

      it('returns multiple warnings for multiple events', () => {
        const event2: EventData = {
          name: 'Training Day',
          startDate: new Date('2026-07-16'),
          endDate: new Date('2026-07-16'),
          yellowZoneStart: new Date('2026-07-09'),
          audienceType: 'all',
          audienceUserIds: [],
        };
        const context = makeContext({
          events: [summitEvent, event2],
        });
        const warnings = checkEventYellowZone(context);
        expect(warnings).toHaveLength(2);
      });

      it('adjacent dates are not overlapping', () => {
        const context = makeContext({
          startDate: new Date('2026-07-18'),
          endDate: new Date('2026-07-20'),
        });
        const warnings = checkEventYellowZone(context);
        expect(warnings).toHaveLength(0);
      });
    });
    ```

- [ ] Task 6: Add shared test scenarios (AC: 9)
  - [ ] 6.1: Add event yellow zone scenarios to `shared-test-scenarios/constraint-scenarios.json`

- [ ] Task 7: Wire EventZoneChecker into ConstraintEngine (AC: 1)
  - [ ] 7.1: Replace stub event zone checker in `ConstraintEngine.swift` with real `EventZoneChecker`
  - [ ] 7.2: Replace stub in `constraint-engine.ts` with real `checkEventYellowZone` import

## Dev Notes

- **Yellow Zone Definition:** The yellow zone for an event spans from 7 calendar days before the event start date through the event end date. The `yellowZoneStart` is pre-calculated and stored on the event document in Firestore, so the checker does not need to compute it. However, the checker validates against the range `[yellowZoneStart, eventEndDate]`.
- **Audience Filtering:** Events can target all employees (`audienceType: "all"`) or specific users (`audienceType: "specific"` with `audienceUserIds` array). The checker must know the requesting user's ID to filter specific-audience events. This requires adding `userId` to `ConstraintContext` if not already present.
- **ConstraintContext Update:** This story adds `userId` to `ConstraintContext`. All existing context construction sites (tests, context builders in Stories 3-1 through 3-5, and the server context builder) must be updated to include `userId`. Coordinate with dependent stories.
- **Overlap Logic:** Uses the same `start1 < end2 AND start2 < end1` pattern as pair group conflict detection (Story 3-5). Adjacent dates are not considered overlapping.
- **Pre-Calculated yellowZoneStart:** The `yellowZoneStart` field on event documents is auto-calculated when events are created/updated (typically by a Cloud Function trigger or admin action). The constraint checker trusts this pre-calculated value rather than computing it. This keeps the checker simple and consistent.
- **Message Format:** The warning message includes the event name and dates: `"Leave overlaps with the yellow zone for "Event Name" (Jul 15 - Jul 17)."`. Both Swift and TypeScript must produce matching message formats for parity.
- **All Leave Types:** Event yellow zone checking applies to all leave types (PTO, sick, special). Any leave near an important event should trigger the advisory.

### Project Structure Notes

After completion, new and modified files:

```
ios/WorkLifeBalance/
├── Models/
│   └── ConstraintContext.swift              (MODIFIED - add userId)
├── ConstraintEngine/
│   └── EventZoneChecker.swift               (NEW)

ios/WorkLifeBalanceTests/
├── ConstraintEngine/
│   └── EventZoneCheckerTests.swift          (NEW)

functions/src/
├── constraint-engine/
│   ├── types.ts                             (MODIFIED - add userId)
│   ├── context-builder.ts                   (MODIFIED - populate userId)
│   └── event-zone-checker.ts               (MODIFIED - replace stub)

functions/test/
├── constraint-engine/
│   └── event-zone-checker.test.ts           (NEW)

shared-test-scenarios/
└── constraint-scenarios.json                (MODIFIED - add event zone scenarios)
```

### References

- FR42: Event yellow zone advisory warnings
- Data model: `events` collection with `yellowZoneStart`, `audienceType`, `audienceUserIds`
- Story 3-5: Shares the same date overlap logic pattern

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
