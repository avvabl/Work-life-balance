# Story 3.1: Client-Side Constraint Engine

Status: ready-for-dev

## Story

As a developer,
I want a pure Swift constraint engine that orchestrates all constraint checks on the client,
so that employees receive instant advisory feedback in the UI before submitting a leave request.

## Acceptance Criteria (BDD)

### AC1: ConstraintEngine Evaluates All Checkers
**Given** a `ConstraintContext` containing user data, leave request details, pair group info, events, holidays, and system config
**When** `ConstraintEngine.evaluate(context:)` is called
**Then** it invokes all registered checkers (cooldown, business day max, sick day pool, pair group conflict, event yellow zone)
**And** returns a consolidated array of `ConstraintWarning` objects

### AC2: ConstraintWarning Model Structure
**Given** a constraint check produces a warning
**When** the warning is created
**Then** it contains `type` (enum: cooldown, businessDayMax, sickDayPool, pairGroupConflict, eventYellowZone), `message` (human-readable String), and `severity` (enum: green, yellow)
**And** the model conforms to `Codable` and `Equatable`

### AC3: ConstraintContext Provides All Required Input
**Given** the constraint engine needs to evaluate a leave request
**When** a `ConstraintContext` is constructed
**Then** it includes: the proposed leave request (type, startDate, endDate), the user's lastPtoEndDate, sickDaysUsed, sickDaysTotal, pairGroupId, pair group members' leave data, relevant events, holidays list, EOY break dates, and system config values (cooldownDays, maxBusinessDays, sickDaysPerYear, specialLeaveDurations)

### AC4: Pure Swift with No Firebase Dependencies
**Given** the client constraint engine module
**When** I inspect all imports across `ConstraintEngine/` files
**Then** no file imports Firebase, FirebaseAuth, FirebaseFirestore, or any Firebase SDK module
**And** all inputs are passed via `ConstraintContext` (no network calls within the engine)

### AC5: Empty Warnings Array When No Issues
**Given** a leave request that violates no constraints
**When** `ConstraintEngine.evaluate(context:)` is called
**Then** an empty `[ConstraintWarning]` array is returned
**And** this represents a "green" / clear status for the UI

### AC6: Multiple Warnings Aggregated
**Given** a leave request that triggers both a cooldown warning and a pair group conflict warning
**When** `ConstraintEngine.evaluate(context:)` is called
**Then** the returned array contains both warnings
**And** each warning has its own type, message, and severity

### AC7: Warnings Never Block Submission
**Given** any combination of constraint warnings returned by the engine
**When** the UI displays these warnings
**Then** the submit button remains enabled
**And** warnings are advisory-only (yellow severity, not red/blocking)

### AC8: Leave Type Routing
**Given** a leave request with leaveType "pto"
**When** `ConstraintEngine.evaluate(context:)` is called
**Then** cooldown check and business day max check are executed
**And** sick day pool check is NOT executed

**Given** a leave request with leaveType "sick"
**When** `ConstraintEngine.evaluate(context:)` is called
**Then** sick day pool check is executed
**And** cooldown check is NOT executed

**Given** any leave type
**When** `ConstraintEngine.evaluate(context:)` is called
**Then** pair group conflict check and event yellow zone check are always executed

## Tasks / Subtasks

- [ ] Task 1: Create ConstraintWarning model (AC: 2)
  - [ ] 1.1: Create `ios/WorkLifeBalance/Models/ConstraintWarning.swift`:
    ```swift
    import Foundation

    /// Severity of a constraint warning.
    enum ConstraintSeverity: String, Codable, Equatable {
        case green
        case yellow
    }

    /// Type of constraint that triggered the warning.
    enum ConstraintWarningType: String, Codable, Equatable {
        case cooldown
        case businessDayMax
        case sickDayPool
        case pairGroupConflict
        case eventYellowZone
    }

    /// Advisory warning produced by the constraint engine.
    struct ConstraintWarning: Codable, Equatable, Identifiable {
        let id: UUID
        let type: ConstraintWarningType
        let message: String
        let severity: ConstraintSeverity

        init(
            type: ConstraintWarningType,
            message: String,
            severity: ConstraintSeverity = .yellow
        ) {
            self.id = UUID()
            self.type = type
            self.message = message
            self.severity = severity
        }
    }
    ```

