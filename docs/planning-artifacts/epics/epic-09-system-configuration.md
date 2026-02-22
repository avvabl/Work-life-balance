# Epic 09: System Configuration (Super Admin)

## Description

Build the Super Admin configuration panel for managing holidays, EOY break, events, pair groups, admin assignments, user accounts, and special leave durations. This is the operational backbone that powers the constraint engine and organizational structure.

## Goals

- Holiday management: pre-loaded US Federal holidays, add custom, remove existing
- EOY break configuration (default: last 2 weeks of December)
- Event management with targeted audiences (individual employees or all)
- Pair group management (create, modify, delete groups of 2 or 3)
- Admin-to-team-member assignment
- User account creation and credential management
- Special leave duration configuration (Paternal, Maternal, Bereavement)
- Minimum 2 Super Admin enforcement

## Functional Requirements Covered

- **FR45:** Manage US Federal holidays (pre-loaded + custom)
- **FR46:** Configure EOY break period
- **FR47:** Create/edit/delete events with targeted audiences
- **FR48:** Manage pair groups (groups of 2 or 3)
- **FR49:** Assign admins to team members
- **FR50:** Create user accounts and manage credentials
- **FR51:** Configure special leave durations
- **FR52:** Enforce minimum 2 Super Admin accounts

## Dependencies

- Epic 01: Project Foundation & Infrastructure
- Epic 02: Authentication (Super Admin role required)

## Acceptance Criteria

- [ ] US Federal holidays are pre-loaded and displayed
- [ ] Super Admin can add custom holidays and remove existing ones
- [ ] EOY break period is configurable with a sensible default
- [ ] Events can be created with name, date, and targeted audience
- [ ] Event yellow zones auto-generate (event + 1 week prior)
- [ ] Pair groups support 2 or 3 members; can be created, edited, and deleted
- [ ] Admins can be assigned to specific team members
- [ ] New user accounts can be created with email and role assignment
- [ ] Special leave durations (Paternal, Maternal, Bereavement) are configurable
- [ ] System prevents reducing Super Admin count below 2
- [ ] All configuration changes take effect immediately for constraint evaluations
