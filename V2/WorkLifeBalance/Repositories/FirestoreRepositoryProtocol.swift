import Foundation

/// Generic protocol for Firestore document operations.
/// Provides a type-safe abstraction over Firestore collection access.
protocol FirestoreRepositoryProtocol: Sendable {
    /// Fetches a single document by ID.
    /// - Parameters:
    ///   - id: The document identifier.
    ///   - collection: The Firestore collection path.
    /// - Returns: The decoded document, or nil if not found.
    func fetch<T: Codable & Sendable>(
        id: String,
        from collection: String
    ) async throws -> T?

    /// Fetches all documents in a collection matching optional query parameters.
    /// - Parameter collection: The Firestore collection path.
    /// - Returns: An array of decoded documents.
    func fetchAll<T: Codable & Sendable>(
        from collection: String
    ) async throws -> [T]

    /// Creates a new document in the specified collection.
    /// - Parameters:
    ///   - data: The document data to create.
    ///   - collection: The Firestore collection path.
    /// - Returns: The document ID assigned by Firestore.
    @discardableResult
    func create<T: Codable & Sendable>(
        _ data: T,
        in collection: String
    ) async throws -> String

    /// Updates an existing document.
    /// - Parameters:
    ///   - id: The document identifier.
    ///   - data: The updated document data.
    ///   - collection: The Firestore collection path.
    func update<T: Codable & Sendable>(
        id: String,
        with data: T,
        in collection: String
    ) async throws

    /// Deletes a document by ID.
    /// - Parameters:
    ///   - id: The document identifier.
    ///   - collection: The Firestore collection path.
    func delete(
        id: String,
        from collection: String
    ) async throws
}
