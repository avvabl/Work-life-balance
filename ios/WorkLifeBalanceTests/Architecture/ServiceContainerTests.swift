import XCTest
@testable import WorkLifeBalance

final class ServiceContainerTests: XCTestCase {
    func testServiceContainer_testInit_holdsMockDependencies() {
        // Given
        let mockAuth = MockAuthService()
        let mockLeave = MockLeaveRequestService()
        let mockConstraint = MockConstraintService()
        let mockRepo = MockFirestoreRepository()

        // When
        let container = ServiceContainer(
            authService: mockAuth,
            leaveRequestService: mockLeave,
            constraintService: mockConstraint,
            firestoreRepository: mockRepo
        )

        // Then - container holds injected dependencies (non-nil)
        XCTAssertNotNil(container.authService)
        XCTAssertNotNil(container.leaveRequestService)
        XCTAssertNotNil(container.constraintService)
        XCTAssertNotNil(container.firestoreRepository)
    }

    func testServiceContainer_testInit_usesProvidedAuthService() async {
        // Given
        let mockAuth = MockAuthService()
        let user = User(id: "u1", email: "a@b.com", displayName: "A", role: .admin)
        mockAuth.stubbedCurrentUser = user

        let container = ServiceContainer(
            authService: mockAuth,
            leaveRequestService: MockLeaveRequestService(),
            constraintService: MockConstraintService(),
            firestoreRepository: MockFirestoreRepository()
        )

        // When
        let currentUser = await container.authService.currentUser

        // Then
        XCTAssertEqual(currentUser?.id, "u1")
    }
}
