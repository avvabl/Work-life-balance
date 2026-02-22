import Foundation

/// Stub implementation of ConstraintServiceProtocol for development compilation.
/// Returns permissive (valid/eligible) results until the real engine is implemented in Epic 3.
///
/// `@unchecked Sendable` safety: this stub holds no mutable stored state. All methods
/// are stateless, making concurrent access safe without synchronization.
final class StubConstraintService: ConstraintServiceProtocol, @unchecked Sendable {
    func validate(_ request: LeaveRequest) async throws -> ConstraintValidationResult {
        return ConstraintValidationResult(isValid: true, violations: [], warnings: [])
    }

    func checkEligibility(
        startDate: Date,
        endDate: Date,
        userId: String
    ) async throws -> EligibilityResult {
        return EligibilityResult(isEligible: true, warnings: [])
    }
}
