## Error Handling Strategy

### Guiding Principle

Errors are categorized by who needs to act — the user, the admin, or the developer. Every error has a clear path to resolution.

### Error Categories

| Category | Examples | Handling | User Sees |
|----------|----------|----------|-----------|
| **Validation Errors** | Invalid dates, missing fields, bad input | Cloud Function returns `invalid-argument` | Specific field-level message ("End date must be after start date") |
| **Business Rule Errors** | Insufficient role, not assigned admin, min super admin violation | Cloud Function returns `permission-denied` or `failed-precondition` | Clear explanation ("You don't have permission to edit this request") |
| **Constraint Warnings** | Pair conflict, cooldown active, event zone | Returned in success payload (not errors) | Yellow/red advisory badges — never blocks submission |
| **Not Found** | Request deleted, user deactivated | Cloud Function returns `not-found` | "This request is no longer available" |
| **Network Errors** | No connectivity, timeout | Firebase SDK retry + client catch | "Unable to connect. Check your internet and try again." |
| **Server Errors** | Cloud Function crash, Firestore outage | Cloud Function returns `internal` | "Something went wrong. Please try again." + logged for developer |
| **Auth Errors** | Expired token, revoked access | Firebase Auth SDK auto-refresh, fallback to re-login | Redirect to sign-in screen |

### Cloud Functions Error Pattern (TypeScript)

```typescript
// Standard error response from Callable Functions
import { HttpsError } from "firebase-functions/v2/https";

// Validation error
throw new HttpsError("invalid-argument", "End date must be after start date");

// Business rule error
throw new HttpsError("failed-precondition", "Cannot remove last Super Admin");

// Permission error
throw new HttpsError("permission-denied", "Only admins can approve requests");

// Success with constraint warnings (advisory — NOT errors)
return {
  success: true,
  requestId: "abc123",
  constraintWarnings: [
    { type: "pairConflict", message: "Dani has overlapping PTO", severity: "yellow" },
    { type: "eventZone", message: "Q1 Kickoff is Feb 24", severity: "yellow" }
  ]
};
```

### SwiftUI Error Handling Pattern (Swift)

```swift
// Service layer catches Firebase errors and maps to app-level errors
enum AppError: Error {
    case validation(String)           // Show inline on form
    case businessRule(String)         // Show alert with explanation
    case notFound(String)             // Navigate back + show message
    case network                      // Show retry banner
    case server                       // Show generic error + log
    case authExpired                  // Redirect to sign-in
}

// ViewModel handles errors consistently
@Observable
class LeaveRequestViewModel {
    var error: AppError?

    func submitRequest(_ request: LeaveRequest) async {
        do {
            let result = try await leaveRequestService.submit(request)
            // Handle success + constraint warnings
        } catch let appError as AppError {
            self.error = appError
        }
    }
}
```

### Error Display Patterns

| Error Type | UI Pattern |
|-----------|------------|
| Validation | Inline red text below the field |
| Business rule | Alert dialog with explanation |
| Constraint warning | Yellow/red badge on constraint panel (not an error state) |
| Network | Top banner: "No connection" with retry button |
| Server | Alert: "Something went wrong. Try again." |
| Auth expired | Full-screen redirect to sign-in |

### Logging Strategy

| What | Where | When |
|------|-------|------|
| Cloud Function errors | `functions.logger.error()` → Google Cloud Logging | Every `internal` error, every unexpected exception |
| Auth failures | `functions.logger.warn()` | Permission denied, token verification failures |
| Constraint evaluations | `functions.logger.info()` | Every submission (for debugging parity issues) |
| Client crashes | Firebase Crashlytics | Automatic |
| Client errors | `functions.logger.warn()` via a `logClientError` callable | Repeated network failures, unexpected states |
