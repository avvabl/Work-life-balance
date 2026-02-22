import Foundation

/// Manages leave request operations including submission, retrieval, and cancellation.
/// Coordinates with Cloud Functions for server-validated operations.
protocol LeaveRequestServiceProtocol: Sendable {
    /// Submits a new leave request.
    /// - Parameter request: The leave request to submit.
    /// - Returns: The created leave request with server-assigned ID.
    /// - Throws: LeaveRequestError if submission fails.
    func submitRequest(_ request: LeaveRequest) async throws -> LeaveRequest

    /// Fetches leave requests for the specified user.
    /// - Parameter userId: The user's unique identifier.
    /// - Returns: An array of leave requests.
    func fetchRequests(for userId: String) async throws -> [LeaveRequest]

    /// Cancels a pending or approved leave request.
    /// - Parameter requestId: The ID of the request to cancel.
    /// - Throws: LeaveRequestError if cancellation fails.
    func cancelRequest(_ requestId: String) async throws
}
