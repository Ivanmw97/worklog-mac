import Foundation

public struct EntryStore: Sendable {
    public enum StoreError: Error, Equatable, LocalizedError {
        case unsupportedVersion(Int)

        public var errorDescription: String? {
            switch self {
            case let .unsupportedVersion(version):
                "El archivo de horas es de una versión no compatible (\(version))."
            }
        }
    }

    private struct Document: Codable {
        let version: Int
        let entries: [StoredEntry]
    }

    private struct Header: Codable {
        let version: Int
    }

    private static let version = 1

    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func load() throws -> EntryBook {
        guard FileManager.default.fileExists(atPath: url.path) else { return EntryBook() }

        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970

        let version = try decoder.decode(Header.self, from: data).version
        guard version == Self.version else { throw StoreError.unsupportedVersion(version) }

        return EntryBook(entries: try decoder.decode(Document.self, from: data).entries)
    }

    public func save(_ book: EntryBook) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try encoder.encode(Document(version: Self.version, entries: book.entries))
            .write(to: url, options: .atomic)
    }
}
