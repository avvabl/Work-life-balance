import Foundation

/// Evaluates leave request constraints on the client side.
/// Provides real-time validation feedback before server submission.
protocol ConstraintServiceProtocol: Sendable {
    /// Validates a leave request against all constraints.
    /// - Parameter request: The leave request to validate.
    /// - Returns: A validation result containing any violations or warnings.
    func validate(_ request: LeaveRequest) async throws -> ConstraintValidationResult

    /// Checks if a specific date range is eligible for leave.
    /// - Parameters:
    ///   - startDate: The proposed start date.
    ///   - endDate: The proposed end date.
    ///   - userId: The user requesting leave.
    /// - Returns: An eligibility result with any advisory warnings.
    func checkEligibility(
        startDate: Date,
        endDate: Date,
        userId: String
    ) async throws -> EligibilityResult
}
