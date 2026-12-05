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

    /// Con alguna fuente activada se estima por fusión; sin ninguna, solo con commits como siempre.
    public static func sessions(
        from commits: [Commit],
        signals: [ActivitySignal],
        for settings: WorkSettings
    ) -> [WorkSession] {
        guard settings.usesActivitySources else { return sessions(from: commits, for: settings) }

        let included = Set(settings.includedPaths)
        let mine = CommitSelection.deduplicated(
            CommitSelection.authored(by: settings.emails, in: commits.filter { included.contains($0.repository) }))
        let marks = Set(signals.filter { included.contains($0.repository) && settings.reads($0.source) })
            .sorted { ($0.date, $0.key) < ($1.date, $1.key) }
        let spans = FusionEstimator.spans(commits: mine, signals: marks) { settings.key(for: $0) }

        var groups: [[TimeBlock]] = []
        for span in spans {
            let block = TimeBlock(project: span.project, start: span.start, end: span.end, commits: [], isFused: true)
            if let last = groups.last?.last, last.end == span.start {
                if last.project == span.project {
                    groups[groups.count - 1][groups[groups.count - 1].count - 1].end = span.end
                } else {
                    groups[groups.count - 1].append(block)
                }
            } else {
                groups.append([block])
            }
        }

        func place(_ date: Date, _ repository: String, _ add: (inout TimeBlock) -> Void) {
            let project = settings.key(for: repository)
            for group in groups.indices {
                for index in groups[group].indices {
                    let block = groups[group][index]
                    if block.project == project, block.start <= date, date <= block.end {
                        add(&groups[group][index])
                        return
                    }
                }
            }
        }
        for commit in mine.sorted(by: { ($0.authorDate, $0.hash) < ($1.authorDate, $1.hash) }) {
            place(commit.authorDate, commit.repository) { $0.commits.append(commit) }
        }
        for mark in marks {
            place(mark.date, mark.repository) { $0.marks.append(mark) }
        }
        return groups.map { WorkSession(blocks: $0) }
    }

    public static func totals(of sessions: [WorkSession]) -> [String: TimeInterval] {
        sessions.flatMap(\.blocks).reduce(into: [:]) { totals, block in
            totals[block.project, default: 0] += block.duration
        }
    }
}
