# Story 3.10: Client-Server Consistency

Status: ready-for-dev

## Story

As a developer,
I want a shared test scenario infrastructure that validates the client (Swift) and server (TypeScript) constraint engines produce identical results for the same inputs,
so that users see the same warnings on the client as the server computes at submission time, ensuring a consistent experience.

## Acceptance Criteria (BDD)

### AC1: Shared Scenario JSON File Structure
**Given** the file `shared-test-scenarios/constraint-scenarios.json` exists
**When** I inspect its structure
**Then** it contains scenario groups keyed by checker name: `businessDayCalculator`, `cooldown`, `pairGroup`, `eventZone`, `sickDayPool`, `specialLeaveDuration`, `advisoryBehavior`, `integration`
**And** each group is an array of scenario objects with `name`, `description` (optional), `input`, and `expected` fields
**And** all date values use ISO 8601 format (`YYYY-MM-DD`)
**And** the file is valid JSON parseable by both Swift `JSONDecoder` and TypeScript `JSON.parse`

### AC2: Swift Test Harness Loads Shared Scenarios
**Given** the shared scenario file exists at `shared-test-scenarios/constraint-scenarios.json`
**When** the XCTest suite `ConstraintConsistencyTests.swift` runs
**Then** it loads and parses the JSON file from the project bundle
**And** it iterates over each scenario in each group
**And** it executes the corresponding Swift checker with the scenario's input
**And** it asserts the output matches the scenario's expected values

### AC3: TypeScript Test Harness Loads Shared Scenarios
**Given** the shared scenario file exists at `shared-test-scenarios/constraint-scenarios.json`
**When** the Jest test suite `constraint-consistency.test.ts` runs
**Then** it loads and parses the JSON file using `require` or `fs.readFileSync`
**And** it iterates over each scenario in each group
**And** it executes the corresponding TypeScript checker with the scenario's input
**And** it asserts the output matches the scenario's expected values

### AC4: Business Day Calculator Consistency
**Given** shared scenarios for `businessDayCalculator` with various date ranges, holidays, and EOY exclusions
**When** both `BusinessDayCalculator.swift` and `business-day-calculator.ts` process each scenario
**Then** both return identical `businessDays` counts for every scenario

### AC5: Cooldown Checker Consistency
**Given** shared scenarios for `cooldown` with various last PTO end dates and cooldown periods
**When** both `CooldownChecker.swift` and `cooldown-checker.ts` process each scenario
**Then** both return identical warning presence/absence and warning messages

### AC6: Pair Group Resolver Consistency
**Given** shared scenarios for `pairGroup` with overlapping and non-overlapping pair member leave dates
**When** both `PairGroupResolver.swift` and `pair-group-resolver.ts` process each scenario
**Then** both return identical overlap detection results and warnings

### AC7: Event Zone Checker Consistency
**Given** shared scenarios for `eventZone` with various event dates, yellow zones, and audience types
**When** both `EventZoneChecker.swift` and `event-zone-checker.ts` process each scenario
**Then** both return identical zone conflict warnings

### AC8: Sick Day Pool Consistency
**Given** shared scenarios for `sickDayPool` with various pool states and request sizes
**When** both `SickDayPoolChecker.swift` and `sick-day-pool-checker.ts` process each scenario
**Then** both return identical `paidDays`, `unpaidDays`, `autoApproveEligible`, and warning outputs

### AC9: Special Leave Duration Consistency
**Given** shared scenarios for `specialLeaveDuration` with various leave types and durations
**When** both `SpecialLeaveDurationChecker.swift` and `special-leave-duration-checker.ts` process each scenario
**Then** both return identical `paidDays`, `unpaidDays`, `autoApproveEligible`, and warning outputs

### AC10: Integration Scenario Consistency
**Given** a shared integration scenario that combines multiple constraint checks (e.g., a PTO request during cooldown with pair group overlap in an event zone)
**When** both the full `ConstraintEngine.swift` and `constraint-engine.ts` process the scenario
**Then** both return identical `warnings` arrays (same count, same types, same severities)
**And** both return identical `autoApproveEligible` values

## Tasks / Subtasks

