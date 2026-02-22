# Platform Requirements

## Overview

Native Apple ecosystem application built with SwiftUI. MVP targets iOS and iPadOS from a shared codebase. macOS with full native adaptations ships in Phase 2.

## MVP Platforms (Phase 1)

| Platform | Primary Users | Key Adaptations |
|----------|---------------|-----------------|
| iOS | Employees (Layla) | Compact layout, tab navigation |
| iPadOS | All roles | Split view, sidebar navigation, larger calendar |

## Phase 2 Platform

| Platform | Primary Users | Key Adaptations |
|----------|---------------|-----------------|
| macOS | Admins (Carlos), Super Admins (Priya) | Native menu bar, keyboard shortcuts, proper window management, sidebar navigation, desktop widgets |

**Shared codebase strategy:** SwiftUI with platform-conditional views where interaction patterns diverge. Core business logic, constraint engine, and data layer are fully shared.

## Device Permissions (MVP)

| Permission | Purpose | Status |
|-----------|---------|--------|
| Network | API communication, sync | Required |
| Keychain | Google SSO token storage | Required |

## Device Permissions (Future)

| Permission | Purpose | Phase |
|-----------|---------|-------|
| Background App Refresh | Widget data refresh, sync | Phase 2 |
| Notifications | Push notifications | Phase 2 |
| Biometric (Face ID / Touch ID) | App unlock | Phase 2 |
| Calendar | Apple Calendar export | Phase 3 |
| Siri | Voice queries | Phase 3 |

## Implementation Considerations

- **SwiftUI lifecycle:** SwiftUI App lifecycle (not UIKit AppDelegate)
- **Data persistence:** SwiftData or Core Data for structured leave/calendar data
- **Networking:** Async/await with URLSession
- **Authentication flow:** Google Sign-In SDK with ASWebAuthenticationSession, token stored in Keychain
- **Store compliance:** Distribution method TBD after app completion (App Store, Apple Business Manager, or TestFlight)
