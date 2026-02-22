---
stepsCompleted: [1, 2, 3, 4, 5, 6]
status: complete
inputDocuments:
  - _bmad-output/brainstorming/brainstorming-session-2026-02-14.md
date: 2026-02-14
author: Commander
---

# Product Brief: WorkLifeBalance

## Executive Summary

WorkLifeBalance is an internal, Apple-native (macOS/iOS/iPadOS) PTO and leave management application built to replace the current Clockify-based workflow, which lacks policy enforcement, conflict detection, and purpose-built approval flows. As the team grows, manually validating each leave request against complex company policies — pair constraints, cooldown periods, day limits, and company event blackout zones — has become unsustainable for admins and HR. WorkLifeBalance embeds these rules directly into the submission and approval experience, ensuring policy compliance before requests ever reach an approver's queue. Built natively for Apple to leverage widgets, quick launch, and the devices the team already uses daily.

---

## Core Vision

### Problem Statement

Admins and HR are manually enforcing a complex PTO policy on every leave request submitted through Clockify — a time-tracking tool not designed for leave management. With a growing team, this means checking pair group conflicts, 60-day cooldowns, day limits, sick day pools, and company event proximity for each request by hand. The process is slow, error-prone, and scales poorly.

### Problem Impact

- **Admin burden:** Every request requires manual cross-referencing against multiple policy rules and other employees' schedules
- **Conflict risk:** Pair group violations and policy breaches slip through when checked manually, impacting team coverage
- **No visibility:** No centralized calendar view showing who's on leave, who's upcoming, or where conflicts exist
- **Scaling pain:** As headcount grows, the manual process breaks down — more requests, more conflicts, more rules to track
- **Tool mismatch:** Clockify is a time tracker forced into a leave management role, offering no approval workflow, constraint logic, or leave-specific UX

### Why Existing Solutions Fall Short

Off-the-shelf leave management tools (BambooHR, Gusto, Rippling) offer generic PTO tracking but cannot accommodate the company's specific policy requirements — pair group constraints ensuring coverage, 60-day cooldown enforcement between PTO requests, targeted company event yellow zones, configurable special leave durations, and a layered Admin/Super Admin approval chain. These rules are unique to the organization and require a custom-built solution.

### Proposed Solution

A native Apple ecosystem application (macOS, iOS, iPadOS) that makes policy-compliant leave management effortless:

- **Smart submission flow** that validates requests against all policy rules at the point of entry — constraints are surfaced during date selection, not after submission
- **Admin command center** with a clean calendar view showing leave status across the team, conflict highlights, and a streamlined approval queue of pre-validated requests
- **Built-in constraint engine** enforcing pair group rules, cooldown periods, day limits, sick day pools, and company event proximity automatically
- **Native Apple experience** leveraging widgets for at-a-glance leave status and quick launch for fast request submission on the devices the team already uses

### Key Differentiators

- **Policy-as-code:** Company-specific leave rules are embedded in the app logic, not managed by humans checking spreadsheets
- **Constraint-aware UX:** The smart date picker and submission flow prevent invalid requests before they're created — admins only see clean, policy-compliant requests
- **Purpose-built for the team:** Not a generic SaaS product — every feature maps directly to the company's actual policies and workflows
- **Apple-native with widgets:** Built for the ecosystem the team lives in, with native performance, widgets, and quick launch — not a wrapped web app

---

## Target Users

### Primary Users

**Layla — The Employee (User)**

- **Role:** Mixed teams — engineers, designers, PMs, and other disciplines across the company
- **Context:** Submits PTO and leave requests multiple times per year across various leave types (PTO, sick days, special leave)
- **Current Pain:** Doesn't know if a PTO request will get approved before submitting it. No visibility into whether her dates conflict with pair group members, fall within a cooldown window, or overlap with company events. It's a guessing game — submit and hope.
- **Workaround:** Asks colleagues on Slack if they're taking time off, manually counts days since last PTO, checks with admin before even submitting
- **Success Vision:** Opens WorkLifeBalance, sees immediately whether she's eligible, picks dates on a smart date picker that shows exactly what's available, and submits with confidence knowing the request is policy-compliant

**Carlos — The Admin (Chapter Lead / PM / Department Head)**

