import Foundation

public enum CommitSelection {
    public static func authored(by emails: [String], in commits: [Commit]) -> [Commit] {
        let wanted = Set(emails.map { $0.lowercased() })
        return commits.filter { wanted.contains($0.authorEmail.lowercased()) }
    }

    public static func deduplicated(_ commits: [Commit]) -> [Commit] {
        let oldestFirst = commits.sorted {
            ($0.committerDate, $0.hash) < ($1.committerDate, $1.hash)
        }
        var seen = Set<String>()
        let unique = oldestFirst.filter { seen.insert($0.fingerprint).inserted }

        return unique.sorted { ($0.authorDate, $0.hash) < ($1.authorDate, $1.hash) }
    }
}
