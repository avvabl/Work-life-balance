# Epic 03: Constraint Engine

## Description

Build the dual constraint engine — a client-side advisory engine (pure Swift) for instant UI feedback and an authoritative server-side engine (Cloud Functions) for validation at submission time. The engine evaluates: 60-day PTO cooldown, 10 business day max, sick day pool (10/year), pair group conflict detection, event yellow zone proximity, and business day calculations excluding weekends, US Federal holidays, and EOY break.

## Goals

- Client-side constraint engine provides instant, color-coded feedback during date selection
- Server-side constraint engine authoritatively validates all constraints at submission
- Business day calculator excludes weekends, holidays, and EOY break
- 60-day cooldown tracking from the actual last day of leave
- 10 business day PTO maximum enforcement
- Sick day pool tracking (10/year, reset Jan 1)
- Pair group conflict detection (overlapping leave among pair members)
- Event yellow zone detection (event duration + 1 week prior)
- Year boundary handling (pool resets, active leave spanning year-end)
- All constraints are advisory — warnings never block submission

## Functional Requirements Covered

- **FR34:** Business day calculation excluding weekends, holidays, EOY break
- **FR35:** 60-day cooldown between PTO requests
- **FR36:** 10 business day maximum for PTO
- **FR37:** 10-day annual sick day pool, reset Jan 1
- **FR38:** Auto-approve sick days within pool
- **FR39:** Sick days beyond pool flagged as unpaid requiring approval
- **FR40:** Auto-approve special leave within default durations
- **FR41:** Pair group conflict advisory warnings
- **FR42:** Event yellow zone advisory warnings
- **FR43:** Submission timestamps for conflict resolution
- **FR44:** Year boundary transitions

## Dependencies

- Epic 01: Project Foundation & Infrastructure
- Epic 02: Authentication (for user context and role awareness)

## Acceptance Criteria

- [ ] Client engine evaluates all constraint rules and returns color-coded results (green/yellow)
- [ ] Server engine independently evaluates the same rules authoritatively
- [ ] Business day calculator correctly excludes weekends, holidays, and EOY break
- [ ] Cooldown is calculated from the actual last day of the most recent PTO
- [ ] Pair group conflicts are detected when 2+ members have overlapping leave
- [ ] Event yellow zones are generated as event date + 1 week prior
- [ ] Sick day pool tracks usage and resets on January 1
- [ ] Special leave auto-approves within configured default durations
- [ ] No constraint ever blocks submission — all are advisory warnings
- [ ] Client and server engines produce consistent results given the same input
- [ ] Constraint engine is unit-tested as an isolated module
