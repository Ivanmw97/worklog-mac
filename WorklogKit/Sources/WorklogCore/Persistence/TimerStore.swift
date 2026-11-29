import Foundation

public struct TimerStore: Sendable {
    private struct Document: Codable {
        let version: Int
        let timer: RunningTimer?
    }

    private static let version = 1

    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func load() throws -> RunningTimer? {
        try VersionedFile.load(Document.self, from: url, version: Self.version)?.timer
    }

    public func save(_ timer: RunningTimer?) throws {
        try VersionedFile.save(Document(version: Self.version, timer: timer), to: url)
    }
}
