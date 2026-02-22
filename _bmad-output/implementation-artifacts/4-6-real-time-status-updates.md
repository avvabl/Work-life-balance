# Story 4.6: Real-Time Status Updates

Status: ready-for-dev

## Story

As an employee,
I want my dashboard to update in real time when my leave request status changes,
so that I see approval or send-back notifications reflected immediately without needing to manually refresh.

## Acceptance Criteria (BDD)

### AC1: Firestore Listener Established on Dashboard Appear
**Given** `DashboardView` has appeared and the user is authenticated
**When** `DashboardViewModel.startListeningForRequestUpdates()` is called
**Then** a Firestore `addSnapshotListener` is set up on `leaveRequests`
**With** filter: `whereField("employeeId", "==", currentUser.uid)`
**And** the listener fires with the initial dataset immediately

### AC2: Request Status Change Updates the List in Real Time
**Given** the Firestore listener is active
**When** an admin approves, sends back, or modifies one of the employee's requests
**Then** `DashboardViewModel.requestHistory` is updated with the new document data
**And** the UI re-renders to reflect the new status without any user action

### AC3: Listener Torn Down When Dashboard Disappears
**Given** the Firestore listener is active
**When** the user navigates away from the dashboard (e.g., switches tab)
**Then** the listener is removed via `listenerRegistration.remove()`
**And** no Firestore reads occur while the view is off-screen

### AC4: Listener Restarted on Dashboard Re-appear
**Given** the listener was torn down (AC3)
**When** the user returns to the dashboard tab
**Then** `startListeningForRequestUpdates()` is called again
**And** the listener resumes delivering real-time updates

### AC5: Listener Error Handling
**Given** the Firestore listener encounters an error (network loss, permission denial)
**When** the error callback fires
**Then** `DashboardViewModel.errorMessage` is set with a descriptive message
**And** `ErrorBannerView` is shown with a retry option that calls `loadDashboard()`
**And** the listener is not left in an indeterminate state

### AC6: New Request Submitted Appears in List
**Given** the Firestore listener is active
**When** the user submits a new leave request (from Epic 5)
**Then** the new request document triggers a snapshot update
**And** it appears at the top of `requestHistory` (ordered by `submittedAt` descending)
**Without** any manual refresh required

### AC7: No Duplicate Listeners
**Given** `DashboardView` might trigger `onAppear` multiple times (SwiftUI lifecycle edge cases)
**When** `startListeningForRequestUpdates()` is called while a listener is already active
**Then** the existing listener is removed before starting a new one
**And** only one active listener exists at any time

## Tasks / Subtasks

- [ ] Task 1: Add Firestore listener management to `DashboardViewModel` (AC: 1, 3, 4, 7)
  - [ ] 1.1: Add listener lifecycle to `DashboardViewModel.swift`:
    ```swift
    import FirebaseFirestore

    @Observable
    final class DashboardViewModel {
        // ... existing properties ...

        private var listenerRegistration: ListenerRegistration?

        func startListeningForRequestUpdates() {
            // Guard against duplicate listeners
            listenerRegistration?.remove()

            guard let userId = AuthService.shared.currentUser?.uid else { return }
            let db = Firestore.firestore()

            listenerRegistration = db.collection("leaveRequests")
                .whereField("employeeId", isEqualTo: userId)
                .order(by: "submittedAt", descending: true)
                .addSnapshotListener { [weak self] snapshot, error in
                    guard let self else { return }
                    if let error {
                        self.errorMessage = error.localizedDescription
                        return
                    }
                    guard let snapshot else { return }
                    self.requestHistory = snapshot.documents.compactMap {
                        try? $0.data(as: LeaveRequest.self)
                    }
                }
        }

        func stopListening() {
            listenerRegistration?.remove()
            listenerRegistration = nil
        }
    }
    ```
  - [ ] 1.2: Remove the one-shot `loadRequestHistory()` async method added in Story 4.5 **or** keep it as the initial fetch while also setting up the listener. Decide: if the listener fires immediately with existing data (it does), the one-shot fetch is redundant. Remove it and use the listener as the sole source of request history data.

- [ ] Task 2: Wire listener start/stop to `DashboardView` lifecycle (AC: 1, 3, 4)
  - [ ] 2.1: Update `DashboardView.swift`:
    ```swift
    var body: some View {
        NavigationStack {
            // ... existing content ...
        }
        .task { await viewModel.loadDashboard() }
        .onAppear {
            viewModel.startListeningForRequestUpdates()
        }
        .onDisappear {
            viewModel.stopListening()
        }
    }
    ```
  - [ ] 2.2: Note: `.task` and `.onAppear` both fire on first appear. Order is: `.onAppear` fires synchronously, `.task` launches async work. Both are appropriate for their respective operations (sync listener start, async context fetch).

