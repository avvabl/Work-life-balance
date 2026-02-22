# Epic 08: Request Editing & Modification

## Description

Implement the flexible request editing model where admins can edit requests for their team members and Super Admins can edit any request (including approved ones) at any time. Editable fields include leave type, dates, and paid/unpaid status. Employees are notified of all modifications.

## Goals

- Admins can edit requests for their assigned team members at any status
- Super Admins can edit any request for any employee, including approved requests
- Editable fields: leave type, dates, paid/unpaid status
- Employees notified when their request is modified
- Admins can approve or send back after editing

## Functional Requirements Covered

- **FR30:** Admins edit requests for assigned team members (type, dates, paid/unpaid)
- **FR31:** Super Admins edit any request at any time, including approved
- **FR32:** Employees notified when request is modified
- **FR33:** Admins can approve or send back after editing

## Dependencies

- Epic 01: Project Foundation & Infrastructure
- Epic 02: Authentication (RBAC enforcement)
- Epic 05: Leave Request Submission (requests must exist)
- Epic 07: Approval Workflow (editing integrates with approve/send-back)

## Acceptance Criteria

- [ ] Admins can open and edit any request for their assigned team members
- [ ] Super Admins can open and edit any request for any employee
- [ ] Super Admins can edit already-approved requests
- [ ] Leave type can be changed (e.g., sick paid to sick unpaid)
- [ ] Dates can be modified with constraint re-evaluation
- [ ] Paid/unpaid status can be toggled
- [ ] After editing, admin can approve or send back in the same flow
- [ ] Employee receives notification detailing what was changed
- [ ] Audit trail captures original values and modifications