- [ ] Task 1: Create shared scenario JSON file (AC: 1)
  - [ ] 1.1: Create `shared-test-scenarios/constraint-scenarios.json` with the master schema:
    ```json
    {
      "$schema": "constraint-scenarios-schema",
      "version": "1.0",
      "businessDayCalculator": [],
      "cooldown": [],
      "pairGroup": [],
      "eventZone": [],
      "sickDayPool": [],
      "specialLeaveDuration": [],
      "advisoryBehavior": [],
      "integration": []
    }
    ```
  - [ ] 1.2: Populate `businessDayCalculator` scenarios:
    ```json
    [
      {
        "name": "simple-weekday-range",
        "input": { "startDate": "2026-03-02", "endDate": "2026-03-06", "holidays": [], "eoyBreakStart": null, "eoyBreakEnd": null },
        "expected": { "businessDays": 5 }
      },
      {
        "name": "range-with-weekend",
        "input": { "startDate": "2026-03-02", "endDate": "2026-03-09", "holidays": [], "eoyBreakStart": null, "eoyBreakEnd": null },
        "expected": { "businessDays": 6 }
      },
      {
        "name": "range-with-holiday",
        "input": { "startDate": "2026-07-01", "endDate": "2026-07-07", "holidays": ["2026-07-03"], "eoyBreakStart": null, "eoyBreakEnd": null },
        "expected": { "businessDays": 4 }
      },
      {
        "name": "range-with-eoy-break",
        "input": { "startDate": "2026-12-21", "endDate": "2027-01-02", "holidays": ["2026-12-25"], "eoyBreakStart": "2026-12-24", "eoyBreakEnd": "2027-01-01" },
        "expected": { "businessDays": 3 }
      }
    ]
    ```
  - [ ] 1.3: Populate `cooldown` scenarios (at minimum 4: no violation, exactly at boundary, within cooldown, just past cooldown)
  - [ ] 1.4: Populate `pairGroup` scenarios (at minimum 3: no overlap, full overlap, partial overlap)
  - [ ] 1.5: Populate `eventZone` scenarios (at minimum 4: no conflict, in yellow zone, in event dates, audience-targeted)
  - [ ] 1.6: Populate `sickDayPool` scenarios (from Story 3-7 Task 3)
  - [ ] 1.7: Populate `specialLeaveDuration` scenarios (from Story 3-8 Task 3)
  - [ ] 1.8: Populate `integration` scenarios (at minimum 2: clean request with no warnings, request with multiple overlapping constraints)

- [ ] Task 2: Create Swift consistency test harness (AC: 2, 4-10)
  - [ ] 2.1: Create `ios/WorkLifeBalanceTests/ConstraintEngine/ConstraintConsistencyTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class ConstraintConsistencyTests: XCTestCase {
        private var scenarios: ConstraintScenarios!

        override func setUpWithError() throws {
            let url = Bundle(for: type(of: self))
                .url(forResource: "constraint-scenarios",
                     withExtension: "json")!
            let data = try Data(contentsOf: url)
            scenarios = try JSONDecoder().decode(
                ConstraintScenarios.self, from: data
            )
        }

        func testBusinessDayCalculatorScenarios() throws {
            for scenario in scenarios.businessDayCalculator {
                let result = BusinessDayCalculator().calculate(
                    startDate: scenario.input.startDate.toDate(),
                    endDate: scenario.input.endDate.toDate(),
                    holidays: scenario.input.holidays.map { $0.toDate() },
                    eoyBreakStart: scenario.input.eoyBreakStart?.toDate(),
                    eoyBreakEnd: scenario.input.eoyBreakEnd?.toDate()
                )
                XCTAssertEqual(
                    result, scenario.expected.businessDays,
                    "Failed: \(scenario.name)"
                )
            }
        }

        // Similar test methods for each checker...
    }
    ```
  - [ ] 2.2: Create `ConstraintScenarios` Codable model to parse the JSON
  - [ ] 2.3: Add the `constraint-scenarios.json` file to the test target's bundle resources in Xcode
  - [ ] 2.4: Implement test methods for each checker group

- [ ] Task 3: Create TypeScript consistency test harness (AC: 3, 4-10)
  - [ ] 3.1: Create `functions/test/constraint-engine/constraint-consistency.test.ts`:
    ```typescript
    import * as fs from 'fs';
    import * as path from 'path';
    import { calculateBusinessDays } from '../../src/constraint-engine/business-day-calculator';
    import { evaluateCooldown } from '../../src/constraint-engine/cooldown-checker';
    import { evaluatePairGroupOverlap } from '../../src/constraint-engine/pair-group-resolver';
    import { evaluateEventZone } from '../../src/constraint-engine/event-zone-checker';
    import { evaluateSickDayPool } from '../../src/constraint-engine/sick-day-pool-checker';
    import { evaluateSpecialLeaveDuration } from '../../src/constraint-engine/special-leave-duration-checker';

    const scenariosPath = path.resolve(
      __dirname, '../../../shared-test-scenarios/constraint-scenarios.json'
    );
    const scenarios = JSON.parse(fs.readFileSync(scenariosPath, 'utf-8'));

    describe('Business Day Calculator Consistency', () => {
      for (const scenario of scenarios.businessDayCalculator) {
        it(`should match: ${scenario.name}`, () => {
          const result = calculateBusinessDays(
            scenario.input.startDate,
            scenario.input.endDate,
            scenario.input.holidays,
            scenario.input.eoyBreakStart,
            scenario.input.eoyBreakEnd
          );
          expect(result).toBe(scenario.expected.businessDays);
        });
      }
    });

    // Similar describe blocks for each checker...
    ```
  - [ ] 3.2: Implement `describe` blocks for cooldown, pairGroup, eventZone, sickDayPool, specialLeaveDuration
  - [ ] 3.3: Implement integration test that runs the full `evaluateConstraints` function
  - [ ] 3.4: Ensure all tests use `it.each` or loop patterns to dynamically generate test cases from JSON

