# Epic 04: Employee Dashboard

## Description

Build the employee-facing dashboard that provides at-a-glance visibility into leave eligibility, sick day balance, cooldown status, and request history. This is the first screen employees see after sign-in and serves as the primary navigation hub.

## Goals

- Immediate eligibility status display (eligible / not eligible)
- Sick day balance visualization (X/10 remaining)
- Cooldown timer showing next PTO eligibility date
- Request history with status tracking (pending, approved, sent back, withdrawn)
- Entry point for new leave request submission

## Functional Requirements Covered

- **FR14:** Employees can view their eligibility status immediately upon opening the app
- **FR15:** Employees can view their remaining sick day balance (X/10)
- **FR16:** Employees can view their cooldown timer
- **FR17:** Employees can view the status of all their leave requests

## Dependencies

- Epic 01: Project Foundation & Infrastructure
- Epic 02: Authentication (user must be signed in)
- Epic 03: Constraint Engine (eligibility and cooldown calculations)

## Acceptance Criteria

- [ ] Dashboard loads immediately after sign-in
- [ ] Eligibility status (eligible / not eligible) is prominently displayed
- [ ] Sick day balance shows X/10 with visual indicator
- [ ] Cooldown timer shows the date when next PTO becomes eligible (or "Eligible now")
- [ ] Request history lists all user requests with current status
- [ ] Request status updates in real-time via Firestore listeners
- [ ] Dashboard adapts layout for iPhone and iPad screen sizes
