# Story 2.5: Firestore Security Rules with Claims

Status: ready-for-dev

## Story

As a developer,
I want Firestore security rules that check Firebase Auth custom claims for RBAC-based read access,
so that users can only read data they are authorized to see while all writes remain blocked.

## Acceptance Criteria (BDD)

### AC1: Helper Functions Defined in Security Rules
**Given** the `firestore/firestore.rules` file exists with the deny-all baseline from Story 1-4
**When** I inspect the rules content
**Then** the following helper functions are defined within the `match /databases/{database}/documents` block:
  - `isAuthenticated()` returns `request.auth != null`
  - `isOwner(userId)` returns `request.auth.uid == userId`
  - `getUserRole()` returns `request.auth.token.role`
  - `isSuperAdmin()` returns `getUserRole() == 'superAdmin'`
  - `isAdmin()` returns `getUserRole() == 'admin' || isSuperAdmin()`
**And** the deny-all wildcard match `match /{document=**}` is removed
**And** each collection has explicit read/write rules

### AC2: Users Collection Read Rules
**Given** the updated security rules are deployed
**When** an authenticated user reads their own document at `users/{userId}` where `userId` matches their `auth.uid`
**Then** the read is allowed
**When** a superAdmin reads any document in `users/{userId}`
**Then** the read is allowed
**When** a regular employee attempts to read another user's document
**Then** the read is denied with a permission error
**When** any user attempts to write to `users/{userId}`
**Then** the write is denied with a permission error

### AC3: LeaveRequests Collection Read Rules
**Given** the updated security rules are deployed
**When** an authenticated user reads a leaveRequest document where `resource.data.employeeId == request.auth.uid`
**Then** the read is allowed
**When** a superAdmin reads any leaveRequest document
**Then** the read is allowed
**When** a regular employee reads a leaveRequest where `resource.data.employeeId` does not match their `auth.uid`
**Then** the read is denied with a permission error
**When** any user attempts to write to `leaveRequests/{requestId}`
**Then** the write is denied with a permission error

### AC4: Shared Collections Readable by Authenticated Users
**Given** the updated security rules are deployed
**When** an authenticated user (any role) reads a document from `pairGroups/{groupId}`
**Then** the read is allowed
**When** an authenticated user reads from `events/{eventId}`
**Then** the read is allowed
**When** an authenticated user reads from `holidays/{holidayId}`
**Then** the read is allowed
**When** an authenticated user reads from `systemConfig/{docId}`
**Then** the read is allowed
**When** an unauthenticated client reads from any of these collections
**Then** the read is denied
**When** any user attempts to write to any of these collections
**Then** the write is denied

### AC5: Notifications Subcollection Read Rules
**Given** the updated security rules are deployed
**When** an authenticated user reads from `users/{userId}/notifications/{notificationId}` where `userId` matches their `auth.uid`
**Then** the read is allowed
**When** an authenticated user reads from `users/{otherUserId}/notifications/{notificationId}` where `otherUserId` does not match their `auth.uid`
**Then** the read is denied
**When** any user attempts to write to the notifications subcollection
**Then** the write is denied

### AC6: Rules Deploy Successfully
**Given** the updated `firestore/firestore.rules` file has valid syntax
**When** I run `firebase deploy --only firestore:rules`
**Then** the deployment completes successfully with no errors
**And** the Firebase Console shows the updated rules

### AC7: Rules Verified in Firebase Rules Playground
**Given** the rules are deployed
**When** I test the following scenarios in the Firebase Rules Playground (or emulator):
  - `get /users/user1` with auth `{uid: "user1", token: {role: "employee"}}` -- ALLOW
  - `get /users/user2` with auth `{uid: "user1", token: {role: "employee"}}` -- DENY
  - `get /users/user2` with auth `{uid: "admin1", token: {role: "superAdmin"}}` -- ALLOW
  - `get /leaveRequests/lr1` (where `resource.data.employeeId == "user1"`) with auth `{uid: "user1"}` -- ALLOW
  - `get /pairGroups/pg1` with auth `{uid: "user1"}` -- ALLOW
  - `get /pairGroups/pg1` with no auth -- DENY
  - `create /users/user1` with any auth -- DENY
  - `update /leaveRequests/lr1` with any auth -- DENY
**Then** all scenarios return the expected ALLOW/DENY results

## Tasks / Subtasks

- [ ] Task 1: Update the security rules file with helper functions (AC: 1)
  - [ ] 1.1: Open `firestore/firestore.rules` and remove the deny-all wildcard match `match /{document=**} { allow read, write: if false; }`
  - [ ] 1.2: Add the five helper functions immediately inside the `match /databases/{database}/documents` block:
    ```
    function isAuthenticated() { return request.auth != null; }
    function isOwner(userId) { return request.auth.uid == userId; }
    function getUserRole() { return request.auth.token.role; }
    function isSuperAdmin() { return getUserRole() == 'superAdmin'; }
    function isAdmin() { return getUserRole() == 'admin' || isSuperAdmin(); }
    ```

