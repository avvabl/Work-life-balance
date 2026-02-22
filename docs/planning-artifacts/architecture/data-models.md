## Data Models

### Firestore Document Schemas

**`users` collection:**

```
users/{userId}
├── uid: string                    // Firebase Auth UID
├── email: string                  // Company email
├── displayName: string            // Full name
├── role: string                   // "user" | "admin" | "superAdmin" (mirrored from Custom Claims)
├── assignedAdminId: string        // UID of assigned admin (null for superAdmins)
├── pairGroupId: string | null     // Reference to pairGroups document
├── sickDaysUsed: number           // Current year sick days consumed
├── sickDaysTotal: number          // Annual pool (default: 10)
├── lastPtoEndDate: timestamp | null  // Last day of most recent PTO (for cooldown calc)
├── isActive: boolean              // Account active/deactivated
├── createdAt: timestamp
└── updatedAt: timestamp
```

**`leaveRequests` collection:**

```
leaveRequests/{requestId}
├── employeeId: string             // UID of requesting employee
├── employeeName: string           // Denormalized for display
├── leaveType: string              // "pto" | "sick" | "paternal" | "maternal" | "bereavement"
├── status: string                 // "pending" | "approved" | "sentBack" | "withdrawn"
├── startDate: timestamp           // First day of leave
├── endDate: timestamp             // Last day of leave
├── businessDays: number           // Calculated business days (excl. weekends/holidays/EOY)
├── isPaid: boolean                // Paid or unpaid leave
├── submittedAt: timestamp         // Submission timestamp (for conflict resolution ordering)
├── submittedById: string          // UID of submitter (may differ from employee if admin submits on behalf)
├── reviewedById: string | null    // UID of approver/reviewer
├── reviewedAt: timestamp | null
├── reviewNote: string | null      // Context message when sent back
├── constraintWarnings: [          // Warnings captured at submission time
│   ├── type: string               // "pairConflict" | "cooldown" | "eventZone" | "sickPoolExceeded"
│   ├── message: string
│   └── severity: string           // "yellow" | "red"
│   ]
├── editHistory: [                 // Audit trail for modifications
│   ├── editedById: string
│   ├── editedAt: timestamp
│   ├── changes: string            // Description of what changed
│   ]
├── createdAt: timestamp
└── updatedAt: timestamp
```

**`pairGroups` collection:**

```
pairGroups/{groupId}
├── name: string                   // Display name (e.g., "Frontend Pair A")
├── memberIds: string[]            // Array of 2-3 user UIDs
├── createdAt: timestamp
└── updatedAt: timestamp
```

**`events` collection:**

```
events/{eventId}
├── name: string                   // Event name (e.g., "Q1 Kickoff")
├── startDate: timestamp           // Event start date
├── endDate: timestamp             // Event end date
├── yellowZoneStart: timestamp     // Auto-calculated: 1 week before event start
├── audienceType: string           // "all" | "specific"
├── audienceUserIds: string[]      // If "specific", targeted user UIDs
├── createdById: string            // Super Admin who created it
├── createdAt: timestamp
└── updatedAt: timestamp
```

**`holidays` collection:**

```
holidays/{holidayId}
├── name: string                   // Holiday name (e.g., "Independence Day")
├── date: timestamp                // Holiday date
├── isCustom: boolean              // false = US Federal (pre-loaded), true = custom added
├── createdAt: timestamp
└── updatedAt: timestamp
```

**`systemConfig` collection (single document):**

```
systemConfig/global
├── eoyBreakStart: timestamp       // EOY break start (default: ~Dec 18)
├── eoyBreakEnd: timestamp         // EOY break end (default: Dec 31)
├── specialLeaveDurations: {
│   ├── paternal: number           // Days (default configurable)
│   ├── maternal: number           // Days (default configurable)
│   └── bereavement: number        // Days (default configurable)
│   }
├── ptoCooldownDays: number        // Default: 60
├── ptoMaxBusinessDays: number     // Default: 10
├── sickDaysPerYear: number        // Default: 10
├── minSuperAdmins: number         // Default: 2
└── updatedAt: timestamp
```

**`notifications` subcollection (under users):**

```
users/{userId}/notifications/{notificationId}
├── type: string                   // "approved" | "sentBack" | "modified" | "withdrawn"
├── leaveRequestId: string         // Reference to the request
├── message: string                // Human-readable notification text
├── isRead: boolean
├── createdAt: timestamp
```
