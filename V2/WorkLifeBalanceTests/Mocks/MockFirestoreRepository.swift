import Foundation
@testable import WorkLifeBalance

/// Configurable mock of FirestoreRepositoryProtocol for unit tests.
final class MockFirestoreRepository: FirestoreRepositoryProtocol, @unchecked Sendable {
    func fetch<T: Codable & Sendable>(
        id: String,
        from collection: String
    ) async throws -> T? {
        return nil
    }

    func fetchAll<T: Codable & Sendable>(
        from collection: String
    ) async throws -> [T] {
        return []
    }

    @discardableResult
    func create<T: Codable & Sendable>(
        _ data: T,
        in collection: String
    ) async throws -> String {
        return ""
    }

    func update<T: Codable & Sendable>(
        id: String,
        with data: T,
        in collection: String
    ) async throws {}

    func delete(
        id: String,
        from collection: String
    ) async throws {}
}
