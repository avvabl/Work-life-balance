import Foundation
import Observation

/// Central container for all service and repository instances.
/// Injected into the SwiftUI environment at the app root.
///
/// Usage in views:
/// ```
/// @Environment(ServiceContainer.self) private var services
/// ```
@Observable
final class ServiceContainer {
    // MARK: - Repositories

    let firestoreRepository: FirestoreRepositoryProtocol

    // MARK: - Services

    let authService: AuthServiceProtocol
    let leaveRequestService: LeaveRequestServiceProtocol
    let constraintService: ConstraintServiceProtocol

    // MARK: - Initialization

    /// Creates the production service container with real implementations.
    init() {
        // Repository layer
        let repository = FirestoreRepository()
        self.firestoreRepository = repository

        // Service layer (stubs for now; replaced with real implementations in later epics)
        self.authService = StubAuthService()
        self.leaveRequestService = StubLeaveRequestService()
        self.constraintService = StubConstraintService()
    }

    /// Creates a test/preview service container with mock implementations.
    init(
        authService: AuthServiceProtocol,
        leaveRequestService: LeaveRequestServiceProtocol,
        constraintService: ConstraintServiceProtocol,
        firestoreRepository: FirestoreRepositoryProtocol
    ) {
        self.authService = authService
        self.leaveRequestService = leaveRequestService
        self.constraintService = constraintService
        self.firestoreRepository = firestoreRepository
    }
}
