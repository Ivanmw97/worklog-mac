import Foundation
import WorklogCore

enum GitLogParser {
    static let format = "%x1e%H%x1f%aE%x1f%at%x1f%ct%x1f%s%x1f"

    static func parse(_ output: String, repository: String) throws -> [Commit] {
        try output.split(separator: "\u{1e}").map { record in
            let fields = record.split(separator: "\u{1f}", omittingEmptySubsequences: false).map(String.init)
            guard fields.count == 6,
                  let authorTime = TimeInterval(fields[2]),
                  let committerTime = TimeInterval(fields[3])
            else {
                throw GitError.unexpectedOutput(repository: repository)
            }

            let stats = fields[5].split(whereSeparator: \.isNewline).map {
                $0.split(separator: "\t")
            }

            return Commit(
                hash: fields[0],
                repository: repository,
                authorEmail: fields[1],
                authorDate: Date(timeIntervalSince1970: authorTime),
                committerDate: Date(timeIntervalSince1970: committerTime),
                subject: fields[4],
                filesChanged: stats.count,
                // Git marca los binarios con "-" en lugar de un número.
                insertions: stats.reduce(0) { $0 + (Int($1[0]) ?? 0) },
                deletions: stats.reduce(0) { $0 + (Int($1[1]) ?? 0) }
            )
        }
    }
}