- [ ] Task 3: Handle listener error state (AC: 5)
  - [ ] 3.1: The `errorMessage` property and `ErrorBannerView` are already wired in Story 4.1. No additional UI changes are needed — only ensure the listener error callback sets `errorMessage` on the `@MainActor`/main thread.
  - [ ] 3.2: Since `@Observable` properties must be mutated on the main thread, use `Task { @MainActor in ... }` inside the listener callback if needed:
    ```swift
    listenerRegistration = db.collection("leaveRequests")
        // ...
        .addSnapshotListener { [weak self] snapshot, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let error {
                    self.errorMessage = error.localizedDescription
                    return
                }
                self.requestHistory = snapshot?.documents.compactMap {
                    try? $0.data(as: LeaveRequest.self)
                } ?? []
            }
        }
    ```

- [ ] Task 4: Verify listener index (AC: 1, 6)
  - [ ] 4.1: The `addSnapshotListener` uses the same query as the one-shot fetch in Story 4.5: `employeeId == uid, orderBy submittedAt descending`. The composite index `employeeId ASC, submittedAt ASC` defined in the architecture covers this query. Verify it is present in `firestore/firestore.indexes.json`.
  - [ ] 4.2: Test in Firebase Emulator Suite: submit a request via the Callable Function and observe the snapshot listener fires within 1-2 seconds on the client.

## Dev Notes

- **`ListenerRegistration` lifecycle is critical:** Forgetting to call `.remove()` on `ListenerRegistration` causes memory leaks and unnecessary Firestore reads. The `onDisappear` pattern in Task 2 handles this for tab switching. However, if `DashboardView` is embedded in a `NavigationStack` and the user navigates deeper (future stories), `onDisappear` will also fire and tear down the listener. This is acceptable — the listener restarts when the user pops back. [Source: Firebase iOS SDK behavior]
- **`@MainActor` isolation for `@Observable`:** The `@Observable` macro in Swift 5.9+ does NOT automatically enforce main thread mutation. When updating `requestHistory` from a Firestore callback (which fires on an arbitrary thread), wrap in `Task { @MainActor in ... }` to prevent data race warnings. [Source: docs/planning-artifacts/architecture/tech-stack.md#State Management]
- **Listener vs. one-shot fetch:** The Firestore snapshot listener fires immediately with cached/server data, making the one-shot `fetchRequestHistory` from Story 4.5 redundant when the listener is active. Remove the one-shot method or keep it only for the initial offline-first scenario where the listener may not have fired yet.
- **`[weak self]` in closures:** Always use `[weak self]` in Firestore listener callbacks to avoid retaining `DashboardViewModel` after the view is dismissed.
- **Offline behavior:** Firestore's local persistence (enabled by default in the Firebase iOS SDK) means the listener may fire with cached data before network data arrives. This is acceptable — the list shows last-known state immediately, then updates from network.
- **No auth re-check in listener:** The Firestore Security Rules enforce that `employeeId == currentUser.uid`. If auth state changes while listening, the listener will fail (AC5 error path). This is an edge case handled by the global `AuthViewModel` which should route back to `SignInView` on sign-out.

### Project Structure Notes

After this story:
```
ios/WorkLifeBalance/
├── ViewModels/
│   └── DashboardViewModel.swift          # MODIFIED (adds listener start/stop, Task @MainActor pattern)
├── Views/
│   └── Dashboard/
│       └── DashboardView.swift           # MODIFIED (adds onAppear/onDisappear lifecycle hooks)
```

No new files are created in this story — all changes are to existing files from Stories 4.1 and 4.5.

### References

- [Source: docs/planning-artifacts/prd/functional-requirements.md#FR17 — "Request status updates in real-time via Firestore listeners"]
- [Source: docs/planning-artifacts/architecture/data-models.md#leaveRequests — employeeId, status, submittedAt]
- [Source: docs/planning-artifacts/architecture/database-schema.md#Composite Indexes — leaveRequests employeeId, submittedAt]
- [Source: docs/planning-artifacts/architecture/high-level-architecture.md — Firestore listener on Admin's device → pending request appears in queue]
- [Source: docs/planning-artifacts/architecture/tech-stack.md#firebase-ios-sdk 12.9.0]

## Dev Agent Record

### Agent Model Used

### Completion Notes List

### Change Log

### File List
