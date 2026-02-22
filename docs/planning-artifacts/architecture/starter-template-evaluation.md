## Starter Template Evaluation

### Primary Technology Domain

**Native mobile (iOS/iPadOS) + Firebase BaaS**

The project decomposes into two codebases:
1. **SwiftUI client app** — iOS + iPadOS shared codebase
2. **Firebase backend** — Cloud Firestore + Cloud Functions (TypeScript) + Firebase Auth

### Starter Options Considered

| Option | Verdict |
|--------|---------|
| Standard Xcode SwiftUI App template | **Selected** — the standard Xcode "App" template with SwiftUI interface is the canonical starting point. No third-party SwiftUI starter adds meaningful value for this project |
| Firebase CLI (`firebase init`) | **Selected** — initializes Cloud Functions (TypeScript), Firestore rules, and hosting config |
| Third-party SwiftUI+Firebase templates | **Rejected** — outdated quickly, add unnecessary opinions, and the setup is straightforward enough to do from scratch |

### Selected Starter: Xcode SwiftUI App + Firebase CLI

**Rationale:** For a native SwiftUI app backed by Firebase, there's no "create-react-app" equivalent. The right approach is Xcode's built-in SwiftUI App template + Firebase SDK via Swift Package Manager + Firebase CLI for backend initialization. This is the most common, most documented, most maintainable path.

**Initialization:**

```bash
# Backend: Firebase project initialization
firebase init firestore functions hosting

# Functions runtime: Node.js 22 with TypeScript
# Firestore: Default rules + indexes files
```

```
# Frontend: Xcode
File > New > Project > App (SwiftUI, Swift)
# Then: File > Add Package Dependencies > https://github.com/firebase/firebase-ios-sdk
# Add: FirebaseAuth, FirebaseFirestore, FirebaseFunctions
```

### Architectural Decisions Provided by Starter

**Language & Runtime:**
- Client: Swift 6.0+ / SwiftUI (Xcode 16.2+)
- Backend: TypeScript on Node.js 22 (Cloud Functions 2nd gen)
- Firebase iOS SDK: v12.9.0 (via SPM)
- firebase-functions: v7.0.5

**Database:**
- Cloud Firestore (NoSQL document database)
- Firestore Security Rules for access control
- Offline persistence built into iOS SDK (bonus for Phase 2)

**Authentication:**
- Firebase Auth with Google Sign-In provider
- Simplifies the Google SSO implementation vs. raw Google Sign-In SDK
- Server-side token verification via Firebase Admin SDK in Cloud Functions

**Backend Framework:**
- Cloud Functions 2nd gen (built on Cloud Run + Eventarc)
- TypeScript for type safety on constraint engine logic
- Express.js compatible for HTTP endpoints if needed

**Hosting:**
- Firebase Hosting for any static assets or web admin (future)

**Development Experience:**
- Xcode for SwiftUI development with live previews
- Firebase Emulator Suite for local backend development (Firestore, Functions, Auth)
- `firebase deploy` for backend deployment

**Note:** Project initialization using these commands should be the first implementation story.
