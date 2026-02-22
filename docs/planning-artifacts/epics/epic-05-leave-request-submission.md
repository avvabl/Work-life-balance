# Epic 05: Leave Request Submission

## Description

Implement the full leave request submission flow including the smart date picker with constraint-aware color-coded feedback, live constraint summary panel, support for all 5 leave types (PTO, Sick Days, Paternal, Maternal, Bereavement), special leave auto-population, request cancellation, and resubmission after send-back.

## Goals

- Smart date picker with real-time constraint warnings (color-coded by severity)
- Live constraint summary panel updating as dates are selected
- Support all 5 leave types with appropriate flows
- Special leave auto-populates end dates based on configurable durations
- Business day count display (excluding weekends, holidays, EOY break)
- Request cancellation for pending or approved requests
- Resubmission with same or modified dates after send-back
- Submissions are never blocked — advisory warnings only

## Functional Requirements Covered

- **FR4:** Submit leave for PTO, Sick Days, Paternal, Maternal, Bereavement
- **FR5:** Smart date picker with constraint warnings color-coded by severity
- **FR6:** Live constraint summary panel
- **FR7:** Submit regardless of active warnings — never blocks
- **FR8:** Business day count for selected range
- **FR9:** Special leave auto-populated end dates
- **FR10:** Shorten or extend special leave; extensions beyond default as unpaid
- **FR11:** Unpaid sick leave or PTO when sick pool exhausted
- **FR12:** Cancel pending or approved requests
- **FR13:** Resubmit after send-back with same or modified dates

## Dependencies

- Epic 01: Project Foundation & Infrastructure
- Epic 02: Authentication
- Epic 03: Constraint Engine (provides all constraint evaluations)
- Epic 04: Employee Dashboard (entry point for submission)

## Acceptance Criteria

- [ ] Date picker displays constraint warnings with color coding (green = clear, yellow = advisory)
- [ ] Constraint summary panel updates live as dates change
- [ ] All 5 leave types are selectable and submit correctly
- [ ] Special leave pre-fills end date based on configured duration
- [ ] Users can shorten or extend special leave; extensions beyond default submit as unpaid
- [ ] Business day count excludes weekends, holidays, and EOY break
- [ ] Submission succeeds even with active yellow warnings
- [ ] Sick day requests within pool are auto-approved
- [ ] Sick day requests beyond pool submit as unpaid requiring approval
- [ ] Users can cancel pending or approved requests
- [ ] Users can resubmit sent-back requests with modified dates
- [ ] Server-side constraint engine validates and records canonical warnings
