## Tech Stack

### Client Application

| Layer | Technology | Version |
|-------|-----------|---------|
| Language | Swift | 6.0+ |
| UI Framework | SwiftUI | iOS 17+ / iPadOS 17+ |
| IDE | Xcode | 16.2+ |
| Package Manager | Swift Package Manager | Built-in |
| Firebase SDK | firebase-ios-sdk | 12.9.0 |
| Auth SDK | FirebaseAuth (Google Sign-In provider) | Included in Firebase SDK |
| Database SDK | FirebaseFirestore | Included in Firebase SDK |
| Functions SDK | FirebaseFunctions | Included in Firebase SDK |
| Crash Reporting | FirebaseCrashlytics | Included in Firebase SDK |
| Architecture | MVVM | — |
| State Management | @Observable + @Environment | Swift 5.9+ native |
| Navigation | NavigationStack / NavigationSplitView | iOS 16+ native |
| Networking | Async/await (native) | Swift 5.5+ |
| Testing | XCTest + Swift Testing | Built-in |

### Backend (Firebase)

| Layer | Technology | Version |
|-------|-----------|---------|
| Runtime | Node.js | 22 LTS |
| Language | TypeScript | 5.x |
| Functions Framework | firebase-functions | 7.0.5 |
| Functions Generation | Cloud Functions 2nd gen | — |
| Admin SDK | firebase-admin | Latest |
| Database | Cloud Firestore | — |
| Authentication | Firebase Auth | — |
| Hosting | Firebase Hosting | — |
| Linting | ESLint | Latest |
| Formatting | Prettier | Latest |

### Infrastructure & Tooling

| Tool | Purpose |
|------|---------|
| Firebase CLI | Project management, deployment, emulators |
| Firebase Emulator Suite | Local development (Firestore, Functions, Auth) |
| GitHub | Source control |
| GitHub Actions | CI/CD pipeline |
| Firebase Console | Monitoring, analytics, crash reports |
| Google Cloud Logging | Cloud Functions logs |
