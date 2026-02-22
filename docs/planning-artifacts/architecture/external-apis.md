## External APIs & Third-Party Services

### Firebase Services (Google-managed)

| Service | Usage | API/SDK | Auth Method |
|---------|-------|---------|-------------|
| Firebase Auth | User authentication, Google SSO, token management, Custom Claims | Firebase iOS SDK (`FirebaseAuth`) + Firebase Admin SDK (server) | OAuth 2.0 / Google Sign-In |
| Cloud Firestore | All data persistence | Firebase iOS SDK (`FirebaseFirestore`) + Firebase Admin SDK (server) | Firebase Auth token (auto) |
| Cloud Functions 2nd gen | All server-side business logic | Firebase iOS SDK (`FirebaseFunctions`) for callable invocation + `firebase-functions` for implementation | Firebase Auth token (auto via Callable) |
| Firebase Crashlytics | Client crash reporting | Firebase iOS SDK (`FirebaseCrashlytics`) | Automatic (no auth needed) |
| Firebase Hosting | Future web admin / static assets | Firebase CLI for deploy | Firebase CLI auth |
| Google Cloud Logging | Cloud Functions log storage and querying | `functions.logger` (automatic) | Google Cloud IAM |

### Google Sign-In Flow

```
iOS App                         Firebase Auth                    Google OAuth
  │                                  │                               │
  ├── User taps "Sign in" ──────────►│                               │
  │                                  ├── Redirect to Google ────────►│
  │                                  │                               ├── User authenticates
  │                                  │◄── Google ID token ───────────┤
  │                                  ├── Verify + create Firebase session
  │◄── Firebase ID token ───────────┤                               │
  │                                  │                               │
  ├── All subsequent requests ──────►│                               │
  │   include Firebase ID token      ├── Token verified via          │
  │                                  │   Admin SDK in Cloud Functions│
```

### No Other External APIs for MVP

The system is entirely self-contained within Firebase. Specifically:

| Commonly Expected Integration | Status | Reason |
|------------------------------|--------|--------|
| Email service (SendGrid, SES) | Not needed | No email notifications in MVP — in-app notifications only |
| Push notification service (APNs) | Not needed | Push notifications deferred to Phase 2 |
| Calendar integration (Apple Calendar) | Not needed | Deferred to Phase 3 |
| Payroll integration | Not needed | Deferred to Phase 4 |
| Analytics (Mixpanel, Amplitude) | Not needed | Firebase Analytics is free and built-in |
| Error tracking (Sentry, Datadog) | Not needed | Firebase Crashlytics + Cloud Logging covers this |

### Phase 2+ External APIs (future reference)

| Phase | Service | Purpose |
|-------|---------|---------|
| Phase 2 | Apple Push Notification Service (APNs) | Push notifications via Firebase Cloud Messaging |
| Phase 2 | Sign in with Apple | Additional SSO option |
| Phase 3 | Apple EventKit API | Export approved leave to Apple Calendar |
| Phase 3 | SiriKit | Voice queries for leave balances |
| Phase 4 | Payroll APIs (TBD) | Payroll system integration |

### API Key / Secret Management

| Secret | Storage Location | Access |
|--------|-----------------|--------|
| Firebase project config (iOS) | `GoogleService-Info.plist` (checked into repo — safe, contains only project identifiers) | Client app |
| Google OAuth Client ID | Firebase Console (auto-configured) | Firebase Auth SDK |
| Firebase Admin SDK credentials | Auto-injected in Cloud Functions runtime (no manual key management) | Cloud Functions |
| Firebase CLI token | GitHub Actions secret (`FIREBASE_TOKEN`) | CI/CD only |

**Key architectural benefit:** By using Firebase Callable Functions, there are no API keys to manage between client and server. The Firebase SDK handles authentication automatically. There's no API gateway, no CORS configuration, no manual token passing.
