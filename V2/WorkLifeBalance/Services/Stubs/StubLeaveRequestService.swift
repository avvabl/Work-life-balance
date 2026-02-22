import Foundation

/// Stub implementation of LeaveRequestServiceProtocol for development compilation.
/// Returns empty collections until the real service is implemented in Epic 4.
///
/// `@unchecked Sendable` safety: this stub holds no mutable stored state. All methods
/// are stateless, making concurrent access safe without synchronization.
final class StubLeaveRequestService: LeaveRequestServiceProtocol, @unchecked Sendable {
    func submitRequest(_ request: LeaveRequest) async throws -> LeaveRequest {
        throw StubError.notImplemented
    }

    func fetchRequests(for userId: String) async throws -> [LeaveRequest] {
        return []
    }

    func cancelRequest(_ requestId: String) async throws {
        throw StubError.notImplemented
    }
}

private enum StubError: Error {
    case notImplemented
}
