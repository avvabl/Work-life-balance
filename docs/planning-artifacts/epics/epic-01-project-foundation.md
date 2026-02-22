# Epic 01: Project Foundation & Infrastructure

## Description

Set up the foundational project structure, tooling, and cloud infrastructure required for all subsequent development. This includes Xcode project creation with SwiftUI + MVVM architecture, Firebase project provisioning (Auth, Firestore, Cloud Functions), CI/CD pipeline scaffolding, and shared module scaffolding (service layer, repository pattern).

## Goals

- Xcode project configured for iOS + iPadOS shared SwiftUI codebase
- Firebase project provisioned with Auth, Firestore, Cloud Functions (2nd gen)
- MVVM architecture scaffolded with service layer and repository pattern
- Firestore security rules baseline deployed
- Cloud Functions project initialized (TypeScript)
- Development, staging, and production environment separation established
- Crashlytics integrated for client crash reporting

## Functional Requirements Covered

No direct FR mapping — this is a technical enablement epic.

## Dependencies

None — this is the starting epic.

## Acceptance Criteria

- [ ] Xcode project builds and runs on iOS simulator and iPad simulator
- [ ] Firebase Auth, Firestore, and Cloud Functions are provisioned and reachable from the client
- [ ] MVVM folder structure is in place with placeholder views, view models, and services
- [ ] Firestore security rules deny all access by default (locked down baseline)
- [ ] Cloud Functions project deploys successfully with a health-check function
- [ ] Crashlytics reports test crashes from both iOS and iPadOS
- [ ] Environment configuration (dev/staging/prod) is documented and switchable
