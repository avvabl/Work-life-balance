import Foundation

/// Represents an authenticated user in the system.
struct User: Identifiable, Codable, Sendable {
    let id: String
    let email: String
    let displayName: String
    let role: UserRole
}

enum UserRole: String, Codable, Sendable {
    case employee
    case admin
    case superAdmin = "super_admin"
}
