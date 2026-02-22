import Foundation
import XCTest
@testable import WorkLifeBalance

/// Configurable mock of AuthServiceProtocol for unit tests.
final class MockAuthService: AuthServiceProtocol, @unchecked Sendable {
    var stubbedCurrentUser: User?

    var currentUser: User? {
        get async { stubbedCurrentUser }
    }

    func signInWithGoogle() async throws -> User {
        XCTFail("signInWithGoogle should not be called in these tests")
        throw MockError.unexpectedCall
    }

    func signOut() async throws {
        // No-op
    }

    func authStateChanges() -> AsyncStream<User?> {
        AsyncStream { continuation in
            continuation.yield(stubbedCurrentUser)
            continuation.finish()
        }
    }
}

private enum MockError: Error {
    case unexpectedCall
}
