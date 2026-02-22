import XCTest
@testable import WorkLifeBalance

final class DashboardViewModelTests: XCTestCase {
    private var mockAuthService: MockAuthService!
    private var mockLeaveService: MockLeaveRequestService!
    private var sut: DashboardViewModel!

    override func setUp() {
        super.setUp()
        mockAuthService = MockAuthService()
        mockLeaveService = MockLeaveRequestService()
        sut = DashboardViewModel(
            leaveRequestService: mockLeaveService,
            authService: mockAuthService
        )
    }

    override func tearDown() {
        sut = nil
        mockAuthService = nil
        mockLeaveService = nil
        super.tearDown()
    }

    // MARK: - loadDashboard

    func testLoadDashboard_whenAuthenticated_setsLeaveRequests() async {
        // Given
        let user = User(
            id: "user-1",
            email: "test@example.com",
            displayName: "Test User",
            role: .employee
        )
        mockAuthService.stubbedCurrentUser = user
        mockLeaveService.stubbedRequests = [
            LeaveRequest(
                id: "req-1",
                userId: "user-1",
                leaveType: .annual,
                startDate: Date(),
                endDate: Date(),
                status: .pending,
                isPaid: true,
                reason: nil,
                createdAt: Date(),
                updatedAt: Date()
            )
        ]

        // When
        await sut.loadDashboard()

        // Then
        XCTAssertFalse(sut.isLoading)
        XCTAssertNil(sut.errorMessage)
        XCTAssertEqual(sut.leaveRequests.count, 1)
        XCTAssertEqual(sut.leaveRequests.first?.id, "req-1")
    }

    func testLoadDashboard_whenNotAuthenticated_setsErrorMessage() async {
        // Given
        mockAuthService.stubbedCurrentUser = nil

        // When
        await sut.loadDashboard()

        // Then
        XCTAssertFalse(sut.isLoading)
        XCTAssertEqual(sut.errorMessage, "Not authenticated")
        XCTAssertTrue(sut.leaveRequests.isEmpty)
    }

    func testLoadDashboard_whenServiceThrows_setsErrorMessage() async {
        // Given
        let user = User(
            id: "user-1",
            email: "test@example.com",
            displayName: "Test User",
            role: .employee
        )
        mockAuthService.stubbedCurrentUser = user
        mockLeaveService.shouldThrow = true

        // When
        await sut.loadDashboard()

        // Then
        XCTAssertFalse(sut.isLoading)
        XCTAssertNotNil(sut.errorMessage)
        XCTAssertTrue(sut.leaveRequests.isEmpty)
    }

    func testLoadDashboard_isLoadingFalseAfterCompletion() async {
        // Given
        mockAuthService.stubbedCurrentUser = nil

        // Verify initial state
        XCTAssertFalse(sut.isLoading)

        // When
        await sut.loadDashboard()

        // Then
        XCTAssertFalse(sut.isLoading)
    }

    func testInitialState_isEmpty() {
        XCTAssertFalse(sut.isLoading)
        XCTAssertNil(sut.errorMessage)
        XCTAssertTrue(sut.leaveRequests.isEmpty)
    }
}
