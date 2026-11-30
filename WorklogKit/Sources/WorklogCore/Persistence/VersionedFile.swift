import Foundation

public enum StoreError: Error, Equatable, LocalizedError {
    case unsupportedVersion(Int)

    public var errorDescription: String? {
        switch self {
        case .unsupportedVersion(let version):
            "El archivo es de una versión no compatible (\(version))."
        }
    }
}

enum VersionedFile {
    private struct Header: Codable {
        let version: Int
    }

    static func load<Document: Decodable>(_ type: Document.Type, from url: URL, version: Int) throws -> Document? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }

        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970

        let found = try decoder.decode(Header.self, from: data).version
        guard found == version else { throw StoreError.unsupportedVersion(found) }

        return try decoder.decode(Document.self, from: data)
    }

    static func save(_ document: some Encodable, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try encoder.encode(document).write(to: url, options: .atomic)
    }
}
