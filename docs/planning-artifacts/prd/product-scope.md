# Product Scope

## MVP Strategy & Philosophy

**MVP Approach:** Problem-solving MVP — deliver the core leave management workflow that replaces Clockify with full constraint enforcement from day 1. The MVP proves that policy-as-code with advisory-only enforcement eliminates manual policy checking and gives employees submission confidence.

**Launch Platforms:** iOS + iPadOS (shared SwiftUI codebase)

## MVP Feature Set (Phase 1)

**Core User Journeys Supported:**
- Layla submits PTO (happy path + advisory warning path)
- Layla extends sick leave (paid-to-unpaid transition)
- Carlos reviews and resolves conflicts (approve, send back, edit)
- Priya configures the system (holidays, events, pair groups, users)

**Must-Have Capabilities:**
- **Authentication:** Google SSO
- **Leave submission:** All 5 types — PTO, Sick Days, Paternal, Maternal, Bereavement
- **Smart date picker:** Constraint-aware with color-coded warnings (yellow zones, pair conflicts, cooldown)
- **Constraint engine:** Pair group warnings, 60-day cooldown, 10 business day max, sick day pool (10/yr), business day calculations excluding holidays/EOY, event yellow zones
- **Advisory-only enforcement:** All constraints are warnings — submissions are never blocked
- **Approval workflow:** Admin pending queue with constraint status surfaced, approve/send back with context, Super Admin escalation for admin requests
- **Request editing:** Admin and Super Admin can edit any request at any time (change type, modify dates, paid ↔ unpaid), employee notified of changes
- **Super Admin post-approval editing:** Can modify approved requests retroactively
- **Calendar view:** Monthly calendar with team leave visualization, pair members highlighted, events shown as yellow zones (event duration + 1 week prior), holidays and EOY break displayed
- **Events:** Event creation with targeted audiences (individual employees or all), yellow zone auto-generation
- **System configuration:** Holiday management (pre-loaded US Federal + custom), EOY break (default last 2 weeks December, adjustable), event management, pair group management (groups of 2 or 3), admin assignment, user account creation, special leave duration configuration, minimum 2 Super Admins enforced
- **Platforms:** iOS and iPadOS (SwiftUI shared codebase with platform adaptations)

## Phase 2 (Growth)

- macOS native app with keyboard shortcuts, menu bar, sidebar navigation, proper window management
- Widgets (iOS, iPadOS, macOS) for at-a-glance leave status and balances
- Offline mode — read-only cached state with "You're offline" indicator
- Push notifications and in-app notification center
- Admin delegation prompt when admin goes on PTO
- Biometric auth (Face ID / Touch ID) for app unlock
- Sign in with Apple as additional SSO option

## Phase 3 (Expansion)

- Apple Calendar integration (export approved leave)
- Siri Shortcuts ("How many PTO days do I have left?")
- User self-onboarding / invite flow
- Advanced reporting and analytics dashboards
- Web application for cross-platform access

## Phase 4 (Vision)

- Multi-company support if productized
- Payroll system integration
- AI-powered leave pattern insights and automated coverage planning
- Team/department grouping

## Risk Mitigation Strategy

**Technical Risks:**
- *Constraint engine complexity:* Business rules (cooldowns, pair groups, business day calculations, event yellow zones) are the core challenge. Mitigation: Build and unit-test the constraint engine as an isolated module before integrating with UI
- *SwiftUI cross-platform:* iOS-to-iPadOS is low risk (shared codebase, layout adaptations). macOS deferred to Phase 2 reduces launch risk

**Market Risks:**
- *Adoption resistance:* Team may resist switching from Clockify. Mitigation: Launch with full feature parity — the constraint-aware UX should make the value immediately obvious
- *Internal tool — market risk is low.* The "market" is the team, and the problem is well-understood

**Resource Risks:**
- *Scope creep:* If resources are constrained, the minimum viable cut: PTO + Sick Days only (defer special leave types), single admin role (defer Super Admin), no events. This skeleton still solves the core problem
- *Platform scope:* iOS + iPadOS at launch is manageable. macOS deferred to Phase 2 gives breathing room
