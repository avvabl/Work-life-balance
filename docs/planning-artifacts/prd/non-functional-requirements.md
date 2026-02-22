# Non-Functional Requirements

## Performance

- **NFR1:** Constraint engine calculations (pair group checks, cooldown validation, business day counting, event yellow zone detection) complete in under 200ms
- **NFR2:** Approval queue loads with full constraint status in under 1 second
- **NFR3:** Calendar view renders with all leave data, events, and holidays in under 1 second
- **NFR4:** Dashboard eligibility status, sick day balance, and cooldown timer display on app launch in under 500ms
- **NFR5:** Leave request submission completes (submitted and confirmed) in under 1 second

## Security

- **NFR6:** All data transmitted over HTTPS (TLS 1.2+)
- **NFR7:** Google SSO tokens stored securely in device Keychain
- **NFR8:** Role-based access control enforced server-side — users cannot access admin or super admin endpoints regardless of client-side state
- **NFR9:** Session tokens expire after a reasonable inactivity period, requiring re-authentication via Google SSO

## Reliability

- **NFR10:** System available during business hours (Monday–Friday, core working hours) with planned maintenance outside business hours
- **NFR11:** No data loss — submitted requests, approvals, and edits are durably persisted before confirmation is shown to the user
- **NFR12:** Graceful error handling — if the backend is unreachable, the app displays a clear error state rather than crashing or showing stale data as current