- [ ] Task 2: Create ConstraintContext model (AC: 3)
  - [ ] 2.1: Create `ios/WorkLifeBalance/Models/ConstraintContext.swift`:
    ```swift
    import Foundation

    /// All data needed by the constraint engine to evaluate a leave request.
    struct ConstraintContext {
        // Proposed leave request
        let leaveType: LeaveType
        let startDate: Date
        let endDate: Date

        // User state
        let lastPtoEndDate: Date?
        let sickDaysUsed: Int
        let sickDaysTotal: Int
        let pairGroupId: String?

        // Pair group data
        let pairGroupMemberLeaves: [PairMemberLeave]

        // Events within range
        let events: [EventData]

        // Calendar data
        let holidays: [Date]
        let eoyBreakStart: Date?
        let eoyBreakEnd: Date?

        // System config
        let ptoCooldownDays: Int
        let ptoMaxBusinessDays: Int
        let sickDaysPerYear: Int
        let specialLeaveDurations: SpecialLeaveDurations
    }

    /// Leave data for a pair group member.
    struct PairMemberLeave {
        let userId: String
        let displayName: String
        let startDate: Date
        let endDate: Date
        let status: LeaveStatus
    }

    /// Event data for yellow zone checking.
    struct EventData {
        let name: String
        let startDate: Date
        let endDate: Date
        let yellowZoneStart: Date
        let audienceType: AudienceType
        let audienceUserIds: [String]
    }

    enum AudienceType: String, Codable {
        case all
        case specific
    }

    /// Default durations for special leave types.
    struct SpecialLeaveDurations: Codable {
        let paternal: Int
        let maternal: Int
        let bereavement: Int
    }

    enum LeaveType: String, Codable {
        case pto
        case sick
        case paternal
        case maternal
        case bereavement
    }

    enum LeaveStatus: String, Codable {
        case pending
        case approved
        case sentBack
        case withdrawn
    }
    ```

- [ ] Task 3: Create ConstraintEngine main evaluator (AC: 1, 5, 6, 7, 8)
  - [ ] 3.1: Create `ios/WorkLifeBalance/ConstraintEngine/ConstraintEngine.swift`:
    ```swift
    import Foundation

    /// Protocol for individual constraint checkers.
    protocol ConstraintChecker {
        func check(context: ConstraintContext) -> [ConstraintWarning]
    }

    /// Main constraint engine that orchestrates all advisory checks.
    /// Pure Swift — no Firebase dependencies.
    struct ConstraintEngine {
        private let businessDayCalculator: BusinessDayCalculator
        private let cooldownChecker: CooldownChecker
        private let sickDayPoolChecker: SickDayPoolChecker
        private let pairGroupResolver: PairGroupResolver
        private let eventZoneChecker: EventZoneChecker

        init(
            businessDayCalculator: BusinessDayCalculator = BusinessDayCalculator(),
            cooldownChecker: CooldownChecker = CooldownChecker(),
            sickDayPoolChecker: SickDayPoolChecker = SickDayPoolChecker(),
            pairGroupResolver: PairGroupResolver = PairGroupResolver(),
            eventZoneChecker: EventZoneChecker = EventZoneChecker()
        ) {
            self.businessDayCalculator = businessDayCalculator
            self.cooldownChecker = cooldownChecker
            self.sickDayPoolChecker = sickDayPoolChecker
            self.pairGroupResolver = pairGroupResolver
            self.eventZoneChecker = eventZoneChecker
        }

        /// Evaluate all applicable constraints and return advisory warnings.
        func evaluate(context: ConstraintContext) -> [ConstraintWarning] {
            var warnings: [ConstraintWarning] = []

            // Business day count check (applies to PTO)
            if context.leaveType == .pto {
                let businessDays = businessDayCalculator.count(
                    from: context.startDate,
                    to: context.endDate,
                    holidays: context.holidays,
                    eoyBreakStart: context.eoyBreakStart,
                    eoyBreakEnd: context.eoyBreakEnd
                )
                if businessDays > context.ptoMaxBusinessDays {
                    warnings.append(ConstraintWarning(
                        type: .businessDayMax,
                        message: "Request is \(businessDays) business days, exceeding the \(context.ptoMaxBusinessDays)-day maximum."
                    ))
                }
            }

            // Type-specific checks
            switch context.leaveType {
            case .pto:
                warnings.append(contentsOf: cooldownChecker.check(context: context))
            case .sick:
                warnings.append(contentsOf: sickDayPoolChecker.check(context: context))
            case .paternal, .maternal, .bereavement:
                break // Special leave has no additional type-specific constraints here
            }

            // Universal checks (all leave types)
            warnings.append(contentsOf: pairGroupResolver.check(context: context))
            warnings.append(contentsOf: eventZoneChecker.check(context: context))

            return warnings
        }
    }
    ```

