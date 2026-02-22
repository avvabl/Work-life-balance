## Source Tree

### Monorepo Structure

```
WorkLifeBalance/
├── ios/                                    # SwiftUI Client Application
│   ├── WorkLifeBalance.xcodeproj/
│   ├── WorkLifeBalance/
│   │   ├── App/
│   │   │   ├── WorkLifeBalanceApp.swift          # @main entry point, Firebase init
│   │   │   ├── AppDelegate.swift                  # Firebase configure, Google Sign-In setup
│   │   │   └── ContentView.swift                  # Root view (auth gate → tab/split navigation)
│   │   │
│   │   ├── Models/
│   │   │   ├── User.swift                         # User data model
│   │   │   ├── LeaveRequest.swift                 # Leave request model + LeaveType enum
│   │   │   ├── PairGroup.swift                    # Pair group model
│   │   │   ├── Event.swift                        # Company event model
│   │   │   ├── Holiday.swift                      # Holiday model
│   │   │   ├── SystemConfig.swift                 # System configuration model
│   │   │   ├── ConstraintWarning.swift            # Warning model (type, message, severity)
│   │   │   ├── ConstraintContext.swift             # Full constraint context payload
│   │   │   ├── AppNotification.swift              # In-app notification model
│   │   │   └── AppError.swift                     # App-level error enum
│   │   │
│   │   ├── Services/
│   │   │   ├── AuthService.swift                  # Firebase Auth + Google SSO
│   │   │   ├── LeaveRequestService.swift          # Submit, approve, send back, edit, withdraw
│   │   │   ├── ConstraintContextService.swift     # Fetch constraint context payload
│   │   │   ├── CalendarService.swift              # Calendar data queries
│   │   │   ├── AdminService.swift                 # Admin queue, team management
│   │   │   ├── ConfigService.swift                # System config, holidays, events, pair groups
│   │   │   ├── NotificationService.swift          # In-app notification reads
│   │   │   └── UserService.swift                  # User profile, CRUD (Super Admin)
│   │   │
│   │   ├── ConstraintEngine/
│   │   │   ├── ConstraintEngine.swift             # Main evaluator — runs all checks
│   │   │   ├── BusinessDayCalculator.swift        # Weekends, holidays, EOY exclusion
│   │   │   ├── CooldownChecker.swift              # 60-day PTO cooldown logic
│   │   │   ├── PairGroupResolver.swift            # Pair overlap detection
│   │   │   ├── EventZoneChecker.swift             # Yellow zone evaluation
│   │   │   ├── SickDayPoolChecker.swift           # Sick day pool tracking
│   │   │   └── SpecialLeaveDurationChecker.swift  # Default duration + extension logic
│   │   │
│   │   ├── ViewModels/
│   │   │   ├── AuthViewModel.swift                # Sign-in/out state
│   │   │   ├── DashboardViewModel.swift           # Eligibility, balances, cooldown timer
│   │   │   ├── LeaveRequestViewModel.swift        # Submit + edit request flow
│   │   │   ├── ApprovalQueueViewModel.swift       # Admin pending request queue
│   │   │   ├── CalendarViewModel.swift            # Monthly calendar data
│   │   │   ├── NotificationViewModel.swift        # Notification list + read state
│   │   │   ├── UserManagementViewModel.swift      # Super Admin user CRUD
│   │   │   ├── PairGroupViewModel.swift           # Super Admin pair group management
│   │   │   ├── EventViewModel.swift               # Super Admin event management
│   │   │   └── HolidayViewModel.swift             # Super Admin holiday management
│   │   │
│   │   ├── Views/
│   │   │   ├── Auth/
│   │   │   │   └── SignInView.swift               # Google SSO sign-in screen
│   │   │   │
│   │   │   ├── Dashboard/
│   │   │   │   ├── DashboardView.swift            # Main employee dashboard
│   │   │   │   ├── EligibilityBadge.swift         # Green/red eligibility indicator
│   │   │   │   ├── CooldownTimerView.swift        # Days until PTO eligible
│   │   │   │   └── SickDayBalanceView.swift       # X/10 sick days remaining
│   │   │   │
│   │   │   ├── LeaveRequest/
│   │   │   │   ├── LeaveRequestFormView.swift     # Leave type selection + submission
│   │   │   │   ├── SmartDatePickerView.swift      # Constraint-aware date picker
│   │   │   │   ├── ConstraintPanelView.swift      # Live warning display panel
│   │   │   │   ├── LeaveTypePickerView.swift      # PTO/Sick/Paternal/Maternal/Bereavement
│   │   │   │   └── RequestDetailView.swift        # View/edit existing request
│   │   │   │
│   │   │   ├── Calendar/
│   │   │   │   ├── CalendarView.swift             # Monthly team calendar
│   │   │   │   ├── CalendarDayCell.swift          # Individual day cell (leave, events, holidays)
│   │   │   │   └── CalendarLegendView.swift       # Color legend (approved, pending, events, holidays)
│   │   │   │
│   │   │   ├── Approval/
│   │   │   │   ├── ApprovalQueueView.swift        # Admin pending request list
│   │   │   │   ├── RequestReviewView.swift        # Review detail with approve/send back/edit
│   │   │   │   ├── ConflictComparisonView.swift   # Side-by-side pair conflict view
│   │   │   │   └── SendBackFormView.swift         # Context message for send-back
│   │   │   │
│   │   │   ├── Admin/
│   │   │   │   ├── AdminSettingsView.swift        # Super Admin config hub
│   │   │   │   ├── UserManagementView.swift       # Create/edit/deactivate users
│   │   │   │   ├── PairGroupManagementView.swift  # Create/edit/delete pair groups
│   │   │   │   ├── EventManagementView.swift      # Create/edit/delete events
│   │   │   │   ├── HolidayManagementView.swift    # Manage holidays
│   │   │   │   └── SystemConfigView.swift         # EOY break, special leave durations, etc.
│   │   │   │
│   │   │   ├── Notifications/
│   │   │   │   └── NotificationListView.swift     # In-app notification feed
│   │   │   │
│   │   │   └── Shared/
│   │   │       ├── LoadingView.swift              # Reusable loading spinner
│   │   │       ├── ErrorBannerView.swift          # Network error top banner
│   │   │       ├── EmptyStateView.swift           # Empty list states
│   │   │       └── WarningBadgeView.swift         # Yellow/red constraint warning badge
│   │   │
│   │   ├── Navigation/
│   │   │   ├── AppTabView.swift                   # iOS tab navigation (Dashboard, Calendar, Requests, Settings)
│   │   │   ├── AppSplitView.swift                 # iPadOS sidebar navigation
│   │   │   └── AppRouter.swift                    # Programmatic navigation coordinator
│   │   │
│   │   ├── Extensions/
│   │   │   ├── Date+BusinessDays.swift            # Date utility extensions
│   │   │   ├── Color+Theme.swift                  # App color palette
│   │   │   └── View+ErrorHandling.swift           # Error display modifiers
│   │   │
│   │   ├── Resources/
│   │   │   ├── Assets.xcassets/                   # App icons, colors, images
│   │   │   └── GoogleService-Info.plist           # Firebase project config
│   │   │
│   │   └── Preview Content/
│   │       └── PreviewData.swift                  # Mock data for SwiftUI previews
│   │
│   └── WorkLifeBalanceTests/
│       ├── ConstraintEngine/
│       │   ├── BusinessDayCalculatorTests.swift
│       │   ├── CooldownCheckerTests.swift
│       │   ├── PairGroupResolverTests.swift
│       │   ├── EventZoneCheckerTests.swift
│       │   ├── SickDayPoolCheckerTests.swift
│       │   └── SpecialLeaveDurationCheckerTests.swift
│       ├── ViewModels/
│       │   ├── DashboardViewModelTests.swift
│       │   ├── LeaveRequestViewModelTests.swift
│       │   └── ApprovalQueueViewModelTests.swift
│       └── Services/
│           └── LeaveRequestServiceTests.swift
│
├── functions/                              # Firebase Cloud Functions (TypeScript)
│   ├── src/
│   │   ├── index.ts                       # Function exports entry point
│   │   │
│   │   ├── callable/
│   │   │   ├── leave-requests/
│   │   │   │   ├── submit-leave-request.ts
│   │   │   │   ├── approve-leave-request.ts
│   │   │   │   ├── send-back-leave-request.ts
│   │   │   │   ├── edit-leave-request.ts
│   │   │   │   ├── withdraw-leave-request.ts
│   │   │   │   └── submit-on-behalf.ts
│   │   │   ├── constraints/
│   │   │   │   └── get-constraint-context.ts
│   │   │   ├── users/
│   │   │   │   ├── create-user.ts
│   │   │   │   ├── update-user.ts
│   │   │   │   └── deactivate-user.ts
│   │   │   ├── config/
│   │   │   │   ├── update-holidays.ts
│   │   │   │   ├── update-eoy-break.ts
│   │   │   │   ├── update-events.ts
│   │   │   │   ├── update-pair-groups.ts
│   │   │   │   └── update-special-leave-durations.ts
│   │   │   └── notifications/
│   │   │       └── mark-notifications-read.ts
│   │   │
│   │   ├── scheduled/
│   │   │   └── year-boundary-reset.ts     # Jan 1 sick pool reset + holiday preload
│   │   │
│   │   ├── constraint-engine/
│   │   │   ├── constraint-engine.ts       # Main evaluator
│   │   │   ├── business-day-calculator.ts
│   │   │   ├── cooldown-checker.ts
│   │   │   ├── pair-group-resolver.ts
│   │   │   ├── event-zone-checker.ts
│   │   │   ├── sick-day-pool-checker.ts
│   │   │   └── special-leave-duration-checker.ts
│   │   │
│   │   ├── auth/
│   │   │   ├── verify-auth.ts             # Token verification middleware
│   │   │   └── verify-role.ts             # Role-based permission checks
│   │   │
│   │   ├── models/
│   │   │   ├── leave-request.ts           # LeaveRequest type + LeaveType enum
│   │   │   ├── user.ts                    # User type + UserRole enum
│   │   │   ├── constraint-warning.ts      # ConstraintWarning type
│   │   │   ├── constraint-context.ts      # ConstraintContext type
│   │   │   ├── event.ts                   # Event type
│   │   │   ├── holiday.ts                 # Holiday type
│   │   │   ├── pair-group.ts              # PairGroup type
│   │   │   └── system-config.ts           # SystemConfig type
│   │   │
│   │   ├── services/
│   │   │   ├── notification-service.ts    # Create in-app notifications
│   │   │   └── user-service.ts            # Custom Claims management
│   │   │
│   │   └── utils/
│   │       ├── date-utils.ts              # Date formatting, comparison helpers
│   │       └── firestore-helpers.ts       # Common Firestore query patterns
│   │
│   ├── test/
│   │   ├── constraint-engine/
│   │   │   ├── business-day-calculator.test.ts
│   │   │   ├── cooldown-checker.test.ts
│   │   │   ├── pair-group-resolver.test.ts
│   │   │   ├── event-zone-checker.test.ts
│   │   │   ├── sick-day-pool-checker.test.ts
│   │   │   └── special-leave-duration-checker.test.ts
│   │   ├── callable/
│   │   │   ├── submit-leave-request.test.ts
│   │   │   ├── approve-leave-request.test.ts
│   │   │   └── edit-leave-request.test.ts
│   │   └── fixtures/
│   │       └── test-data.ts               # Shared test scenarios for constraint parity
│   │
│   ├── package.json
│   ├── tsconfig.json
│   ├── .eslintrc.json
│   └── .prettierrc
│
├── firestore/
│   ├── firestore.rules                    # Firestore Security Rules
│   └── firestore.indexes.json            # Composite index definitions
│
├── shared-test-scenarios/                 # Constraint parity test cases
│   └── constraint-scenarios.json          # Same inputs/expected outputs for Swift + TypeScript
│
├── .github/
│   └── workflows/
│       ├── deploy-functions.yml           # CI/CD: lint, test, deploy Cloud Functions
│       └── test-functions.yml             # PR check: lint + test only
│
├── firebase.json                          # Firebase project config (functions, firestore, hosting)
├── .firebaserc                            # Firebase project aliases (dev, prod)
├── .gitignore
└── README.md
```

### Key Structural Decisions

| Decision | Rationale |
|----------|-----------|
| `ios/` and `functions/` at root | Clear separation of client and backend codebases |
| `ConstraintEngine/` as isolated module in both | No Firebase dependencies in Swift version, testable independently, enforces parity |
| `callable/` organized by domain | Each callable function is a single file — easy to find, easy to review |
| `shared-test-scenarios/` at root | JSON test cases consumed by both Swift XCTest and TypeScript Jest to verify constraint engine parity |
| `firestore/` at root | Security rules and indexes versioned alongside code |
| Models mirror across codebases | `models/` in both `ios/` and `functions/` — same data shapes in Swift structs and TypeScript types |
| Tests co-located with source structure | Test directories mirror source directories in both codebases |
