import Foundation

/// Stub implementation of AuthServiceProtocol for development compilation.
/// Returns safe empty/default values until Firebase Auth is integrated in Epic 2.
///
/// `@unchecked Sendable` safety: all stored state (`stubbedCurrentUser`) is only ever
/// accessed from a single call site during development/preview — no concurrent mutation
/// occurs in the stub's lifecycle.
final class StubAuthService: AuthServiceProtocol, @unchecked Sendable {
    var currentUser: User? {
        get async { nil }
    }

    func signInWithGoogle() async throws -> User {
        throw StubError.notImplemented
    }

    func signOut() async throws {
        throw StubError.notImplemented
    }

    func authStateChanges() -> AsyncStream<User?> {
        AsyncStream { continuation in
            continuation.yield(nil)
            continuation.finish()
        }
    }
}

private enum StubError: Error {
    case notImplemented
}
