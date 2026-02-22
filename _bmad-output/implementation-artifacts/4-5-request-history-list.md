# Story 4.5: Request History List

Status: ready-for-dev

## Story

As an employee,
I want to see a list of all my leave requests with their current status on my dashboard,
so that I can track the state of every request I've submitted without contacting my admin.

## Acceptance Criteria (BDD)

### AC1: All Employee Requests Listed
**Given** the constraint context is loaded
**When** `DashboardView` renders
**Then** a list shows all leave requests for the current user
**And** requests are ordered by `submittedAt` descending (most recent first)

### AC2: Each Request Row Shows Required Fields
**Given** a request is displayed in the list
**Then** each row shows:
- Leave type (PTO / Sick / Paternal / Maternal / Bereavement)
- Date range (formatted as "MMM d – MMM d, yyyy" or "MMM d, yyyy" for single-day)
- Business day count (e.g., "5 business days")
- Status badge (pending / approved / sentBack / withdrawn)

### AC3: Status Badge Color Coding
**Given** a request row is rendered
**Then** the status badge color reflects status:
- `pending` → yellow/orange badge
- `approved` → green badge
- `sentBack` → red badge
- `withdrawn` → gray badge

### AC4: Empty State When No Requests
**Given** the user has submitted no leave requests
**When** the history section renders
**Then** `EmptyStateView` is shown with the message "No leave requests yet"
**And** a "Request Leave" button is shown that navigates to the leave request form

### AC5: Requests Loaded via Firestore Query
**Given** the dashboard loads
**When** `DashboardViewModel.loadRequestHistory()` is called
**Then** a Firestore query on `leaveRequests` is executed with:
- `where("employeeId", "==", currentUser.uid)`
- `orderBy("submittedAt", descending: true)`
**And** results are stored in `DashboardViewModel.requestHistory: [LeaveRequest]`

### AC6: Request Rows Are Not Interactive in This Story
**Given** the request history list renders
**Then** tapping a row has no action (navigation to request detail is a future story)
**And** no disclosure indicator is shown

### AC7: Date Formatting
**Given** a request has `startDate == endDate` (single day)
**Then** the date displays as "MMM d, yyyy" (e.g., "Mar 5, 2026")
**Given** a request spans multiple days
**Then** the date displays as "MMM d – MMM d, yyyy" (e.g., "Mar 2 – Mar 6, 2026")
**And** if start and end are in the same month, abbreviate to "Mar 2–6, 2026"

## Tasks / Subtasks

- [ ] Task 1: Add request history to `DashboardViewModel` (AC: 1, 5)
  - [ ] 1.1: Add to `DashboardViewModel.swift`:
    ```swift
    var requestHistory: [LeaveRequest] = []
    var isLoadingHistory: Bool = false

    func loadRequestHistory() async {
        guard let userId = AuthService.shared.currentUser?.uid else { return }
        isLoadingHistory = true
        do {
            requestHistory = try await LeaveRequestService.shared.fetchRequestHistory(
                for: userId
            )
        } catch {
            // Non-critical: history load failure should not block dashboard
            // Log error via Crashlytics but don't surface to user
        }
        isLoadingHistory = false
    }
    ```
  - [ ] 1.2: Call `loadRequestHistory()` inside `loadDashboard()` after context fetch completes:
    ```swift
    func loadDashboard() async {
        isLoading = true
        errorMessage = nil
        async let context = constraintContextService.getConstraintContext()
        async let history = fetchHistoryInternal() // or call loadRequestHistory separately
        // ... assign results
        isLoading = false
    }
    ```
    Note: Run constraint context and request history fetches in parallel using `async let` for performance.

