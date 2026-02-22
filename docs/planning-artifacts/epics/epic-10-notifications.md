# Epic 10: Notifications

## Description

Implement the in-app notification system that keeps employees informed about all request lifecycle events — approvals, send-backs, modifications, and admin-initiated withdrawals. Notifications ensure transparency and close the feedback loop on every action taken on a request.

## Goals

- Employees notified when request is approved
- Employees notified when request is sent back (with admin's contextual message)
- Employees notified when request is modified by admin/Super Admin
- Employees notified when request is withdrawn by admin
- Notification delivery within the app (in-app notifications for MVP)

## Functional Requirements Covered

- **FR18:** Employees receive notifications when request is approved, sent back, modified, or withdrawn by an admin

## Dependencies

- Epic 01: Project Foundation & Infrastructure
- Epic 02: Authentication (notification targets based on user identity)
- Epic 07: Approval Workflow (triggers for approve/send-back)
- Epic 08: Request Editing (triggers for modifications)

## Acceptance Criteria

- [ ] Notification is generated when a request is approved
- [ ] Notification is generated when a request is sent back, including admin's message
- [ ] Notification is generated when a request is modified, showing what changed
- [ ] Notification is generated when a request is withdrawn by admin
- [ ] Notifications are visible in-app and persist until acknowledged
- [ ] Notifications update in real-time via Firestore listeners
- [ ] Notification count/badge is visible from the dashboard