- [ ] Task 4: Create CI validation script (AC: 4-10)
  - [ ] 4.1: Create `scripts/validate-constraint-consistency.sh` that runs both test suites:
    ```bash
    #!/bin/bash
    set -e
    echo "Running Swift constraint consistency tests..."
    xcodebuild test -scheme WorkLifeBalance \
      -testPlan ConstraintConsistency \
      -destination 'platform=iOS Simulator,name=iPhone 16'

    echo "Running TypeScript constraint consistency tests..."
    cd functions && npm test -- --testPathPattern=constraint-consistency
    ```

- [ ] Task 5: Document scenario authoring guidelines (AC: 1)
  - [ ] 5.1: Add a comment block at the top of `constraint-scenarios.json` or a sibling `README` explaining the scenario format
  - [ ] 5.2: Document that adding a new scenario to the JSON file automatically creates a test case in both Swift and TypeScript suites

## Dev Notes

- **Single Source of Truth:** The `constraint-scenarios.json` file is the single source of truth for expected behavior. When a bug is found, add a regression scenario to the JSON, then fix both engines to pass. This prevents drift between client and server.
- **Date Handling Parity:** The most common source of client-server divergence is date handling. Swift uses `Calendar`/`DateComponents` with timezone-aware `Date`, while TypeScript uses string-based ISO dates or `Date` objects. Ensure both engines treat dates as calendar dates (no timezone conversion). All dates in scenarios use `YYYY-MM-DD` format without time components.
- **JSON Parsing in Swift:** The scenario file must be added to the XCTest bundle (not the app target). In Xcode, add `constraint-scenarios.json` to the test target under "Copy Bundle Resources". Use `Bundle(for: type(of: self))` to locate it at runtime.
- **JSON Parsing in TypeScript:** Use `path.resolve(__dirname, '../../../shared-test-scenarios/constraint-scenarios.json')` to navigate from the test directory to the shared scenarios directory. Adjust path depth based on actual directory structure.
- **Scenario Coverage Targets:** Each checker should have at minimum:
  - 1 scenario with no warnings (green path)
  - 1 scenario at the exact boundary
  - 1 scenario clearly triggering a warning
  - 1 edge case (year boundary, empty input, etc.)
- **Warning Message Comparison:** When comparing warnings between Swift and TypeScript, compare `type` and `severity` strictly. For `message`, use contains/includes checks rather than exact string matching, since minor wording differences are acceptable as long as the meaning is preserved.
- **Integration Scenarios:** Integration scenarios test the full `ConstraintEngine.evaluate()` / `evaluateConstraints()` function with all checkers running. These are the most critical for catching parity issues where individual checkers pass but composition differs.
- **Adding New Constraints:** When a new constraint checker is added in the future, the developer must: (1) add a new scenario group to the JSON, (2) add a test method in Swift, (3) add a describe block in TypeScript. The consistency harness makes this process explicit.

### Project Structure Notes

After completion:
```
shared-test-scenarios/
└── constraint-scenarios.json             # NEW (master scenario file)

ios/WorkLifeBalanceTests/ConstraintEngine/
├── ConstraintConsistencyTests.swift      # NEW (Swift test harness)
├── BusinessDayCalculatorTests.swift
├── CooldownCheckerTests.swift
├── PairGroupResolverTests.swift
├── EventZoneCheckerTests.swift
├── SickDayPoolCheckerTests.swift
└── SpecialLeaveDurationCheckerTests.swift

functions/test/constraint-engine/
├── constraint-consistency.test.ts        # NEW (TypeScript test harness)
├── business-day-calculator.test.ts
├── cooldown-checker.test.ts
├── pair-group-resolver.test.ts
├── event-zone-checker.test.ts
├── sick-day-pool-checker.test.ts
└── special-leave-duration-checker.test.ts

scripts/
└── validate-constraint-consistency.sh    # NEW (CI script)
```

### References

- Architectural Decision: Both engines must produce identical results for the same inputs
- Architectural Decision: Shared test scenarios in JSON consumed by both XCTest and Jest
- Story 3-1: Client-Side Constraint Engine
- Story 3-2: Server-Side Constraint Validation
- Story 3-3 through 3-8: Individual checker implementations
- Story 3-11: Comprehensive unit tests (complementary to this story)

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
