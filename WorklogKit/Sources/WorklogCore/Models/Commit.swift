import Foundation

public struct Commit: Sendable, Hashable, Identifiable {
    public let hash: String
    public let repository: String
    public let authorEmail: String
    public let authorDate: Date
    public let committerDate: Date
    public let subject: String
    public let filesChanged: Int
    public let insertions: Int
    public let deletions: Int

    public var id: String { "\(repository)#\(hash)" }

    // Rebase y cherry-pick cambian el hash, pero conservan autor, fecha de autor y asunto.
    public var fingerprint: String {
        "\(authorEmail.lowercased())|\(Int(authorDate.timeIntervalSince1970))|\(subject)"
    }

    public init(
        hash: String,
        repository: String,
        authorEmail: String,
        authorDate: Date,
        committerDate: Date,
        subject: String,
        filesChanged: Int = 0,
        insertions: Int = 0,
        deletions: Int = 0
    ) {
        self.hash = hash
        self.repository = repository
        self.authorEmail = authorEmail
        self.authorDate = authorDate
        self.committerDate = committerDate
        self.subject = subject
        self.filesChanged = filesChanged
        self.insertions = insertions
        self.deletions = deletions
    }
}
