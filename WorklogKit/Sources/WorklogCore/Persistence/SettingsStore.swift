import Foundation

public struct SettingsStore: Sendable {
    private struct Document: Codable {
        let version: Int
        let settings: WorkSettings
    }

    private static let version = 1

    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    /// Devuelve `nil` si todavía no se han guardado ajustes.
    public func load() throws -> WorkSettings? {
        try VersionedFile.load(Document.self, from: url, version: Self.version)?.settings
    }

    public func save(_ settings: WorkSettings) throws {
        try VersionedFile.save(Document(version: Self.version, settings: settings), to: url)
    }
}
