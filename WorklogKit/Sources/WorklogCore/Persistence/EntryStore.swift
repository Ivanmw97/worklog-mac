import Foundation

public struct EntryStore: Sendable {
    private struct Document: Codable {
        let version: Int
        let entries: [StoredEntry]
    }

    private static let version = 1

    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func load() throws -> EntryBook {
        let document = try VersionedFile.load(Document.self, from: url, version: Self.version)
        return EntryBook(entries: document?.entries ?? [])
    }

    public func save(_ book: EntryBook) throws {
        try VersionedFile.save(Document(version: Self.version, entries: book.entries), to: url)
    }
}
