import Foundation
@testable import WorkLifeBalance

/// Configurable mock of LeaveRequestServiceProtocol for unit tests.
final class MockLeaveRequestService: LeaveRequestServiceProtocol, @unchecked Sendable {
    var stubbedRequests: [LeaveRequest] = []
    var shouldThrow = false

    enum MockError: Error {
        case stubError
    }

    func submitRequest(_ request: LeaveRequest) async throws -> LeaveRequest {
        if shouldThrow { throw MockError.stubError }
        return request
    }

    func fetchRequests(for userId: String) async throws -> [LeaveRequest] {
        if shouldThrow { throw MockError.stubError }
        return stubbedRequests
    }

    func cancelRequest(_ requestId: String) async throws {
        if shouldThrow { throw MockError.stubError }
    }
}
