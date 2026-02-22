import Foundation
@testable import WorkLifeBalance

/// Configurable mock of ConstraintServiceProtocol for unit tests.
final class MockConstraintService: ConstraintServiceProtocol, @unchecked Sendable {
    var stubbedValidationResult = ConstraintValidationResult(isValid: true, violations: [], warnings: [])
    var stubbedEligibilityResult = EligibilityResult(isEligible: true, warnings: [])
    var shouldThrow = false

    enum MockError: Error {
        case stubError
    }

    func validate(_ request: LeaveRequest) async throws -> ConstraintValidationResult {
        if shouldThrow { throw MockError.stubError }
        return stubbedValidationResult
    }

    func checkEligibility(
        startDate: Date,
        endDate: Date,
        userId: String
    ) async throws -> EligibilityResult {
        if shouldThrow { throw MockError.stubError }
        return stubbedEligibilityResult
    }
}
