# Epic 06: Calendar & Team Visibility

## Description

Build the shared monthly calendar view showing approved and pending leave for visible team members, pair group highlighting, event yellow zones, US Federal holidays, and EOY break visualization. The calendar provides team-wide awareness and is central to informed decision-making.

## Goals

- Monthly calendar with approved leave (solid) and pending leave (dashed)
- Pair group members visually highlighted
- Event yellow zones displayed (event duration + 1 week prior)
- US Federal holidays and EOY break days shown
- Employees see event yellow zones only for events targeting them
- Calendar adapts to iPhone and iPad layouts

## Functional Requirements Covered

- **FR19:** Monthly calendar showing approved (solid) and pending (dashed) leave
- **FR20:** Pair group members visually highlighted
- **FR21:** Events displayed as yellow zones (event + 1 week prior)
- **FR22:** US Federal holidays and EOY break days displayed
- **FR23:** Employees see event yellow zones only for their targeted events

## Dependencies

- Epic 01: Project Foundation & Infrastructure
- Epic 02: Authentication (role determines visibility scope)
- Epic 03: Constraint Engine (event yellow zone calculations)

## Acceptance Criteria

- [ ] Monthly calendar renders with day-level granularity
- [ ] Approved leave appears as solid blocks; pending leave as dashed
- [ ] Pair group members are visually distinguished (color or icon)
- [ ] Event yellow zones render correctly (event date + 1 week prior)
- [ ] US Federal holidays are marked on the calendar
- [ ] EOY break period is visually indicated
- [ ] Employees only see yellow zones for events targeting them
- [ ] Admins/Super Admins see all events and all team member leave
- [ ] Calendar navigation (previous/next month) works smoothly
- [ ] Layout adapts for iPhone (compact) and iPad (expanded)
