# Story 3.2: Server-Side Constraint Validation

Status: ready-for-dev

## Story

As a system,
I want an authoritative server-side constraint engine in Cloud Functions that validates leave requests at submission time,
so that constraint warnings are reliably computed from fresh Firestore data regardless of client state.

## Acceptance Criteria (BDD)

### AC1: Server Constraint Engine Mirrors Client Logic
**Given** the client-side `ConstraintEngine.swift` exists (Story 3-1)
**When** I inspect `constraint-engine.ts`
**Then** it implements the same evaluation logic: cooldown check for PTO, sick day pool for sick leave, and pair group conflict + event yellow zone for all leave types
**And** produces structurally identical `ConstraintWarning` objects (type, message, severity)

### AC2: Callable Cloud Function Endpoint
**Given** a leave request is being submitted
**When** the client calls the `validateConstraints` Cloud Function
**Then** the function accepts `{ leaveType, startDate, endDate, userId }` as input
**And** fetches all required context data from Firestore (user doc, pair group, events, holidays, system config)
**And** returns `{ warnings: ConstraintWarning[] }`

### AC3: Fresh Data Fetch from Firestore
**Given** the server constraint engine is invoked
**When** it builds the constraint context
**Then** it fetches the user's current `sickDaysUsed`, `lastPtoEndDate`, and `pairGroupId` from `users/{userId}`
**And** fetches pair group member leave data from `leaveRequests` collection
**And** fetches active events from `events` collection
**And** fetches holidays from `holidays` collection
**And** fetches system config from `systemConfig/global`

### AC4: Auth Verification Required
**Given** a request to the `validateConstraints` function
**When** the request does not include a valid Firebase Auth token
**Then** the function returns an `unauthenticated` error
**And** no constraint evaluation is performed

### AC5: Constraint Warnings Stored on Leave Request
**Given** the server engine produces warnings during submission validation
**When** the leave request document is created or updated in Firestore
**Then** the `constraintWarnings` field is populated with the warnings array
**And** each warning includes `type`, `message`, and `severity`

### AC6: Submission Timestamp Recorded
**Given** a leave request passes through server validation
**When** the leave request document is written to Firestore
**Then** a `submittedAt` field is set using `admin.firestore.FieldValue.serverTimestamp()`
**And** this timestamp is used for conflict resolution ordering

### AC7: Identical Results for Same Inputs
**Given** the shared test scenarios file `constraint-scenarios.json`
**When** the same scenario inputs are evaluated by both client (Swift) and server (TypeScript) engines
**Then** both produce the same number of warnings with matching types and severities

### AC8: Year Boundary Handling
**Given** a leave request that spans December 31 into January
**When** the server engine evaluates the request
**Then** sick day pool uses current year's allocation
**And** EOY break exclusion is applied correctly to business day count
**And** the system handles the year transition without errors

## Tasks / Subtasks

- [ ] Task 1: Create ConstraintWarning type for server (AC: 1)
  - [ ] 1.1: Create `functions/src/constraint-engine/types.ts`:
    ```typescript
    export type ConstraintSeverity = 'green' | 'yellow';

    export type ConstraintWarningType =
      | 'cooldown'
      | 'businessDayMax'
      | 'sickDayPool'
      | 'pairGroupConflict'
      | 'eventYellowZone';

    export interface ConstraintWarning {
      type: ConstraintWarningType;
      message: string;
      severity: ConstraintSeverity;
    }

    export type LeaveType =
      | 'pto'
      | 'sick'
      | 'paternal'
      | 'maternal'
      | 'bereavement';

    export type LeaveStatus =
      | 'pending'
      | 'approved'
      | 'sentBack'
      | 'withdrawn';

    export interface ConstraintContext {
      leaveType: LeaveType;
      startDate: Date;
      endDate: Date;
      lastPtoEndDate: Date | null;
      sickDaysUsed: number;
      sickDaysTotal: number;
      pairGroupId: string | null;
      pairGroupMemberLeaves: PairMemberLeave[];
      events: EventData[];
      holidays: Date[];
      eoyBreakStart: Date | null;
      eoyBreakEnd: Date | null;
      ptoCooldownDays: number;
      ptoMaxBusinessDays: number;
      sickDaysPerYear: number;
      specialLeaveDurations: SpecialLeaveDurations;
    }

    export interface PairMemberLeave {
      userId: string;
      displayName: string;
      startDate: Date;
      endDate: Date;
      status: LeaveStatus;
    }

    export interface EventData {
      name: string;
      startDate: Date;
      endDate: Date;
      yellowZoneStart: Date;
      audienceType: 'all' | 'specific';
      audienceUserIds: string[];
    }

    export interface SpecialLeaveDurations {
      paternal: number;
      maternal: number;
      bereavement: number;
    }
    ```

