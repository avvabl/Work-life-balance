## Core Architectural Decisions

### Decision Priority Analysis

**Critical Decisions (Block Implementation):**
- Firestore data modeling (moderate denormalization)
- RBAC via Firebase Custom Claims
- Callable Functions as API pattern
- MVVM with @Observable for SwiftUI architecture
- Server-authoritative constraint validation

**Important Decisions (Shape Architecture):**
- Repository pattern service layer
- Pure Swift constraint engine module (client-side)
- Dual-environment Firebase projects
- GitHub Actions CI/CD

**Deferred Decisions (Post-MVP):**
- Xcode Cloud / Fastlane for automated iOS builds
- Custom rate limiting
- Additional encryption beyond Firebase defaults
- Offline-first architecture (Phase 2)

### Data Architecture

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Database | Cloud Firestore | Selected in starter evaluation — NoSQL document DB, Firebase-native |
| Data modeling | Moderate denormalization | Main collections (users, leaveRequests, events, holidays, pairGroups, config) with selective duplication for read performance. Maintainable at small scale |
| Validation | Dual-layer | Server-side in Cloud Functions (authoritative), Firestore Security Rules (safety net), client-side Swift (advisory UX) |
| Caching | Firestore SDK built-in | Automatic offline caching. Constraint-context payload fetched on app foreground and after submissions |
| Migrations | Manual Firestore scripts | No schema migrations needed (schemaless). Data shape changes handled via Cloud Functions migration scripts when needed |

### Authentication & Security

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Auth provider | Firebase Auth + Google SSO | Handles OAuth flow, token management, and refresh automatically |
| RBAC | Firebase Custom Claims | Roles (user/admin/superAdmin) stored on auth token. Readable by Cloud Functions and Security Rules without extra DB reads |
| Security Rules | Defense-in-depth | Rules enforce role-based access. All writes go through Cloud Functions for constraint validation. Rules are the safety net |
| Admin assignments | Firestore document | Admin-to-team-member mapping stored in Firestore (custom claims can't hold complex relationships) |
| Encryption | Firebase defaults | Data encrypted at rest (Google-managed), all traffic over HTTPS/TLS. Sufficient for internal tool |

### API & Communication Patterns

| Decision | Choice | Rationale |
|----------|--------|-----------|
| API pattern | Firebase Callable Functions | Auth token passing automatic, type-safe, built for single-client apps. No REST boilerplate needed |
| Error handling | Firebase HttpsError codes | Structured errors (not-found, permission-denied, invalid-argument, failed-precondition). Constraint warnings returned in success payload (advisory, not errors) |
| Rate limiting | Firebase defaults | Built-in Cloud Functions rate limiting. No custom implementation needed at this scale |

### Frontend Architecture

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Architecture pattern | MVVM | Standard SwiftUI pattern. Views observe ViewModels, ViewModels call services |
| State management | @Observable macro + @Environment | Modern Swift observability. @Environment for dependency injection. No global state library needed |
| Navigation | NavigationStack + TabView (iOS) / NavigationSplitView (iPadOS) | Type-safe programmatic navigation. Platform-appropriate root layout |
| Service layer | Repository pattern | AuthService, LeaveRequestService, ConstraintService, CalendarService, AdminService, ConfigService. Isolates Firebase SDK to one layer |
| Constraint engine (client) | Pure Swift module | No Firebase dependencies. Shared across date picker, dashboard, constraint panel. Tested against shared scenarios for server parity |

### Infrastructure & Deployment

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Environments | Two Firebase projects (dev + prod) | Firebase CLI aliases for switching. Environment-specific config via project settings |
| CI/CD | GitHub Actions | Free for private repos. Deploy Functions + Firestore rules on push to main/develop |
| iOS builds | Manual Xcode (MVP) | Automated builds (Xcode Cloud/Fastlane) deferred — not needed for internal tool at launch |
| Monitoring | Firebase Console + Cloud Logging | Built-in dashboards for Functions execution, errors, latency |
| Crash reporting | Firebase Crashlytics | Add FirebaseCrashlytics SPM package to SwiftUI app |
| Scaling | Firebase-managed | Cloud Functions and Firestore auto-scale. No architecture decisions needed at this scale |

### Decision Impact Analysis

**Implementation Sequence:**
1. Firebase project setup (dev + prod) + auth configuration
2. Firestore data model + security rules
3. SwiftUI project scaffold (MVVM + service layer + navigation)
4. Constraint engine module (pure Swift)
5. Cloud Functions (callable functions + constraint validation)
6. Feature implementation (leave submission, approval, calendar, admin)
7. CI/CD pipeline
8. Crashlytics integration

**Cross-Component Dependencies:**
- Custom Claims ↔ Security Rules ↔ Cloud Functions (all must agree on role schema)
- Constraint engine (Swift) ↔ Constraint engine (TypeScript) — must produce identical results for same inputs
- Service layer ↔ Callable Functions — function names and payload shapes must be synchronized
- Firestore data model ↔ Security Rules ↔ Cloud Functions ↔ Service layer (all must agree on collection/document structure)
