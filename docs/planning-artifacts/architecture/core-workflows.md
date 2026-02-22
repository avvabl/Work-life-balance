## Core Workflows

These are the key business processes that flow through the system. Each workflow defines the exact sequence of operations so any AI agent implementing them produces consistent behavior.

### Workflow 1: Leave Request Submission

```
Employee opens app
    │
    ├─► Dashboard loads → getConstraintContext() called
    │   └─► Cached payload: leave history, pair group, events, holidays, cooldown state, sick pool
    │
    ├─► Employee taps "Request Leave"
    │   └─► Select leave type (PTO | Sick | Paternal | Maternal | Bereavement)
    │
    ├─► Smart Date Picker renders
    │   ├─► Client Constraint Engine colors dates using cached context
    │   │   ├── Green: no warnings
    │   │   ├── Yellow: advisory warning (event zone, pair overlap)
    │   │   └── Red: strong advisory (cooldown active, pool exhausted)
    │   │
    │   ├─► Employee selects date range
    │   └─► Live constraint panel updates:
    │       ├── Business day count
    │       ├── Pair group conflicts (if any)
    │       ├── Event zone warnings (if any)
    │       ├── Cooldown status
    │       └── Sick day pool remaining (if sick leave)
    │
    ├─► Employee taps Submit (NEVER blocked — advisory only)
    │
    ├─► submitLeaveRequest() Callable Function:
    │   ├── 1. Verify auth token + custom claims
    │   ├── 2. Validate input (dates, leave type, required fields)
    │   ├── 3. Run server constraint engine (authoritative)
    │   ├── 4. Compare server warnings to client-sent warnings
    │   │   └── If different → return updated warnings for client display
    │   ├── 5. Determine auto-approve eligibility:
    │   │   ├── Sick days within pool → auto-approve
    │   │   ├── Special leave within default duration → auto-approve
    │   │   └── All others → status: pending
    │   ├── 6. Write leaveRequest document to Firestore
    │   ├── 7. Update user document (sickDaysUsed, lastPtoEndDate if auto-approved)
    │   ├── 8. Create notification for assigned admin (if pending)
    │   └── 9. Return success + requestId + canonical warnings
    │
    └─► Client updates UI → request appears in "My Requests"
```

### Workflow 2: Admin Approval

```
Admin opens app
    │
    ├─► Dashboard loads → pending request count badge
    │
    ├─► Admin taps approval queue
    │   └─► Firestore query: leaveRequests where status == "pending"
    │       AND employeeId in assignedTeamMemberIds
    │       ORDER BY submittedAt ASC
    │
    ├─► For each request, display:
    │   ├── Employee name, dates, leave type, business days
    │   ├── Constraint warnings (color-coded badges)
    │   ├── Pair group conflict details (if any)
    │   └── Submission timestamp
    │
    ├─► Admin selects action:
    │
    ├─► [Approve]
    │   └─► approveLeaveRequest() Callable Function:
    │       ├── 1. Verify auth + admin role + assigned to employee
    │       ├── 2. Update request status → "approved"
    │       ├── 3. Update user document (lastPtoEndDate for PTO)
    │       ├── 4. Create notification for employee ("Your request was approved")
    │       └── 5. Return success
    │
    ├─► [Send Back]
    │   └─► Admin enters context message
    │   └─► sendBackLeaveRequest() Callable Function:
    │       ├── 1. Verify auth + admin role + assigned to employee
    │       ├── 2. Update request status → "sentBack", save reviewNote
    │       ├── 3. Create notification for employee ("Your request was sent back: {note}")
    │       └── 4. Return success
    │
    └─► [Edit]
        └─► (See Workflow 3)
```

### Workflow 3: Request Editing

