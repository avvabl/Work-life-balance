# Project Context Analysis

## Requirements Overview

**Functional Requirements:**
52 FRs across 8 domains:

| Domain | FRs | Architectural Weight |
|--------|-----|---------------------|
| Authentication & Session (FR1–3) | 3 | Low — Google SSO, standard session management |
| Leave Submission (FR4–13) | 10 | High — smart date picker, constraint-aware UX, multiple leave types with different rules |
| Employee Dashboard (FR14–18) | 5 | Medium — real-time eligibility, balances, cooldown timer, request status tracking |
| Calendar & Visibility (FR19–23) | 5 | Medium — team calendar with leave overlay, pair highlights, event yellow zones, role-scoped visibility |
| Approval Workflow (FR24–29) | 6 | Medium — queue with constraint status, approve/send-back, on-behalf submission, admin→super admin escalation |
| Request Editing (FR30–33) | 4 | High — any-time editing by admins/super admins, type changes, retroactive modifications, change notifications |
| Constraint Engine (FR34–44) | 11 | Critical — business day math, cooldown enforcement, sick day pool, pair group warnings, event yellow zones, year boundaries |
| System Configuration (FR45–52) | 8 | Medium — holiday/event/pair group/user management, enforced minimums |

**Non-Functional Requirements:**
12 NFRs across 3 categories:

- **Performance (NFR1–5):** Constraint calculations <200ms, queue/calendar <1s, dashboard <500ms, submission <1s
- **Security (NFR6–9):** HTTPS, Keychain token storage, server-side RBAC, session expiry
- **Reliability (NFR10–12):** Business-hours availability, durable persistence before confirmation, graceful error states

**Scale & Complexity:**

- Primary domain: Native mobile (iOS/iPadOS) + Backend API
- Complexity level: Medium
- Estimated architectural modules: ~12–15 discrete modules. The constraint engine alone decomposes into 4+ independently testable modules (business day calculator, cooldown tracker, pair group resolver, event zone calculator). Request lifecycle similarly decomposes into state machine, mutation layer, and notification triggers.

## Technical Constraints & Dependencies

- **Platform lock-in:** SwiftUI shared codebase targeting iOS + iPadOS. macOS deferred to Phase 2 but architecture should not preclude it
- **Google SSO dependency:** Requires Google Sign-In SDK, ASWebAuthenticationSession, Keychain storage
- **Server-side authority:** RBAC and constraint engine must be server-authoritative — client can run advisory checks for UX speed, but server is source of truth
- **Small-scale deployment:** Internal team tool, not public SaaS. User count is small (tens, not thousands). This simplifies infrastructure decisions significantly
- **No offline MVP:** Network required for all operations. No local-first or sync architecture needed yet
- **No push notifications MVP:** Internal notification model needed, but no APNs infrastructure in Phase 1
- **Distribution TBD:** App Store, Apple Business Manager, or TestFlight — affects signing and provisioning but not core architecture
- **Information density on mobile:** The smart date picker and calendar must render multiple overlapping data layers (availability, pair conflicts, event zones, holidays, EOY break, cooldown) on compact iPhone screens. This drives architectural decisions about data pre-fetching strategy (per-month vs. full-range), constraint calculation granularity, and whether the calendar view and date picker share a data pipeline or require separate optimized queries.
- **Backend complexity vs. scale tension:** The constraint engine and RBAC requirements push beyond trivial CRUD, but user scale is tiny (tens of users). Technology selection must balance build-speed (BaaS platforms) against logic complexity (custom backend with full control over business rule implementation).
- **Single constraint-context API pattern:** Client pre-fetches all constraint data (team leave, events, holidays, cooldowns, pair groups) in one payload on app launch, enabling local constraint evaluation without per-interaction API calls. Refreshed on app foreground and after any submission/modification.

## Cross-Cutting Concerns Identified

- **Business day calculation:** Shared logic across constraint engine, date picker, display formatting. Must account for weekends, federal holidays, custom holidays, and EOY break. Single source of truth required
- **Role-based access control:** Permeates every API endpoint and UI surface. Three roles with distinct permissions. Server-enforced, client-reflected
- **Request lifecycle:** Create → Pending → Approved/Sent-back → Editable/Cancellable. Spans all three roles with different capabilities at each state. The "edit at any time" model makes this more of a living document than a linear pipeline
- **Constraint dual-execution (deliberate architectural choice):** Client runs constraints locally for responsive UX (date picker coloring, live panel). Server runs constraints authoritatively at submission time and returns the canonical warning set. If server results differ from what the client displayed, the app shows updated warnings before final confirmation. Since the system is advisory-only (never blocks), divergence between client and server is a UX quality issue, not a functional failure. Two implementations of business rules (Swift client + server) are mitigated by: (a) advisory-only model making divergence non-blocking, (b) constraint rules changing infrequently for an internal tool, (c) comprehensive shared test cases validating both implementations against the same scenarios.
- **Change notification model:** Employees notified on every modification (approval, send-back, edit, withdrawal). Even without push, the app needs an internal notification/activity feed
- **Temporal state management:** Year boundaries are a data integrity concern, not just calendar logic. Constraint calculations that span December 31 → January 1 must evaluate against two different pool states (pre-reset and post-reset) within a single operation. Cooldowns active across year-end must reference the correct pool version. This requires explicit temporal versioning in the constraint engine.