- [ ] Task 2: Create server-side constraint engine evaluator (AC: 1, 7)
  - [ ] 2.1: Create `functions/src/constraint-engine/constraint-engine.ts`:
    ```typescript
    import { ConstraintContext, ConstraintWarning } from './types';
    import { checkCooldown } from './cooldown-checker';
    import { checkBusinessDayMax } from './business-day-calculator';
    import { checkSickDayPool } from './sick-day-pool-checker';
    import { checkPairGroupConflict } from './pair-group-resolver';
    import { checkEventYellowZone } from './event-zone-checker';

    export function evaluateConstraints(
      context: ConstraintContext
    ): ConstraintWarning[] {
      const warnings: ConstraintWarning[] = [];

      // Business day max check (PTO only)
      if (context.leaveType === 'pto') {
        warnings.push(...checkBusinessDayMax(context));
      }

      // Type-specific checks
      switch (context.leaveType) {
        case 'pto':
          warnings.push(...checkCooldown(context));
          break;
        case 'sick':
          warnings.push(...checkSickDayPool(context));
          break;
        default:
          break;
      }

      // Universal checks
      warnings.push(...checkPairGroupConflict(context));
      warnings.push(...checkEventYellowZone(context));

      return warnings;
    }
    ```

- [ ] Task 3: Create Firestore context builder (AC: 3, 8)
  - [ ] 3.1: Create `functions/src/constraint-engine/context-builder.ts`:
    ```typescript
    import * as admin from 'firebase-admin';
    import { functions } from '../firebase-init';
    import { ConstraintContext, LeaveType } from './types';

    const db = admin.firestore();

    export async function buildConstraintContext(
      userId: string,
      leaveType: LeaveType,
      startDate: Date,
      endDate: Date
    ): Promise<ConstraintContext> {
      // Fetch all required data in parallel
      const [userDoc, configDoc, holidaysSnap, eventsSnap] =
        await Promise.all([
          db.collection('users').doc(userId).get(),
          db.collection('systemConfig').doc('global').get(),
          db.collection('holidays').get(),
          db.collection('events').get(),
        ]);

      const userData = userDoc.data();
      const config = configDoc.data();

      if (!userData || !config) {
        throw new functions.https.HttpsError(
          'not-found',
          'User or system config not found'
        );
      }

      // Fetch pair group member leaves if user is in a pair group
      let pairGroupMemberLeaves: ConstraintContext['pairGroupMemberLeaves'] = [];
      if (userData.pairGroupId) {
        const pairGroupDoc = await db
          .collection('pairGroups')
          .doc(userData.pairGroupId)
          .get();
        const pairGroup = pairGroupDoc.data();

        if (pairGroup) {
          const memberIds = pairGroup.memberIds.filter(
            (id: string) => id !== userId
          );
          if (memberIds.length > 0) {
            const leavesSnap = await db
              .collection('leaveRequests')
              .where('userId', 'in', memberIds)
              .where('status', 'in', ['pending', 'approved'])
              .get();

            pairGroupMemberLeaves = leavesSnap.docs.map((doc) => {
              const data = doc.data();
              return {
                userId: data.userId,
                displayName: data.displayName ?? 'Unknown',
                startDate: data.startDate.toDate(),
                endDate: data.endDate.toDate(),
                status: data.status,
              };
            });
          }
        }
      }

      const holidays = holidaysSnap.docs.map(
        (doc) => doc.data().date.toDate()
      );

      const events = eventsSnap.docs.map((doc) => {
        const data = doc.data();
        return {
          name: data.name,
          startDate: data.startDate.toDate(),
          endDate: data.endDate.toDate(),
          yellowZoneStart: data.yellowZoneStart.toDate(),
          audienceType: data.audienceType,
          audienceUserIds: data.audienceUserIds ?? [],
        };
      });

      return {
        leaveType,
        startDate,
        endDate,
        lastPtoEndDate: userData.lastPtoEndDate?.toDate() ?? null,
        sickDaysUsed: userData.sickDaysUsed ?? 0,
        sickDaysTotal: userData.sickDaysTotal ?? config.sickDaysPerYear ?? 10,
        pairGroupId: userData.pairGroupId ?? null,
        pairGroupMemberLeaves,
        events,
        holidays,
        eoyBreakStart: config.eoyBreakStart?.toDate() ?? null,
        eoyBreakEnd: config.eoyBreakEnd?.toDate() ?? null,
        ptoCooldownDays: config.ptoCooldownDays ?? 60,
        ptoMaxBusinessDays: config.ptoMaxBusinessDays ?? 10,
        sickDaysPerYear: config.sickDaysPerYear ?? 10,
        specialLeaveDurations: config.specialLeaveDurations ?? {
          paternal: 10,
          maternal: 60,
          bereavement: 5,
        },
      };
    }
    ```

