import Foundation

public enum CommitSelection {
    public static func authored(by emails: [String], in commits: [Commit]) -> [Commit] {
        let wanted = Set(emails.map { $0.lowercased() })
        return commits.filter { wanted.contains($0.authorEmail.lowercased()) }
    }

    public static func deduplicated(_ commits: [Commit]) -> [Commit] {
        // Rebase y cherry-pick cambian el hash, pero conservan autor, fecha de autor y asunto.
        struct Key: Hashable {
            let email: String
            let authorDate: Date
            let subject: String
        }

        let oldestFirst = commits.sorted {
            ($0.committerDate, $0.hash) < ($1.committerDate, $1.hash)
        }
        var seen = Set<Key>()
        let unique = oldestFirst.filter {
            seen.insert(Key(email: $0.authorEmail.lowercased(), authorDate: $0.authorDate, subject: $0.subject)).inserted
        }

        return unique.sorted { ($0.authorDate, $0.hash) < ($1.authorDate, $1.hash) }
    }
}
