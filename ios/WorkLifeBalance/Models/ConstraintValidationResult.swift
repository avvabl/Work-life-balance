import Foundation

/// Result of constraint validation for a leave request.
struct ConstraintValidationResult: Codable, Sendable {
    let isValid: Bool
    let violations: [ConstraintViolation]
    let warnings: [ConstraintWarning]
}

/// A hard constraint violation that blocks submission.
struct ConstraintViolation: Codable, Sendable {
    let code: String
    let message: String
}

/// An advisory warning that does not block submission.
struct ConstraintWarning: Codable, Sendable {
    let code: String
    let message: String
}

/// Result of an eligibility check for a date range.
struct EligibilityResult: Codable, Sendable {
    let isEligible: Bool
    let warnings: [ConstraintWarning]
}
