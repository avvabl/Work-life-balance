import XCTest
@testable import WorkLifeBalance

final class ModelCodableTests: XCTestCase {
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    // MARK: - User

    func testUser_codableRoundTrip() throws {
        // Given
        let user = User(
            id: "user-123",
            email: "test@example.com",
            displayName: "Test User",
            role: .employee
        )

        // When
        let data = try encoder.encode(user)
        let decoded = try decoder.decode(User.self, from: data)

        // Then
        XCTAssertEqual(decoded.id, user.id)
        XCTAssertEqual(decoded.email, user.email)
        XCTAssertEqual(decoded.displayName, user.displayName)
        XCTAssertEqual(decoded.role, user.role)
    }

    func testUserRole_rawValues() {
        XCTAssertEqual(UserRole.employee.rawValue, "employee")
        XCTAssertEqual(UserRole.admin.rawValue, "admin")
        XCTAssertEqual(UserRole.superAdmin.rawValue, "super_admin")
    }

    func testUserRole_codableRoundTrip() throws {
        let encoded = try encoder.encode(UserRole.superAdmin)
        let decoded = try decoder.decode(UserRole.self, from: encoded)
        XCTAssertEqual(decoded, .superAdmin)
    }

    // MARK: - LeaveRequest

    func testLeaveRequest_codableRoundTrip() throws {
        // Given
        let fixedDate = Date(timeIntervalSince1970: 1_700_000_000)
        let request = LeaveRequest(
            id: "req-1",
            userId: "user-1",
            leaveType: .annual,
            startDate: fixedDate,
            endDate: fixedDate,
            status: .pending,
            isPaid: true,
            reason: "Vacation",
            createdAt: fixedDate,
            updatedAt: fixedDate
        )

        // When
        let data = try encoder.encode(request)
        let decoded = try decoder.decode(LeaveRequest.self, from: data)

        // Then
        XCTAssertEqual(decoded.id, request.id)
        XCTAssertEqual(decoded.userId, request.userId)
        XCTAssertEqual(decoded.leaveType, request.leaveType)
        XCTAssertEqual(decoded.status, request.status)
        XCTAssertEqual(decoded.isPaid, request.isPaid)
        XCTAssertEqual(decoded.reason, request.reason)
    }

    func testLeaveRequest_nilReason_roundTrip() throws {
        // Given
        let fixedDate = Date(timeIntervalSince1970: 1_700_000_000)
        let request = LeaveRequest(
            id: "req-2",
            userId: "user-1",
            leaveType: .sick,
            startDate: fixedDate,
            endDate: fixedDate,
            status: .approved,
            isPaid: false,
            reason: nil,
            createdAt: fixedDate,
            updatedAt: fixedDate
        )

        // When
        let data = try encoder.encode(request)
        let decoded = try decoder.decode(LeaveRequest.self, from: data)

        // Then
        XCTAssertNil(decoded.reason)
    }

    func testLeaveType_rawValues() {
        XCTAssertEqual(LeaveType.annual.rawValue, "annual")
        XCTAssertEqual(LeaveType.sick.rawValue, "sick")
        XCTAssertEqual(LeaveType.unpaid.rawValue, "unpaid")
        XCTAssertEqual(LeaveType.maternity.rawValue, "maternity")
        XCTAssertEqual(LeaveType.paternity.rawValue, "paternity")
        XCTAssertEqual(LeaveType.bereavement.rawValue, "bereavement")
        XCTAssertEqual(LeaveType.marriage.rawValue, "marriage")
    }

    func testLeaveRequestStatus_rawValues() {
        XCTAssertEqual(LeaveRequestStatus.pending.rawValue, "pending")
        XCTAssertEqual(LeaveRequestStatus.approved.rawValue, "approved")
        XCTAssertEqual(LeaveRequestStatus.sentBack.rawValue, "sent_back")
        XCTAssertEqual(LeaveRequestStatus.cancelled.rawValue, "cancelled")
        XCTAssertEqual(LeaveRequestStatus.withdrawn.rawValue, "withdrawn")
    }

    // MARK: - ConstraintValidationResult

    func testConstraintValidationResult_valid() {
        let result = ConstraintValidationResult(isValid: true, violations: [], warnings: [])
        XCTAssertTrue(result.isValid)
        XCTAssertTrue(result.violations.isEmpty)
        XCTAssertTrue(result.warnings.isEmpty)
    }

    func testConstraintValidationResult_withViolation() {
        let violation = ConstraintViolation(code: "TOO_SHORT", message: "Minimum 1 day required")
        let result = ConstraintValidationResult(isValid: false, violations: [violation], warnings: [])

        XCTAssertFalse(result.isValid)
        XCTAssertEqual(result.violations.count, 1)
        XCTAssertEqual(result.violations.first?.code, "TOO_SHORT")
        XCTAssertEqual(result.violations.first?.message, "Minimum 1 day required")
    }

    func testConstraintValidationResult_withWarning() {
        let warning = ConstraintWarning(code: "PEAK_SEASON", message: "Peak season period")
        let result = ConstraintValidationResult(isValid: true, violations: [], warnings: [warning])

        XCTAssertTrue(result.isValid)
        XCTAssertTrue(result.violations.isEmpty)
        XCTAssertEqual(result.warnings.first?.code, "PEAK_SEASON")
    }

    // MARK: - EligibilityResult

    func testEligibilityResult_eligible() {
        let result = EligibilityResult(isEligible: true, warnings: [])
        XCTAssertTrue(result.isEligible)
        XCTAssertTrue(result.warnings.isEmpty)
    }

    func testEligibilityResult_ineligibleWithWarning() {
        let warning = ConstraintWarning(code: "PENDING_REQUESTS", message: "Pending requests exist")
        let result = EligibilityResult(isEligible: false, warnings: [warning])

        XCTAssertFalse(result.isEligible)
        XCTAssertEqual(result.warnings.count, 1)
        XCTAssertEqual(result.warnings.first?.code, "PENDING_REQUESTS")
    }
}