- [ ] Task 4: Create validateConstraints callable function (AC: 2, 4, 5, 6)
  - [ ] 4.1: Create `functions/src/constraint-engine/validate-constraints.ts`:
    ```typescript
    import * as functions from 'firebase-functions';
    import { evaluateConstraints } from './constraint-engine';
    import { buildConstraintContext } from './context-builder';
    import { LeaveType } from './types';

    export const validateConstraints = functions.https.onCall(
      async (data, context) => {
        // Auth verification
        if (!context.auth) {
          throw new functions.https.HttpsError(
            'unauthenticated',
            'Authentication required'
          );
        }

        const { leaveType, startDate, endDate } = data as {
          leaveType: LeaveType;
          startDate: string;
          endDate: string;
        };

        if (!leaveType || !startDate || !endDate) {
          throw new functions.https.HttpsError(
            'invalid-argument',
            'leaveType, startDate, and endDate are required'
          );
        }

        const userId = context.auth.uid;
        const start = new Date(startDate);
        const end = new Date(endDate);

        const constraintContext = await buildConstraintContext(
          userId,
          leaveType,
          start,
          end
        );

        const warnings = evaluateConstraints(constraintContext);

        functions.logger.info(
          `Constraint validation for ${userId}: ${warnings.length} warnings`,
          { leaveType, startDate, endDate, warningCount: warnings.length }
        );

        return { warnings };
      }
    );
    ```

- [ ] Task 5: Register the callable function in index (AC: 2)
  - [ ] 5.1: Edit `functions/src/index.ts` to export the new function:
    ```typescript
    export { validateConstraints } from './constraint-engine/validate-constraints';
    ```

