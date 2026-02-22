# Epic 02: Authentication & Session Management

## Description

Implement Google SSO authentication using Firebase Auth with company Google Workspace accounts. Establish role-based access control (RBAC) via Firebase custom claims (employee, admin, super_admin). Users remain signed in across sessions until explicit sign-out.

## Goals

- Users authenticate via Google SSO (company Google Workspace)
- Role-based access enforced via custom claims on Firebase Auth tokens
- Persistent session across app launches
- Sign-out functionality
- Firestore security rules enforce RBAC as a safety net
- Cloud Functions verify auth tokens and role claims on every request

## Functional Requirements Covered

- **FR1:** Users can sign in via Google SSO using their company Google Workspace account
- **FR2:** Users remain signed in across app sessions until they explicitly sign out
- **FR3:** Users can sign out of the application
- **FR50:** Super Admins can create user accounts and manage credentials (auth token/role assignment portion)
- **FR52:** The system enforces a minimum of 2 Super Admin accounts at all times (role enforcement portion)

## Dependencies

- Epic 01: Project Foundation & Infrastructure

## Acceptance Criteria

- [ ] Users can sign in with their company Google account
- [ ] Custom claims (role: employee | admin | super_admin) are set on user tokens
- [ ] App persists authentication state across launches — no re-login required
- [ ] Users can sign out and are returned to the sign-in screen
- [ ] Firestore security rules check custom claims for read/write operations
- [ ] Cloud Functions verify auth token and role on every callable function invocation
- [ ] Unauthorized access attempts are rejected with appropriate error responses
