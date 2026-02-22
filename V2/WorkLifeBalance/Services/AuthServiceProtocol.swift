import Foundation

/// Manages user authentication state and sign-in/sign-out operations.
/// Wraps Firebase Auth interactions behind a testable protocol.
protocol AuthServiceProtocol: Sendable {
    /// The currently authenticated user, or nil if not signed in.
    var currentUser: User? { get async }

    /// Signs in using Google Sign-In.
    /// - Returns: The authenticated user.
    /// - Throws: AuthError if sign-in fails.
    func signInWithGoogle() async throws -> User

    /// Signs out the current user.
    /// - Throws: AuthError if sign-out fails.
    func signOut() async throws

    /// Observes authentication state changes.
    /// - Returns: An AsyncStream of optional User values.
    func authStateChanges() -> AsyncStream<User?>
}