- **Role:** Team leads, chapter leads, PMs, and department heads who also do regular IC or management work — approval is part of their job, not their whole job
- **Context:** Responsible for approving leave requests for their assigned team members while ensuring adequate coverage across their area of the company
- **Current Pain:** Every approval requires manually checking the request against PTO policy — cooldown periods, pair group conflicts, day limits — while also ensuring the team still has people working in each area. It's slow, error-prone, and distracts from their primary work
- **Workaround:** Spreadsheets, mental tracking, cross-referencing Clockify with team calendars, asking around about coverage
- **Success Vision:** Opens a clean dashboard, sees a queue of pre-validated requests with conflict information surfaced automatically, approves with one tap knowing the system has already enforced policy compliance and flagged coverage risks

**Priya — The Super Admin (C-Suite / HR)**

- **Role:** C-Suite executives and HR staff with full system authority
- **Context:** Manages system-level configuration — holidays, end-of-year breaks, company events, pair group assignments, user onboarding — and serves as the top-level approver
- **Current Pain:** Needs the system to just work. Doesn't want to be involved in day-to-day approvals unless escalated. Wants confidence that company policy is being enforced consistently without manual oversight
- **Success Vision:** Configures the system once (holidays, events, policies), onboards new employees, and trusts that WorkLifeBalance enforces everything automatically. Steps in only for escalations and Super Admin-level approvals

### Secondary Users

N/A — The system serves three clearly defined roles with no additional user types required.

### User Journey

**Employee (Layla):**
- **Onboarding:** Super Admin pre-creates her profile with email, pair group, and admin assignment. She logs in via Google SSO — everything is ready
- **Core Usage:** Opens the app, dashboard immediately shows eligibility status (green/red), remaining sick days, cooldown timer. Taps to request PTO — smart date picker color-codes available dates. Submits with confidence
- **Success Moment:** First time she submits a request and *knows* it will be approved because the system already validated it
- **Long-term:** Checks widget on her iPhone for leave balance at a glance, quick-launches a request from her Mac

**Admin (Carlos):**
- **Onboarding:** Assigned team members by Super Admin, lands on calendar-first dashboard showing team leave
- **Core Usage:** Notification badge shows pending requests. Opens queue — each request shows constraint status, pair group info, and coverage impact. Approves or sends back with context
- **Success Moment:** First time he approves a batch of requests in minutes instead of spending an hour cross-referencing spreadsheets
- **Long-term:** Trusts the system, focuses on actual management work instead of policy enforcement

**Super Admin (Priya):**
- **Onboarding:** Sets up federal holidays, EOY break, company events, pair groups, and admin assignments
- **Core Usage:** Monitors system health, handles escalations, creates company events with targeted audiences, onboards new employees
- **Success Moment:** Realizes she hasn't had to intervene in a policy dispute in weeks because the system prevents violations at the source
- **Long-term:** Configures once per year (holidays, events), trusts the system runs itself

---

## Success Metrics

### User Success Metrics

**Employee (User):**
- Employees can determine PTO eligibility and submit a valid request in under 2 minutes
- Zero confusion about whether a request will be approved — constraint feedback is immediate and clear at submission time
- Ease of use rated positively through adoption — employees prefer WorkLifeBalance over the previous Clockify process

**Admin:**
- PTO management time reduced from ~2 hours/week to minutes — reviewing and approving pre-validated requests takes seconds, not manual cross-referencing
- Quick-glance coverage check — who's off and who will be off is visible in seconds from the calendar dashboard
- Zero manual policy checks required — the system handles constraint enforcement before requests reach the queue

**Super Admin (C-Suite / HR):**
- PTO administration time reduced from ~5 hours/week to under 1 hour/week
- Zero policy violations — constraint engine prevents non-compliant requests at the source
- Coverage gaps eliminated — pair group constraints and calendar visibility ensure no area of the company is left uncovered

### Business Objectives

| Objective | Target | Timeframe |
|-----------|--------|-----------|
| Full team adoption | 100% of employees using WorkLifeBalance as sole leave system | Within 3 months of launch |
| Admin time savings | 2 hrs/week → under 15 min/week per admin | Within 1 month of adoption |
| Super Admin time savings | 5 hrs/week → under 1 hr/week | Within 1 month of adoption |
| Policy compliance | Zero policy-violating requests approved | Ongoing from day 1 |
| Coverage gap incidents | Zero unplanned coverage gaps due to leave conflicts | Ongoing from day 1 |