- [ ] Task 4: Create unit tests for ConstraintEngine (AC: 1, 5, 6, 8)
  - [ ] 4.1: Create `ios/WorkLifeBalanceTests/ConstraintEngine/ConstraintEngineTests.swift`:
    ```swift
    import XCTest
    @testable import WorkLifeBalance

    final class ConstraintEngineTests: XCTestCase {
        private var engine: ConstraintEngine!

        override func setUp() {
            super.setUp()
            engine = ConstraintEngine()
        }

        func testNoWarningsForCleanPTORequest() {
            let context = makeContext(
                leaveType: .pto,
                lastPtoEndDate: Calendar.current.date(
                    byAdding: .day, value: -90, to: Date()
                )
            )
            let warnings = engine.evaluate(context: context)
            XCTAssertTrue(warnings.isEmpty)
        }

        func testPTODoesNotTriggerSickDayCheck() {
            let context = makeContext(
                leaveType: .pto,
                sickDaysUsed: 15 // Over pool — should not trigger for PTO
            )
            let warnings = engine.evaluate(context: context)
            let sickWarnings = warnings.filter { $0.type == .sickDayPool }
            XCTAssertTrue(sickWarnings.isEmpty)
        }

        func testSickDoesNotTriggerCooldownCheck() {
            let context = makeContext(
                leaveType: .sick,
                lastPtoEndDate: Date() // Would trigger cooldown if PTO
            )
            let warnings = engine.evaluate(context: context)
            let cooldownWarnings = warnings.filter { $0.type == .cooldown }
            XCTAssertTrue(cooldownWarnings.isEmpty)
        }

        func testMultipleWarningsAggregated() {
            // Context that triggers cooldown + pair group conflict
            let context = makeContext(
                leaveType: .pto,
                lastPtoEndDate: Date(), // within cooldown
                pairGroupMemberLeaves: [
                    PairMemberLeave(
                        userId: "peer1",
                        displayName: "Jane Doe",
                        startDate: Date(),
                        endDate: Calendar.current.date(
                            byAdding: .day, value: 5, to: Date()
                        )!,
                        status: .approved
                    )
                ]
            )
            let warnings = engine.evaluate(context: context)
            XCTAssertTrue(warnings.count >= 2)
        }

        // MARK: - Helpers

        private func makeContext(
            leaveType: LeaveType = .pto,
            lastPtoEndDate: Date? = nil,
            sickDaysUsed: Int = 0,
            pairGroupMemberLeaves: [PairMemberLeave] = []
        ) -> ConstraintContext {
            ConstraintContext(
                leaveType: leaveType,
                startDate: Calendar.current.date(
                    byAdding: .day, value: 30, to: Date()
                )!,
                endDate: Calendar.current.date(
                    byAdding: .day, value: 33, to: Date()
                )!,
                lastPtoEndDate: lastPtoEndDate,
                sickDaysUsed: sickDaysUsed,
                sickDaysTotal: 10,
                pairGroupId: pairGroupMemberLeaves.isEmpty ? nil : "group1",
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

- [ ] Task 5: Verify pure Swift compliance (AC: 4)
  - [ ] 5.1: Run a grep across all files in `ios/WorkLifeBalance/ConstraintEngine/` to confirm zero Firebase imports
  - [ ] 5.2: Ensure all checkers receive data only via `ConstraintContext`, not through any service calls

## Dev Notes

- **Pure Swift Enforcement:** The entire `ConstraintEngine/` directory must have zero Firebase imports. The ViewModel layer is responsible for fetching Firestore data and assembling the `ConstraintContext` before passing it to the engine. This separation enables unit testing without Firebase mocks and ensures the engine can be tested with shared JSON scenarios.
- **Checker Protocol:** Each individual checker (CooldownChecker, SickDayPoolChecker, etc.) conforms to `ConstraintChecker` protocol. This allows easy extension and testing of individual checkers in isolation.
- **Advisory Only:** All warnings use `.yellow` severity. There is no `.red` or blocking severity. The UI must never disable the submit button based on constraint results.
- **Shared Test Scenarios:** The file `shared-test-scenarios/constraint-scenarios.json` contains test cases consumed by both XCTest (Swift) and Jest (TypeScript). Individual checker tests should load and validate against these scenarios to guarantee parity between client and server engines.
- **Thread Safety:** `ConstraintEngine` is a value type (struct) with no mutable state, making it inherently thread-safe. Checkers should also be structs or otherwise thread-safe.
- **Dependencies Between Stories:** This story defines the orchestrator. Stories 3-3 through 3-6 implement the individual checkers. Stub implementations of each checker (returning empty arrays) should be created in this story so the engine compiles, then replaced with real logic in subsequent stories.

### Project Structure Notes

After completion, new files:

```
ios/WorkLifeBalance/
├── Models/
│   ├── ConstraintWarning.swift          (NEW)
│   └── ConstraintContext.swift          (NEW)
├── ConstraintEngine/
│   └── ConstraintEngine.swift           (NEW)

ios/WorkLifeBalanceTests/
├── ConstraintEngine/
│   └── ConstraintEngineTests.swift      (NEW)
```

### References

- Epic 3 architecture: dual engine pattern (client advisory + server authoritative)
- Coding standards: Swift PascalCase types, camelCase properties, 4-space indent, 120 char lines
- FR34-FR44: Functional requirements for constraint engine

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