- [ ] Task 6: Create server-side unit tests (AC: 1, 4, 7)
  - [ ] 6.1: Create `functions/test/constraint-engine/constraint-engine.test.ts`:
    ```typescript
    import { evaluateConstraints } from '../../src/constraint-engine/constraint-engine';
    import { ConstraintContext } from '../../src/constraint-engine/types';

    describe('evaluateConstraints', () => {
      const baseContext: ConstraintContext = {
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
          paternal: 10,
          maternal: 60,
          bereavement: 5,
        },
      };

      it('should return empty warnings for clean PTO request', () => {
        const warnings = evaluateConstraints(baseContext);
        expect(warnings).toEqual([]);
      });

      it('should not run sick day check for PTO', () => {
        const context: ConstraintContext = {
          ...baseContext,
          leaveType: 'pto',
          sickDaysUsed: 20,
        };
        const warnings = evaluateConstraints(context);
        const sickWarnings = warnings.filter(
          (w) => w.type === 'sickDayPool'
        );
        expect(sickWarnings).toHaveLength(0);
      });

      it('should not run cooldown check for sick leave', () => {
        const context: ConstraintContext = {
          ...baseContext,
          leaveType: 'sick',
          lastPtoEndDate: new Date(),
        };
        const warnings = evaluateConstraints(context);
        const cooldownWarnings = warnings.filter(
          (w) => w.type === 'cooldown'
        );
        expect(cooldownWarnings).toHaveLength(0);
      });
    });
    ```

- [ ] Task 7: Create shared test scenario loader (AC: 7)
  - [ ] 7.1: Create `shared-test-scenarios/constraint-scenarios.json` with initial scenarios:
    ```json
    {
      "scenarios": [
        {
          "name": "clean_pto_no_warnings",
          "input": {
            "leaveType": "pto",
            "startDate": "2026-06-01",
            "endDate": "2026-06-05",
            "lastPtoEndDate": null,
            "sickDaysUsed": 0,
            "pairGroupId": null,
            "pairGroupMemberLeaves": [],
            "events": [],
            "holidays": []
          },
          "expectedWarnings": []
        }
      ]
    }
    ```
  - [ ] 7.2: Create Jest helper `functions/test/constraint-engine/scenario-loader.ts` to parse the shared JSON
  - [ ] 7.3: Create XCTest helper to parse the shared JSON in Swift tests

## Dev Notes

- **Authoritative Engine:** The server engine is the source of truth. Even if the client shows no warnings, the server independently re-evaluates using fresh Firestore data. This prevents stale-data issues where, for example, a pair group member submits leave between the client check and server submission.
- **Parallel Firestore Fetches:** The context builder uses `Promise.all` to fetch user, config, holidays, and events concurrently. The pair group member leaves query is sequential because it depends on the user's `pairGroupId` field.
- **Firestore `in` Query Limit:** Firestore `in` queries support up to 30 values. Pair groups are small (typically 2-4 members), so this is not a concern. If pair groups grow beyond 30, the query must be batched.
- **Server Timestamp:** Use `admin.firestore.FieldValue.serverTimestamp()` for the `submittedAt` field to ensure consistent ordering for conflict resolution, regardless of client clock drift.
- **Logging:** Use `functions.logger` (not `console.log`) per coding standards. Log the number of warnings and context metadata for debugging.
- **No `any` Types:** All parameters and return types must be explicitly typed. Use the interfaces from `types.ts`.
- **Stub Checkers:** Like the client engine (Story 3-1), create stub checker functions that return empty arrays. These are replaced with real logic in Stories 3-3 through 3-6.

### Project Structure Notes

After completion, new files:

```
functions/src/
├── constraint-engine/
│   ├── types.ts                       (NEW)
│   ├── constraint-engine.ts           (NEW)
│   ├── context-builder.ts             (NEW)
│   ├── validate-constraints.ts        (NEW)
│   ├── business-day-calculator.ts     (NEW - stub)
│   ├── cooldown-checker.ts            (NEW - stub)
│   ├── pair-group-resolver.ts         (NEW - stub)
│   ├── event-zone-checker.ts          (NEW - stub)
│   └── sick-day-pool-checker.ts       (NEW - stub)
├── index.ts                           (MODIFIED)

functions/test/
├── constraint-engine/
│   ├── constraint-engine.test.ts      (NEW)
│   └── scenario-loader.ts            (NEW)

shared-test-scenarios/
└── constraint-scenarios.json          (NEW)
```

### References

- [Firebase Callable Functions](https://firebase.google.com/docs/functions/callable)
- [Firebase Admin SDK - Firestore](https://firebase.google.com/docs/firestore/manage-data/add-data)
- FR43: Submission timestamps for conflict resolution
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
