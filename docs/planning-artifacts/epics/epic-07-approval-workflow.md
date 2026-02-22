# Epic 07: Approval Workflow

## Description

Implement the admin approval workflow including the pending request queue with constraint status and pair group information, approve/send-back actions, on-behalf submission, and escalation routing (admin requests to Super Admins, Super Admin requests to other Super Admins).

## Goals

- Admin pending request queue with constraint status surfaced
- Approve and send-back actions with contextual messaging
- On-behalf leave request submission by admins
- Admin leave requests route to Super Admins
- Super Admin leave requests route to other Super Admins
- Pair group conflict information displayed in queue

## Functional Requirements Covered

- **FR24:** Admins view pending queue with constraint status and pair group info
- **FR25:** Admins can approve pending requests
- **FR26:** Admins can send back requests with contextual message
- **FR27:** Admins can submit leave on behalf of team members
- **FR28:** Admin leave requests routed to Super Admins
- **FR29:** Super Admin leave requests routed to other Super Admins

## Dependencies

- Epic 01: Project Foundation & Infrastructure
- Epic 02: Authentication (RBAC for admin/super_admin roles)
- Epic 03: Constraint Engine (constraint status for queue display)
- Epic 05: Leave Request Submission (requests must exist to be reviewed)

## Acceptance Criteria

- [ ] Admins see a queue of pending requests for their assigned team members
- [ ] Each queue item shows constraint status (green/yellow) and pair group info
- [ ] Admins can approve a request with one action
- [ ] Admins can send back a request with a required contextual message
- [ ] Admins can submit leave on behalf of their assigned team members
- [ ] Admin-submitted personal requests appear in Super Admin queue
- [ ] Super Admin-submitted requests appear in other Super Admin queues
- [ ] Queue updates in real-time via Firestore listeners
- [ ] Submission timestamps are displayed for conflict resolution context
