## Database Schema

### Firestore Collections & Access Patterns

| Collection | Document Count (est.) | Read Pattern | Write Pattern |
|------------|----------------------|--------------|---------------|
| `users` | Tens | Frequent (dashboard, constraint checks) | Rare (onboarding, profile updates, sick day updates) |
| `leaveRequests` | Hundreds/year | Frequent (calendar, queue, history) | Moderate (submissions, approvals, edits) |
| `pairGroups` | ~5-15 | On constraint context load | Rare (config changes) |
| `events` | ~10-20/year | On constraint context load | Rare (Super Admin config) |
| `holidays` | ~15-20/year | On constraint context load | Rare (annual config) |
| `systemConfig` | 1 document | On constraint context load | Very rare |
| `users/{id}/notifications` | Moderate | On app open / foreground | On request state changes |

### Composite Indexes Required

```
leaveRequests:
  - employeeId ASC, startDate ASC          // Employee's leave history
  - employeeId ASC, status ASC             // Employee's pending/approved requests
  - status ASC, submittedAt ASC            // Admin approval queue ordered by submission time
  - startDate ASC, endDate ASC             // Calendar range queries
  - reviewedById ASC, status ASC           // Admin's review history

users:
  - assignedAdminId ASC, isActive ASC      // Admin's assigned team members
  - role ASC, isActive ASC                 // Role-based user lookups
```

### Firestore Security Rules

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // Users: read own profile, admins read assigned team, superAdmins read all
    match /users/{userId} {
      allow read: if isOwner(userId) || isAssignedAdmin(userId) || isSuperAdmin();
      allow write: if false; // All writes via Cloud Functions
    }

    // Leave Requests: read own, admins read team's, superAdmins read all
    match /leaveRequests/{requestId} {
      allow read: if isRequestOwner(requestId) || isAssignedAdminOfRequest(requestId) || isSuperAdmin();
      allow write: if false; // All writes via Cloud Functions
    }

    // Pair Groups: any authenticated user can read (needed for constraint context)
    match /pairGroups/{groupId} {
      allow read: if isAuthenticated();
      allow write: if false;
    }

    // Events: authenticated users read (filtered by audience in Cloud Functions)
    match /events/{eventId} {
      allow read: if isAuthenticated();
      allow write: if false;
    }

    // Holidays: any authenticated user can read
    match /holidays/{holidayId} {
      allow read: if isAuthenticated();
      allow write: if false;
    }

    // System Config: any authenticated user can read
    match /systemConfig/{docId} {
      allow read: if isAuthenticated();
      allow write: if false;
    }

    // Notifications: users read own only
    match /users/{userId}/notifications/{notificationId} {
      allow read: if isOwner(userId);
      allow write: if false;
    }
  }
}
```

**Key design decision:** All writes go through Cloud Functions — Security Rules block direct client writes entirely. This ensures every mutation passes through server-side constraint validation and business logic. Rules are a safety net for reads only.