```
Admin/Super Admin selects "Edit" on a request
    │
    ├─► Editable fields:
    │   ├── Leave type (e.g., sick → PTO)
    │   ├── Date range
    │   ├── Paid/unpaid status
    │   └── (Super Admin only: can edit approved requests)
    │
    ├─► Admin makes changes → constraint panel re-evaluates live
    │
    ├─► Admin taps Save
    │   └─► editLeaveRequest() Callable Function:
    │       ├── 1. Verify auth + role permissions
    │       │   ├── Admin: can edit pending/sentBack for assigned team
    │       │   └── Super Admin: can edit ANY request in ANY status
    │       ├── 2. Validate new values
    │       ├── 3. Re-run server constraint engine on new values
    │       ├── 4. Update leaveRequest document
    │       ├── 5. Append to editHistory array
    │       ├── 6. Recalculate affected user fields (sick pool, cooldown)
    │       ├── 7. Create notification for employee ("Your request was modified by {adminName}")
    │       └── 8. Return success + updated warnings
    │
    └─► Admin can then Approve or Send Back the edited request
```

### Workflow 4: Constraint Evaluation (Dual Execution)

```
CLIENT-SIDE (Swift — advisory UX):
    │
    ├─► Input: selected dates + cached constraint context
    ├─► Evaluate in order:
    │   ├── 1. Business day calculation (exclude weekends, holidays, EOY)
    │   ├── 2. PTO cooldown check (60 days from lastPtoEndDate)
    │   ├── 3. PTO max days check (≤10 business days)
    │   ├── 4. Sick day pool check (remaining vs requested)
    │   ├── 5. Special leave duration check (within default or extension)
    │   ├── 6. Pair group overlap check (any pair member with overlapping leave)
    │   └── 7. Event yellow zone check (dates within event + 1 week prior)
    │
    └─► Output: array of ConstraintWarning { type, message, severity }
        └─► Displayed immediately in date picker + constraint panel

SERVER-SIDE (TypeScript — authoritative):
    │
    ├─► Same 7 evaluations, same order
    ├─► Uses LIVE Firestore data (not cached)
    ├─► If results differ from client-sent warnings:
    │   └── Return updated warnings → client shows "Warnings updated" before confirming
    │
    └─► Output: canonical warning set stored on leaveRequest document
```

### Workflow 5: Super Admin System Configuration

```
Super Admin opens Settings
    │
    ├─► Holiday Management
    │   ├── View pre-loaded US Federal holidays for current year
    │   ├── Add custom holidays → addHoliday() → writes to holidays collection
    │   ├── Remove holidays → removeHoliday() → deletes from holidays collection
    │   └── Changes take effect immediately for all constraint calculations
    │
    ├─► EOY Break Configuration
    │   ├── View current EOY break dates (default: last 2 weeks December)
    │   ├── Adjust start/end dates → updateEoyBreak() → updates systemConfig
    │   └── Affects business day calculations immediately
    │
    ├─► Event Management
    │   ├── Create event → name, dates, audience (all / specific users)
    │   ├── Yellow zone auto-calculated: event start - 7 days through event end
    │   ├── Edit/delete events → updateEvent() / deleteEvent()
    │   └── Targeted users see yellow zone in their date picker
    │
    ├─► Pair Group Management
    │   ├── Create pair group (2-3 members) → createPairGroup()
    │   ├── Edit membership → updatePairGroup()
    │   ├── Delete group → deletePairGroup()
    │   └── Changes affect constraint evaluation immediately
    │
    ├─► User Management
    │   ├── Create user account (email, name, role, pair group, admin assignment)
    │   │   └── createUser() → Firebase Auth create + Firestore user doc + Custom Claims
    │   ├── Edit user (role, assignments) → updateUser()
    │   ├── Deactivate user → deactivateUser() (soft delete, isActive: false)
    │   └── Enforce minimum 2 Super Admins on any role change/deactivation
    │
    └─► Special Leave Duration Configuration
        ├── Set default days for Paternal, Maternal, Bereavement
        └── updateSpecialLeaveDurations() → updates systemConfig
```

### Workflow 6: Year Boundary Handling

```
January 1 (scheduled Cloud Function or on first request of new year):
    │
    ├─► Reset sick day pools
    │   └─► For all active users: sickDaysUsed → 0
    │
    ├─► Cooldowns carry over
    │   └─► lastPtoEndDate unchanged — 60-day cooldown spans year boundary
    │
    ├─► Active leave spans uninterrupted
    │   └─► Leave requests crossing Dec 31 → Jan 1 are NOT split or modified
    │
    └─► Pre-load new year's US Federal holidays
        └─► Super Admin notified to review/confirm holiday calendar
```
