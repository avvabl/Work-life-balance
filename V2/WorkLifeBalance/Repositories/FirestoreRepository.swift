import Foundation
import FirebaseFirestore

/// Errors thrown by FirestoreRepository stub methods.
enum RepositoryError: Error {
    case notImplemented
}

/// Firestore implementation of the repository protocol.
/// All Firestore access in the app goes through this class.
///
/// `@unchecked Sendable` safety: `_firestore` is write-once at init time (set to nil for
/// production, set to a Firestore instance for tests). The computed `db` accessor never
/// mutates stored state — it reads `_firestore` and falls back to the Firestore singleton.
/// No concurrent mutation occurs, making the unchecked suppression safe.
final class FirestoreRepository: FirestoreRepositoryProtocol, @unchecked Sendable {
    private let _firestore: Firestore?

    /// Lazy accessor: calls Firestore.firestore() on first method use,
    /// ensuring FirebaseApp.configure() has been called by AppDelegate first.
    private var db: Firestore {
        _firestore ?? Firestore.firestore()
    }

    /// Creates the production repository with deferred Firestore initialization.
    init() {
        self._firestore = nil
    }

    /// Creates a repository with an explicit Firestore instance (for testing/preview).
    init(firestore: Firestore) {
        self._firestore = firestore
    }

    func fetch<T: Codable & Sendable>(
        id: String,
        from collection: String
    ) async throws -> T? {
        // TODO: Implement in Epic 4+
        throw RepositoryError.notImplemented
    }

    func fetchAll<T: Codable & Sendable>(
        from collection: String
    ) async throws -> [T] {
        // TODO: Implement in Epic 4+
        throw RepositoryError.notImplemented
    }

    @discardableResult
    func create<T: Codable & Sendable>(
        _ data: T,
        in collection: String
    ) async throws -> String {
        // TODO: Implement in Epic 4+
        throw RepositoryError.notImplemented
    }

    func update<T: Codable & Sendable>(
        id: String,
        with data: T,
        in collection: String
    ) async throws {
        // TODO: Implement in Epic 4+
        throw RepositoryError.notImplemented
    }

    func delete(
        id: String,
        from collection: String
    ) async throws {
        // TODO: Implement in Epic 4+
        throw RepositoryError.notImplemented
    }
}
