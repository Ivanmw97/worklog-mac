import Foundation

public struct Author: Identifiable, Sendable, Equatable {
    public let email: String
    public let commitCount: Int

    public var id: String { email }

    public init(email: String, commitCount: Int) {
        self.email = email
        self.commitCount = commitCount
    }

    /// Quién ha hecho más commits, primero.
    public static func ranked(in commits: [Commit]) -> [Author] {
        Dictionary(grouping: commits, by: { $0.authorEmail.lowercased() })
            .map { Author(email: $0.key, commitCount: $0.value.count) }
            .sorted { ($1.commitCount, $0.email) < ($0.commitCount, $1.email) }
    }
}