- [ ] Task 2: Add users collection rules (AC: 2)
  - [ ] 2.1: Add the following match block:
    ```
    match /users/{userId} {
      allow read: if isOwner(userId) || isSuperAdmin();
      allow write: if false;
    }
    ```

- [ ] Task 3: Add leaveRequests collection rules (AC: 3)
  - [ ] 3.1: Add the following match block:
    ```
    match /leaveRequests/{requestId} {
      allow read: if resource.data.employeeId == request.auth.uid || isSuperAdmin();
      allow write: if false;
    }
    ```
  - [ ] 3.2: Note that admin read access for team members is intentionally NOT in security rules. Admin team-assignment logic is handled in Cloud Functions because it requires cross-document lookups (checking `pairGroups` to determine which admin is assigned to which employees). Security rules cannot perform cross-document reads.

- [ ] Task 4: Add shared collection rules (AC: 4)
  - [ ] 4.1: Add match blocks for shared collections:
    ```
    match /pairGroups/{groupId} {
      allow read: if isAuthenticated();
      allow write: if false;
    }
    match /events/{eventId} {
      allow read: if isAuthenticated();
      allow write: if false;
    }
    match /holidays/{holidayId} {
      allow read: if isAuthenticated();
      allow write: if false;
    }
    match /systemConfig/{docId} {
      allow read: if isAuthenticated();
      allow write: if false;
    }
    ```

- [ ] Task 5: Add notifications subcollection rules (AC: 5)
  - [ ] 5.1: Add the following match block (MUST be inside the root matcher, at the same level as other collection matchers):
    ```
    match /users/{userId}/notifications/{notificationId} {
      allow read: if isOwner(userId);
      allow write: if false;
    }
    ```

- [ ] Task 6: Verify final rules file syntax (AC: 1, 6)
  - [ ] 6.1: Ensure the complete file content is:
    ```
    rules_version = '2';

    // WorkLifeBalance Firestore Security Rules
    //
    // RBAC-based read rules using Firebase Auth custom claims.
    // All client writes go through Cloud Functions (Admin SDK bypasses rules).
    // Write rules are permanently set to `if false` as a safety net.
    //
    // Custom claims used: request.auth.token.role = "employee" | "admin" | "superAdmin"

    service cloud.firestore {
      match /databases/{database}/documents {

        // ── Helper Functions ──────────────────────────────────────────
        function isAuthenticated() { return request.auth != null; }
        function isOwner(userId) { return request.auth.uid == userId; }
        function getUserRole() { return request.auth.token.role; }
        function isSuperAdmin() { return getUserRole() == 'superAdmin'; }
        function isAdmin() { return getUserRole() == 'admin' || isSuperAdmin(); }

        // ── Users ─────────────────────────────────────────────────────
        // Employees read own profile; superAdmins read all profiles.
        // Admin reads for team management go through Cloud Functions.
        match /users/{userId} {
          allow read: if isOwner(userId) || isSuperAdmin();
          allow write: if false;
        }

        // ── Leave Requests ────────────────────────────────────────────
        // Employees read own requests; superAdmins read all.
        // Admin access by team assignment is enforced in Cloud Functions
        // because it requires cross-document pairGroup lookups.
        match /leaveRequests/{requestId} {
          allow read: if resource.data.employeeId == request.auth.uid || isSuperAdmin();
          allow write: if false;
        }

        // ── Pair Groups ───────────────────────────────────────────────
        // All authenticated users can read pair groups (needed for UI).
        match /pairGroups/{groupId} {
          allow read: if isAuthenticated();
          allow write: if false;
        }

        // ── Events ────────────────────────────────────────────────────
        match /events/{eventId} {
          allow read: if isAuthenticated();
          allow write: if false;
        }

        // ── Holidays ──────────────────────────────────────────────────
        match /holidays/{holidayId} {
          allow read: if isAuthenticated();
          allow write: if false;
        }

        // ── System Config ─────────────────────────────────────────────
        match /systemConfig/{docId} {
          allow read: if isAuthenticated();
          allow write: if false;
        }

        // ── Notifications (subcollection of users) ────────────────────
        // Only the owning user can read their own notifications.
        match /users/{userId}/notifications/{notificationId} {
          allow read: if isOwner(userId);
          allow write: if false;
        }
      }
    }
    ```
  - [ ] 6.2: Run `firebase emulators:start --only firestore` to validate syntax locally (if emulator is set up)

- [ ] Task 7: Deploy rules (AC: 6)
  - [ ] 7.1: Run `firebase deploy --only firestore:rules`
  - [ ] 7.2: Verify successful deployment in CLI output
  - [ ] 7.3: Open Firebase Console > Firestore > Rules tab and confirm rules match

