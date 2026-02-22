## High-Level Architecture

### System Overview

```
┌─────────────────────────────────────────────────────┐
│                   CLIENT LAYER                       │
│                                                      │
│  ┌─────────────┐  ┌─────────────┐                   │
│  │  iOS App    │  │  iPadOS App │  (Shared SwiftUI  │
│  │  (iPhone)   │  │  (iPad)     │   codebase)       │
│  └──────┬──────┘  └──────┬──────┘                   │
│         │                │                           │
│  ┌──────┴────────────────┴──────┐                   │
│  │      SwiftUI + MVVM          │                   │
│  │  ┌─────────────────────────┐ │                   │
│  │  │  Constraint Engine      │ │  (Pure Swift)     │
│  │  │  (Advisory/Client-side) │ │                   │
│  │  └─────────────────────────┘ │                   │
│  │  ┌─────────────────────────┐ │                   │
│  │  │  Service Layer          │ │  (Repository      │
│  │  │  (Firebase SDK calls)   │ │   pattern)        │
│  │  └────────────┬────────────┘ │                   │
│  └───────────────┼──────────────┘                   │
└──────────────────┼──────────────────────────────────┘
                   │
                   │ Firebase SDK (Callable Functions + Firestore SDK)
                   │
┌──────────────────┼──────────────────────────────────┐
│                  FIREBASE LAYER                      │
│                   │                                  │
│  ┌────────────────┼────────────────────┐            │
│  │        Firebase Auth                │            │
│  │  (Google SSO + Custom Claims/RBAC)  │            │
│  └────────────────┬────────────────────┘            │
│                   │                                  │
│  ┌────────────────┼────────────────────┐            │
│  │     Cloud Functions (2nd gen)       │            │
│  │  ┌──────────────────────────────┐   │            │
│  │  │  Constraint Engine           │   │            │
│  │  │  (Authoritative/Server-side) │   │            │
│  │  └──────────────────────────────┘   │            │
│  │  ┌──────────────────────────────┐   │            │
│  │  │  Business Logic              │   │            │
│  │  │  (Request lifecycle, RBAC,   │   │            │
│  │  │   notifications, editing)    │   │            │
│  │  └──────────────────────────────┘   │            │
│  └────────────────┬────────────────────┘            │
│                   │                                  │
│  ┌────────────────┼────────────────────┐            │
│  │        Cloud Firestore              │            │
│  │  ┌────────┐ ┌────────────┐          │            │
│  │  │ users  │ │leaveRequests│         │            │
│  │  ├────────┤ ├────────────┤          │            │
│  │  │ events │ │ holidays   │          │            │
│  │  ├────────┤ ├────────────┤          │            │
│  │  │pairGroups│ │systemConfig│        │            │
│  │  └────────┘ └────────────┘          │            │
│  │  + Security Rules (RBAC safety net) │            │
│  └─────────────────────────────────────┘            │
│                                                      │
│  ┌─────────────────────────────────────┐            │
│  │        Firebase Hosting             │            │
│  │  (Future: web admin, static assets) │            │
│  └─────────────────────────────────────┘            │
│                                                      │
│  ┌─────────────────────────────────────┐            │
│  │        Firebase Crashlytics         │            │
│  │  (Client crash reporting)           │            │
│  └─────────────────────────────────────┘            │
└──────────────────────────────────────────────────────┘
```

### Data Flow — Leave Request Submission

```
1. User selects dates in Smart Date Picker
2. Client Constraint Engine evaluates locally → instant color-coded feedback
3. User taps Submit
4. Service Layer calls submitLeaveRequest (Callable Function)
5. Cloud Function:
   a. Verifies Firebase Auth token + Custom Claims (role check)
   b. Server Constraint Engine evaluates authoritatively
   c. If warnings differ from client → return updated warnings
   d. Write LeaveRequest document to Firestore (status: pending)
   e. Return success + canonical constraint warnings
6. Client receives response → updates UI
7. Firestore listener on Admin's device → pending request appears in queue
```

### Data Flow — Constraint Context Loading

```
1. App comes to foreground (or after any submission/modification)
2. Service Layer calls getConstraintContext (Callable Function)
3. Cloud Function:
   a. Verify auth + role
   b. Gather: user's leave history, team leave, pair group members,
      events (targeted), holidays, EOY break, cooldown state, sick day pool
   c. Return single payload
4. Client caches payload in memory
5. Client Constraint Engine uses cached data for all local evaluations
```
