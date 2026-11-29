import Foundation

public enum SessionEstimator {
    public static func sessions(
        from commits: [Commit],
        settings: EstimationSettings = EstimationSettings(),
        project: (Commit) -> String
    ) -> [WorkSession] {
        let ordered = commits.sorted { ($0.authorDate, $0.hash) < ($1.authorDate, $1.hash) }
        var sessions: [WorkSession] = []
        var blocks: [TimeBlock] = []
        var previous: Date?

        for commit in ordered {
            let start: Date
            if let previous, commit.authorDate.timeIntervalSince(previous) <= settings.maximumGap {
                start = previous
            } else {
                if !blocks.isEmpty {
                    sessions.append(WorkSession(blocks: blocks))
                    blocks = []
                }
                let earliest = commit.authorDate.addingTimeInterval(-settings.leadTime)
                // Con un margen mayor que la separación, dos sesiones podrían solaparse.
                start = max(earliest, previous ?? earliest)
            }

            // El tiempo previo a un commit se asigna a su proyecto: así ningún minuto cuenta dos veces.
            let name = project(commit)
            if blocks.last?.project == name {
                blocks[blocks.count - 1].end = commit.authorDate
                blocks[blocks.count - 1].commits.append(commit)
            } else {
                blocks.append(TimeBlock(project: name, start: start, end: commit.authorDate, commits: [commit]))
            }
            previous = commit.authorDate
        }

        if !blocks.isEmpty {
            sessions.append(WorkSession(blocks: blocks))
        }
        return sessions
    }

    /// Sesiones de los commits propios, sin copias y solo de los repos que están a la vista.
    public static func sessions(from commits: [Commit], for settings: WorkSettings) -> [WorkSession] {
        let included = Set(settings.includedPaths)
        let mine = CommitSelection.authored(
            by: settings.emails,
            in: commits.filter { included.contains($0.repository) }
        )
        return sessions(from: CommitSelection.deduplicated(mine), settings: settings.estimation) {
            settings.key(for: $0.repository)
        }
    }

    public static func totals(of sessions: [WorkSession]) -> [String: TimeInterval] {
        sessions.flatMap(\.blocks).reduce(into: [:]) { totals, block in
            totals[block.project, default: 0] += block.duration
        }
    }
}