- [ ] Task 8: Test in Firebase Rules Playground (AC: 7)
  - [ ] 8.1: Test `get /users/user1` with auth `{uid: "user1", token: {role: "employee"}}` -- expect ALLOW
  - [ ] 8.2: Test `get /users/user2` with auth `{uid: "user1", token: {role: "employee"}}` -- expect DENY
  - [ ] 8.3: Test `get /users/user2` with auth `{uid: "admin1", token: {role: "superAdmin"}}` -- expect ALLOW
  - [ ] 8.4: Test `get /leaveRequests/lr1` with `resource.data.employeeId = "user1"` and auth `{uid: "user1"}` -- expect ALLOW
  - [ ] 8.5: Test `get /leaveRequests/lr1` with `resource.data.employeeId = "user1"` and auth `{uid: "user2"}` -- expect DENY
  - [ ] 8.6: Test `get /pairGroups/pg1` with auth `{uid: "anyUser"}` -- expect ALLOW
  - [ ] 8.7: Test `get /pairGroups/pg1` with no auth -- expect DENY
  - [ ] 8.8: Test `create /users/user1` with auth `{uid: "user1", token: {role: "superAdmin"}}` -- expect DENY
  - [ ] 8.9: Test `update /leaveRequests/lr1` with any auth -- expect DENY
  - [ ] 8.10: Test `get /users/user1/notifications/n1` with auth `{uid: "user1"}` -- expect ALLOW
  - [ ] 8.11: Test `get /users/user1/notifications/n1` with auth `{uid: "user2"}` -- expect DENY

## Dev Notes

- **File to Modify:** `firestore/firestore.rules` (existing from Story 1-4)
- **No New Files Created:** This story only modifies the existing rules file.
- **Custom Claims Dependency:** These rules depend on custom claims being set on user tokens via `set-user-role.ts` (Story 2-1 or equivalent). The `request.auth.token.role` field is populated by Firebase Auth custom claims set by the Cloud Function using `admin.auth().setCustomUserClaims(uid, { role: "employee" })`.
- **Token Refresh Required:** After custom claims are set via Cloud Functions, the client must force a token refresh (`Auth.auth().currentUser?.getIDTokenResult(forcingRefresh: true)`) for claims to appear in `request.auth.token`. This is handled in the iOS auth flow (Story 2-3/2-4).
- **Why No Admin Read Rule for LeaveRequests:** Firestore security rules cannot perform cross-document reads. To check if an admin is assigned to an employee, you would need to read the `pairGroups` collection, which is not possible in rules. Therefore, admin access to team leave requests is handled entirely by Cloud Functions that query using the Admin SDK.
- **`resource.data` vs `request.resource.data`:** For read rules, use `resource.data` (the existing document data). `request.resource.data` is only available on write operations (create/update) and contains the incoming data.
- **Subcollection Rules:** The `users/{userId}/notifications/{notificationId}` match is a separate match block at the root level, NOT nested inside the `users/{userId}` match. Firestore rules do not cascade -- a match on `users/{userId}` does NOT automatically apply to subcollections.
- **isAdmin() Helper:** The `isAdmin()` function is defined but not currently used in rules. It exists for future use (e.g., if admin-specific read rules are added later for collections that don't require cross-document lookups).
- **Testing Tip:** When testing `leaveRequests` rules in the Playground, you must set the `resource.data` to include `employeeId` to simulate the document content. In the Playground UI, this is under "Simulated data" or "Resource" section.
- **No Impact on Cloud Functions:** Cloud Functions using the Admin SDK bypass all security rules. These rules only affect client-side (iOS app) Firestore reads.

### Project Structure Notes

After completion:

```
WorkLifeBalance/              (project root)
├── firestore/
│   ├── firestore.rules       (MODIFIED: deny-all replaced with RBAC read rules)
│   └── firestore.indexes.json (unchanged from Story 1-4)
├── firebase.json             (unchanged)
└── ...
```

### References

- [Firebase Security Rules: Conditions and Custom Claims](https://firebase.google.com/docs/firestore/security/rules-conditions#access_custom_claims)
- [Firebase Security Rules: Writing Conditions](https://firebase.google.com/docs/firestore/security/rules-conditions)
- [Firebase Rules Playground](https://firebase.google.com/docs/firestore/security/test-rules-emulator)
- [Firebase Custom Claims](https://firebase.google.com/docs/auth/admin/custom-claims)
- Story 1-4: Firestore Security Rules Baseline (predecessor)
- Story 2-1: Set User Role Cloud Function (dependency for custom claims)

## Dev Agent Record

### Agent Model Used
<!-- Fill in during implementation -->

### Completion Notes List
<!-- Fill in during implementation -->

### Change Log
<!-- Track changes during implementation -->

### File List
<!-- List all files created/modified -->