- [ ] Task 2: Add `fetchRequestHistory(for:)` to `LeaveRequestService` (AC: 5)
  - [ ] 2.1: Add to `ios/WorkLifeBalance/Services/LeaveRequestService.swift`:
    ```swift
    func fetchRequestHistory(for userId: String) async throws -> [LeaveRequest] {
        let db = Firestore.firestore()
        let snapshot = try await db.collection("leaveRequests")
            .whereField("employeeId", isEqualTo: userId)
            .order(by: "submittedAt", descending: true)
            .getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: LeaveRequest.self) }
    }
    ```
  - [ ] 2.2: Verify the `leaveRequests` composite index for `employeeId ASC, submittedAt DESC` exists in `firestore/firestore.indexes.json`. [Source: docs/planning-artifacts/architecture/database-schema.md#Composite Indexes]

- [ ] Task 3: Create request row view (AC: 2, 3, 6, 7)
  - [ ] 3.1: Create a private `RequestHistoryRow` view within `DashboardView.swift` (or extract to a separate file if it grows beyond 60 lines):
    ```swift
    private struct RequestHistoryRow: View {
        let request: LeaveRequest

        var body: some View {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(request.leaveType.displayName)
                        .font(.headline)
                    Spacer()
                    StatusBadge(status: request.status)
                }
                Text(formattedDateRange)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("\(request.businessDays) business days")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }

        private var formattedDateRange: String {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            let yearFormatter = DateFormatter()
            yearFormatter.dateFormat = "MMM d, yyyy"

            if Calendar.current.isDate(request.startDate, inSameDayAs: request.endDate) {
                return yearFormatter.string(from: request.startDate)
            }
            let start = formatter.string(from: request.startDate)
            let end = yearFormatter.string(from: request.endDate)
            return "\(start) – \(end)"
        }
    }
    ```
  - [ ] 3.2: Create `StatusBadge` view (can be reused in admin queue in Epic 7):
    ```swift
    struct StatusBadge: View {
        let status: String // "pending" | "approved" | "sentBack" | "withdrawn"

        private var label: String {
            switch status {
            case "pending": return "Pending"
            case "approved": return "Approved"
            case "sentBack": return "Sent Back"
            case "withdrawn": return "Withdrawn"
            default: return status.capitalized
            }
        }

        private var color: Color {
            switch status {
            case "pending": return .orange
            case "approved": return .green
            case "sentBack": return .red
            case "withdrawn": return .gray
            default: return .gray
            }
        }

        var body: some View {
            Text(label)
                .font(.caption)
                .fontWeight(.semibold)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(color.opacity(0.15))
                .foregroundStyle(color)
                .clipShape(Capsule())
        }
    }
    ```

- [ ] Task 4: Add request history section to `DashboardView` (AC: 1, 4)
  - [ ] 4.1: Add to `dashboardContent` in `DashboardView.swift` below cooldown timer:
    ```swift
    VStack(alignment: .leading, spacing: 8) {
        Text("My Requests")
            .font(.title3)
            .fontWeight(.semibold)

        if viewModel.requestHistory.isEmpty && !viewModel.isLoadingHistory {
            EmptyStateView(message: "No leave requests yet") {
                // Navigation to leave request form — stubbed, wired in Epic 5
            }
        } else {
            LazyVStack(spacing: 0) {
                ForEach(viewModel.requestHistory) { request in
                    RequestHistoryRow(request: request)
                    Divider()
                }
            }
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    ```

## Dev Notes

- **Firestore direct read (not Callable Function):** The request history list uses direct Firestore SDK reads (not a Callable Function), because reading is controlled by Firestore Security Rules which allow employees to read their own requests. No server-side business logic is required for a read. [Source: docs/planning-artifacts/architecture/database-schema.md#Firestore Security Rules — leaveRequests]
- **`async let` parallelism:** The `loadDashboard()` in Story 4.1 should use `async let` to fetch constraint context and request history concurrently rather than sequentially. This reduces perceived load time.
- **`StatusBadge` reuse:** This component will be reused in the Admin Approval Queue (Epic 7). Place it in `Views/Shared/` rather than inline if the project already has shared view patterns. Check `Views/Shared/WarningBadgeView.swift` for precedent.
- **`LeaveType.displayName`:** The `LeaveType` enum (in `LeaveRequest.swift`) should provide a `displayName` computed property: e.g., `.pto → "PTO"`, `.sick → "Sick"`, `.paternal → "Paternal"`, `.maternal → "Maternal"`, `.bereavement → "Bereavement"`. Add this if it doesn't exist.
- **History load failure is non-critical:** If `fetchRequestHistory` throws, do NOT show `ErrorBannerView` (that is reserved for the critical context load failure in Story 4.1). Instead, log the error silently (via Crashlytics) and render the empty state. The constraint context is the more important failure path.
- **Composite index:** The `leaveRequests: employeeId ASC, submittedAt ASC` index is defined in the architecture. Verify `firestore.indexes.json` includes this index. If missing, add it before testing in a non-emulator environment.
- **`Codable` decoding:** `LeaveRequest` in `Models/LeaveRequest.swift` must conform to `Codable` for `data(as: LeaveRequest.self)` to work. Verify all fields (especially `Timestamp` → `Date` mapping for Firestore) are correctly handled using `@DocumentID` and `Firestore.Decoder`.

### Project Structure Notes

After this story:
```
ios/WorkLifeBalance/
├── ViewModels/
│   └── DashboardViewModel.swift          # MODIFIED (adds requestHistory, loadRequestHistory)
├── Services/
│   └── LeaveRequestService.swift         # MODIFIED (adds fetchRequestHistory)
├── Views/
│   └── Dashboard/
│       └── DashboardView.swift           # MODIFIED (adds RequestHistoryRow, history section)
│   └── Shared/
│       └── StatusBadge.swift             # NEW (if extracted to shared)
```

### References

- [Source: docs/planning-artifacts/prd/functional-requirements.md#FR17]
- [Source: docs/planning-artifacts/architecture/data-models.md#leaveRequests — employeeId, status, startDate, endDate, businessDays, submittedAt]
- [Source: docs/planning-artifacts/architecture/database-schema.md#Composite Indexes — employeeId ASC, submittedAt ASC]
- [Source: docs/planning-artifacts/architecture/database-schema.md#Firestore Security Rules — leaveRequests]
- [Source: docs/planning-artifacts/architecture/source-tree.md#Services/LeaveRequestService.swift, Views/Shared]

## Dev Agent Record

### Agent Model Used

### Completion Notes List

### Change Log

### File List