### Key Performance Indicators

**Leading Indicators (predict success):**
- Submission-to-approval turnaround time (target: same-day for policy-compliant requests)
- Percentage of requests submitted without constraint violations (target: >90% — indicates the smart date picker is guiding users effectively)
- Admin dashboard check frequency (target: daily usage shows it's becoming the go-to tool)

**Lagging Indicators (confirm success):**
- Total admin hours spent on leave management per week (target: <15 min/admin)
- Total Super Admin hours on PTO administration per week (target: <1 hr)
- Number of policy violations per quarter (target: 0)
- Number of coverage gap incidents per quarter (target: 0)
- Clockify leave management usage (target: 0 — full migration complete)

---

## MVP Scope

### Core Features

**Authentication & User Management:**
- Email/password authentication — Super Admin creates accounts with credentials
- Users can change their own email and password
- Super Admin can reset and change any user's credentials
- Three roles: User, Admin, Super Admin

**Leave Submission (Employee):**
- Submit leave requests for: PTO, Sick Days, Paternal Leave, Maternal Leave, Bereavement
- Smart date picker with constraint validation:
  - PTO: 10 business day max, 60-day cooldown, pair group conflict warnings
  - Sick Days: 10-day annual pool, auto-approved within pool, beyond pool becomes unpaid requiring approval
  - Special Leave (Paternal/Maternal/Bereavement): Auto-populated end dates, configurable durations, extensions become unpaid
- Dashboard with eligibility status (green/red), remaining balances, cooldown timer
- Holiday and EOY break days automatically excluded from business day counts

**Approval Workflow (Admin):**
- Pending request queue with constraint status and pair group info surfaced
- Approve / Send Back actions with context
- Calendar view showing approved (solid) and pending (dashed) requests for assigned team members
- Submit requests on behalf of assigned users
- Admin requests approved by Super Admins

**Calendar & Visibility:**
- Monthly calendar with team leave visualization
- Pair members visually highlighted
- Company events shown as yellow zones (event duration + 1 week prior)
- US Federal holidays + configurable EOY break (last 2 weeks of December)

**System Configuration (Super Admin):**
- Holiday management — pre-loaded US Federal holidays, add/remove custom holidays
- EOY break configuration — default last 2 weeks of December, adjustable
- Company events with yellow zones and targeted audience (individual or all employees)
- Pair group management (groups of 2 or 3)
- Admin assignment to specific team members
- User account creation and credential management
- Special leave duration configuration
- Minimum 2 Super Admins enforced

**Constraint Engine:**
- PTO: 60-day cooldown enforcement, 10 business day max, pair group conflict warnings (advisory, not blocking)
- Sick Days: Auto-approve within 10-day pool, flag beyond pool as unpaid requiring approval
- Special Leave: Auto-approve within default duration, extensions enter approval flow as unpaid
- Business day calculation excluding weekends, holidays, and EOY break
- Cooldown resets from actual last day of leave
- Year boundary handling — pools reset Jan 1, active leave spans uninterrupted

**Platforms:**
- iOS, iPadOS, macOS (SwiftUI — shared codebase with platform adaptations)
- Widgets for at-a-glance leave status
- Quick launch for fast request submission

### Out of Scope for MVP

- Google SSO authentication (v2 — email/password for MVP)
- Push notifications and in-app notification center (v2 — users check the app directly)
- User self-onboarding / invite flow (v2 — Super Admin manually creates accounts)
- Web application (future — Apple ecosystem only for MVP)
- Delegation prompt when admin goes on PTO (v2)
- Advanced reporting or analytics dashboards

### MVP Success Criteria

- 100% of team submitting leave requests through WorkLifeBalance instead of Clockify
- Zero policy-violating requests approved
- Admin PTO management time reduced from 2 hrs/week to under 15 minutes
- Super Admin administration time reduced from 5 hrs/week to under 1 hour
- Zero coverage gap incidents caused by leave conflicts
- All three Apple platforms functional with shared SwiftUI codebase

### Future Vision

- **v1.1:** Google SSO, push notifications, in-app notification center, admin delegation on PTO
- **v2:** Web application for cross-platform access, advanced reporting/analytics, user self-onboarding with invite flow, team/department grouping
- **Long-term:** Multi-company support if productized, integration with payroll systems, AI-powered leave pattern insights, automated coverage planning suggestions
