import Foundation

/// Represents a leave request submitted by an employee.
struct LeaveRequest: Identifiable, Codable, Sendable {
    let id: String
    let userId: String
    let leaveType: LeaveType
    let startDate: Date
    let endDate: Date
    let status: LeaveRequestStatus
    let isPaid: Bool
    let reason: String?
    let createdAt: Date
    let updatedAt: Date
}

enum LeaveType: String, Codable, Sendable {
    case annual
    case sick
    case unpaid
    case maternity
    case paternity
    case bereavement
    case marriage
}

enum LeaveRequestStatus: String, Codable, Sendable {
    case pending
    case approved
    case sentBack = "sent_back"
    case cancelled
    case withdrawn
}
