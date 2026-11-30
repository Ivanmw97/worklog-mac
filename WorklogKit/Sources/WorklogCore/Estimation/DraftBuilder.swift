import Foundation

public enum DraftBuilder {
    private static let burstSize = 3
    private static let burstWindow: TimeInterval = 120
    // Con menos de un minuto no se ve en pantalla qué habría que corregir.
    private static let minimumOverlap: TimeInterval = 60

    public static func draft(
        sessions: [WorkSession],
        stored: [StoredEntry],
        settings: WorkSettings = WorkSettings()
    ) -> Draft {
        // Las horas de lo excluido u oculto no se ven, pero siguen guardadas.
        let excluded = settings.excludedReferences
        let active = stored.filter { $0.discardedAt == nil && !excluded.contains($0.project) }
        let claimed = Set(active.flatMap(\.commitKeys))
        let commitsByKey = Dictionary(
            sessions.flatMap(\.blocks).flatMap(\.commits).map { ($0.fingerprint, $0) },
            uniquingKeysWith: { first, _ in first }
        )

        var saved = active.map {
            entry(from: $0, project: settings.key(for: $0.project), commitsByKey: commitsByKey)
        }
        // Un cronómetro borrado deja de cubrir su tiempo y la estimación vuelve.
        let timed =
            saved
            .filter { entry in entry.isTimed && !active.contains { $0.isHidden && $0.id == entry.storedID } }
            .sorted(by: chronologically)

        var absorbed: [String: [Commit]] = [:]
        let estimated = sessions.flatMap { session in
            session.blocks.enumerated().flatMap { index, block in
                estimatedEntries(
                    in: block,
                    opensSession: index == 0,
                    excluding: claimed,
                    timed: timed.filter { $0.project == block.project },
                    absorbed: &absorbed
                )
            }
        }
        for index in saved.indices {
            saved[index].commits += absorbed[saved[index].id] ?? []
        }

        let hiddenIDs = Set(active.filter(\.isHidden).map(\.id))
        let isHidden = { (entry: DraftEntry) in entry.storedID.map { hiddenIDs.contains($0) } ?? false }

        return Draft(
            entries: markingOverlaps((estimated + saved.filter { !isHidden($0) }).sorted(by: chronologically)),
            hidden: saved.filter(isHidden).sorted(by: chronologically)
        )
    }

    private static func estimatedEntries(
        in block: TimeBlock,
        opensSession: Bool,
        excluding claimed: Set<String>,
        timed: [DraftEntry],
        absorbed: inout [String: [Commit]]
    ) -> [DraftEntry] {
        var entries: [DraftEntry] = []
        var run: [Commit] = []
        var runStart = block.start

        func closeRun() {
            guard let first = run.first, let last = run.last else { return }
            entries.append(
                DraftEntry(
                    id: "estimated-\(first.fingerprint)",
                    storedID: nil,
                    origin: .estimated,
                    project: block.project,
                    reference: first.repository,
                    start: min(runStart, last.authorDate),
                    end: last.authorDate,
                    activity: "",
                    note: "",
                    commits: run,
                    commitKeys: run.map(\.fingerprint),
                    // Solo cuando el inicio es una suposición; en mitad de una sesión ya está medido.
                    warnings: opensSession && runStart == block.start && startsWithBurst(run) ? [.commitBurst] : []
                ))
            run = []
        }

        for commit in block.commits {
            if claimed.contains(commit.fingerprint) {
                closeRun()
                // Los commits nuevos de un bloque ya corregido solo suman desde el último corregido.
                runStart = commit.authorDate
            } else if let cover = timed.first(where: { $0.start <= commit.authorDate && commit.authorDate <= $0.end }) {
                // El cronómetro ya mide ese rato: estimarlo además lo contaría dos veces.
                closeRun()
                absorbed[cover.id, default: []].append(commit)
                runStart = cover.end
            } else {
                for interval in timed where interval.end < commit.authorDate && interval.end > runStart {
                    closeRun()
                    runStart = interval.end
                }
                run.append(commit)
            }
        }
        closeRun()
        return entries
    }

    private static func entry(
        from stored: StoredEntry,
        project: String,
        commitsByKey: [String: Commit]
    ) -> DraftEntry {
        DraftEntry(
            id: stored.id.uuidString,
            storedID: stored.id,
            origin: stored.commitKeys.isEmpty ? .manual : .edited,
            project: project,
            reference: stored.project,
            start: stored.start,
            end: stored.end,
            activity: stored.activity ?? "",
            note: stored.note,
            commits: stored.commitKeys.compactMap { commitsByKey[$0] },
            commitKeys: stored.commitKeys,
            isTimed: stored.isTimed == true
        )
    }

    private static func startsWithBurst(_ commits: [Commit]) -> Bool {
        guard commits.count >= burstSize else { return false }
        return commits[burstSize - 1].authorDate.timeIntervalSince(commits[0].authorDate) <= burstWindow
    }

    // El solape se avisa y no se recorta: las horas del usuario no se cambian por su cuenta.
    private static func markingOverlaps(_ sorted: [DraftEntry]) -> [DraftEntry] {
        var entries = sorted

        for first in entries.indices {
            for second in entries.indices.dropFirst(first + 1) {
                // Están ordenadas por inicio: ninguna posterior puede coincidir ya.
                guard entries[second].start < entries[first].end else { break }
                guard entries[first].sharedDuration(with: entries[second]) >= minimumOverlap else { continue }

                entries[first].warnings.insert(.overlap)
                entries[first].overlapping.append(entries[second].id)
                entries[second].warnings.insert(.overlap)
                entries[second].overlapping.append(entries[first].id)
            }
        }
        return entries
    }

    private static func chronologically(_ a: DraftEntry, _ b: DraftEntry) -> Bool {
        (a.start, a.end, a.id) < (b.start, b.end, b.id)
    }
}
