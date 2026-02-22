# Functional Requirements

## Authentication & Session Management

- **FR1:** Users can sign in via Google SSO using their company Google Workspace account
- **FR2:** Users remain signed in across app sessions until they explicitly sign out
- **FR3:** Users can sign out of the application

## Leave Request Submission

- **FR4:** Employees can submit leave requests for PTO, Sick Days, Paternal Leave, Maternal Leave, and Bereavement
- **FR5:** Employees can select leave dates using a smart date picker that displays constraint warnings (pair group conflicts, cooldown status, event yellow zones, holidays, EOY break) color-coded by severity
- **FR6:** Employees can view a live constraint summary panel that updates as dates are selected, showing all applicable rule checks
- **FR7:** Employees can submit leave requests regardless of active warnings — the system never blocks submissions
- **FR8:** Employees can view a business day count for their selected date range, with weekends, holidays, and EOY break days automatically excluded
- **FR9:** Employees can submit special leave (Paternal, Maternal, Bereavement) with auto-populated end dates based on configurable durations
- **FR10:** Employees can shorten or extend special leave duration, with extensions beyond the default entering the approval flow as unpaid leave
- **FR11:** Employees can submit unpaid sick leave or PTO requests when their sick day pool is exhausted
- **FR12:** Employees can cancel their own pending or approved leave requests
- **FR13:** Employees can resubmit a request with the same or modified dates after it has been sent back

## Employee Dashboard & Visibility

- **FR14:** Employees can view their eligibility status (eligible / not eligible) immediately upon opening the app
- **FR15:** Employees can view their remaining sick day balance (X/10)
- **FR16:** Employees can view their cooldown timer showing when they next become eligible for PTO
- **FR17:** Employees can view the status of all their leave requests (pending, approved, sent back, withdrawn)
- **FR18:** Employees receive notifications when their request is approved, sent back, modified, or withdrawn by an admin

## Calendar & Team Visibility

- **FR19:** All users can view a monthly calendar showing approved leave (solid) and pending leave (dashed) for visible team members
- **FR20:** All users can view pair group members visually highlighted on the calendar
- **FR21:** All users can view events displayed as yellow zones (event duration + 1 week prior) on the calendar
- **FR22:** All users can view US Federal holidays and EOY break days on the calendar
- **FR23:** Employees can see event yellow zones only for events they are targeted for

## Approval Workflow

- **FR24:** Admins can view a pending request queue for their assigned team members with constraint status and pair group information surfaced
- **FR25:** Admins can approve pending leave requests
- **FR26:** Admins can send back pending leave requests with a contextual message
- **FR27:** Admins can submit leave requests on behalf of their assigned team members
- **FR28:** Admin leave requests are routed to Super Admins for approval
- **FR29:** Super Admin leave requests are routed to other Super Admins for approval

## Request Editing & Modification

- **FR30:** Admins can edit any request for their assigned team members at any time (change leave type, modify dates, change paid/unpaid status)
- **FR31:** Super Admins can edit any request for any employee at any time, including approved requests
- **FR32:** Employees are notified when their request has been modified by an admin or super admin
- **FR33:** Admins can approve or send back a request after editing it

## Constraint Engine

- **FR34:** The system calculates business days excluding weekends, US Federal holidays, and EOY break days
- **FR35:** The system enforces a 60-day cooldown between PTO requests, with the cooldown resetting from the actual last day of leave
- **FR36:** The system enforces a 10 business day maximum for PTO requests
- **FR37:** The system tracks a 10-day annual sick day pool per employee, resetting on January 1
- **FR38:** The system auto-approves sick day requests within the employee's remaining pool
- **FR39:** The system flags sick day requests beyond the pool as unpaid leave requiring approval
- **FR40:** The system auto-approves special leave (Paternal, Maternal, Bereavement) within default durations
- **FR41:** The system generates advisory warnings for pair group conflicts when two or more pair members have overlapping leave
- **FR42:** The system generates advisory warnings when leave dates fall within an event yellow zone
- **FR43:** The system displays submission timestamps for conflict resolution context
- **FR44:** The system handles year boundary transitions — pools reset Jan 1, active leave spans uninterrupted

## System Configuration (Super Admin)

- **FR45:** Super Admins can manage US Federal holidays (pre-loaded, add custom, remove existing)
- **FR46:** Super Admins can configure the EOY break period (default: last 2 weeks of December)
- **FR47:** Super Admins can create, edit, and delete events with targeted audiences (individual employees or all employees)
- **FR48:** Super Admins can manage pair groups (create, modify, delete groups of 2 or 3 members)
- **FR49:** Super Admins can assign admins to specific team members
- **FR50:** Super Admins can create user accounts and manage credentials
- **FR51:** Super Admins can configure special leave durations (Paternal, Maternal, Bereavement)
- **FR52:** The system enforces a minimum of 2 Super Admin accounts at all times
