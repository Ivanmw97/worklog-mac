import Foundation

public enum DraftBuilder {
    private static let burstSize = 3
    private static let burstWindow: TimeInterval = 120
    // Con menos de un minuto no se ve en pantalla qué habría que corregir.
    private static let minimumOverlap: TimeInterval = 60
    private static let minimumDuration: TimeInterval = 60

    public static func draft(
        sessions: [WorkSession],
        stored: [StoredEntry],
        settings: WorkSettings = WorkSettings(),
        events: [CalendarEvent] = []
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

        let (meetings, pending) = calendarEntries(from: events, claimed: claimed, recorded: saved, settings: settings)

        var absorbed: [String: [Commit]] = [:]
        let estimated = sessions.flatMap { session in
            session.blocks.enumerated().flatMap { index, block in
                // Una reunión ocupa su rato sea cual sea el proyecto que se estaba estimando.
                let covering = (timed.filter { $0.project == block.project } + meetings).sorted(by: chronologically)
                if block.isFused {
                    return fusedEntries(
                        in: block,
                        excluding: claimed,
                        decided: saved.filter { !$0.isTimed && $0.project == block.project },
                        timed: covering,
                        absorbed: &absorbed
                    )
                }
                return estimatedEntries(
                    in: block,
                    opensSession: index == 0,
                    excluding: claimed,
                    timed: covering,
                    absorbed: &absorbed
                )
            }
        }
        for index in saved.indices {
            saved[index].commits += absorbed[saved[index].id] ?? []
        }
        var attended = meetings
        for index in attended.indices {
            let commits = absorbed[attended[index].id] ?? []
            attended[index].commits = commits
            // Al guardar la reunión, sus commits no deben volver a estimarse.
            attended[index].commitKeys += commits.map(\.fingerprint)
        }

        let hiddenIDs = Set(active.filter(\.isHidden).map(\.id))
        let isHidden = { (entry: DraftEntry) in entry.storedID.map { hiddenIDs.contains($0) } ?? false }

        return Draft(
            entries: markingOverlaps(
                (estimated + attended + saved.filter { !isHidden($0) }).sorted(by: chronologically)),
            hidden: saved.filter(isHidden).sorted(by: chronologically),
            pending: pending
        )
    }

    private static func calendarEntries(
        from events: [CalendarEvent],
        claimed: Set<String>,
        recorded: [DraftEntry],
        settings: WorkSettings
    ) -> (entries: [DraftEntry], pending: [CalendarEvent]) {
        var entries: [DraftEntry] = []
        var pending: [CalendarEvent] = []

        for event in events where !claimed.contains(event.key) && !settings.ignoresEvents(titled: event.title) {
            let duration = event.end.timeIntervalSince(event.start)
            let covered = recorded.reduce(0) { total, entry in
                total + max(min(entry.end, event.end).timeIntervalSince(max(entry.start, event.start)), 0)
            }
            // Si ya se apuntó o cronometró casi todo ese rato, el evento no añade nada.
            guard covered < duration / 2 else { continue }

            guard
                let project = CalendarRules.project(
                    for: event.title, remembered: settings.calendarAnswers ?? [:], settings: settings)
            else {
                pending.append(event)
                continue
            }
            entries.append(
                DraftEntry(
                    id: "estimated-\(event.key)",
                    storedID: nil,
                    origin: .estimated,
                    project: project,
                    reference: project,
                    start: event.start,
                    end: event.end,
                    activity: "Reunión",
                    note: event.title,
                    commits: [],
                    commitKeys: [event.key]
                ))
        }
        return (entries, pending)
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

    private struct Evidence {
        let date: Date
        let key: String
        let repository: String
        let commit: Commit?
    }

    private static func fusedEntries(
        in block: TimeBlock,
        excluding claimed: Set<String>,
        decided: [DraftEntry],
        timed: [DraftEntry],
        absorbed: inout [String: [Commit]]
    ) -> [DraftEntry] {
        let evidence =
            (block.commits.map {
                Evidence(date: $0.authorDate, key: $0.fingerprint, repository: $0.repository, commit: $0)
            }
            + block.marks.map { Evidence(date: $0.date, key: $0.key, repository: $0.repository, commit: nil) })
            .sorted { ($0.date, $0.key) < ($1.date, $1.key) }
        // Las marcas anteriores a un commit ya corregido forman parte de esa corrección.
        let lastClaimed = block.commits.filter { claimed.contains($0.fingerprint) }.map(\.authorDate).max()

        var entries: [DraftEntry] = []
        var run: [Evidence] = []
        var runStart = block.start

        func closeRun(at end: Date) {
            defer { run = [] }
            guard let first = run.first, end.timeIntervalSince(runStart) >= minimumDuration else { return }
            let commits = run.compactMap(\.commit)
            entries.append(
                DraftEntry(
                    id: "estimated-\(first.key)",
                    storedID: nil,
                    origin: .estimated,
                    project: block.project,
                    reference: first.repository,
                    start: runStart,
                    end: end,
                    activity: "",
                    note: "",
                    commits: commits,
                    commitKeys: run.map(\.key)
                ))
        }

        func cut() {
            if let last = run.last {
                closeRun(at: last.date)
            }
        }

        for item in evidence {
            let owner = decided.first { $0.start <= item.date && item.date <= $0.end }
            let isCorrected = item.commit == nil && (owner != nil || lastClaimed.map { item.date <= $0 } == true)

            if claimed.contains(item.key) || isCorrected {
                cut()
                runStart = max(runStart, item.date, owner?.end ?? item.date)
            } else if let cover = timed.first(where: { $0.start <= item.date && item.date <= $0.end }) {
                cut()
                if let commit = item.commit {
                    absorbed[cover.id, default: []].append(commit)
                }
                runStart = max(runStart, cover.end)
            } else {
                for interval in timed where interval.end < item.date && interval.end > runStart {
                    cut()
                    runStart = interval.end
                }
                run.append(item)
            }
        }

        if let last = run.last {
            // El margen final no invade horas que ya están apuntadas.
            let taken = (decided + timed).map(\.start).filter { $0 >= last.date }.min()
            closeRun(at: min(block.end, taken ?? block.end))
        }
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
