import Foundation

/// Cuánto se aparta la estimación de las horas que el usuario ha decidido. Las diferencias son estimado menos real.
public struct EstimationAccuracy: Sendable, Equatable {
    public struct Sample: Sendable, Equatable {
        public let entryID: UUID
        public let project: String
        public let start: Date
        public let estimated: TimeInterval
        public let actual: TimeInterval

        public var difference: TimeInterval { estimated - actual }
    }

    public struct Week: Sendable, Equatable {
        public let start: Date
        public let estimated: TimeInterval
        public let actual: TimeInterval

        public var difference: TimeInterval { estimated - actual }
    }

    // Las horas se editan por minutos: por debajo no hay corrección.
    private static let tolerance: TimeInterval = 60

    public let corrected: [Sample]
    /// Dadas por buenas sin cambiar la duración. Van aparte porque favorecen a la estimación actual.
    public let confirmed: [Sample]
    /// Correcciones cuyos commits ya no se encuentran todos.
    public let unmatched: Int

    public var meanAbsoluteError: TimeInterval? { mean(corrected.map { abs($0.difference) }) }
    public var bias: TimeInterval? { mean(corrected.map(\.difference)) }

    public static func measure(
        sessions: [WorkSession],
        stored: [StoredEntry],
        settings: WorkSettings = WorkSettings()
    ) -> EstimationAccuracy {
        let excluded = settings.excludedReferences
        // Lo oculto no dice cuánto duró el trabajo, solo que no se quiere ver.
        let active = stored.filter { $0.discardedAt == nil && !excluded.contains($0.project) }
        let timed = active.filter { $0.isTimed == true && !$0.isHidden }
        let estimates = estimatedTimes(in: sessions, timed: timed, settings: settings)

        var corrected: [Sample] = []
        var confirmed: [Sample] = []
        var unmatched = 0

        for entry in active where !entry.isHidden && entry.isTimed != true && !entry.commitKeys.isEmpty {
            let found = entry.commitKeys.compactMap { estimates[$0] }
            guard found.count == entry.commitKeys.count else {
                unmatched += 1
                continue
            }
            let sample = Sample(
                entryID: entry.id,
                project: settings.key(for: entry.project),
                start: entry.start,
                estimated: found.reduce(0, +),
                actual: entry.end.timeIntervalSince(entry.start)
            )
            if abs(sample.difference) < tolerance {
                confirmed.append(sample)
            } else {
                corrected.append(sample)
            }
        }

        let chronologically = { (a: Sample, b: Sample) in
            (a.start, a.entryID.uuidString) < (b.start, b.entryID.uuidString)
        }
        return EstimationAccuracy(
            corrected: corrected.sorted(by: chronologically),
            confirmed: confirmed.sorted(by: chronologically),
            unmatched: unmatched
        )
    }

    /// Totales semanales de las entradas corregidas.
    public func weeks(calendar: Calendar) -> [Week] {
        let grouped = Dictionary(grouping: corrected) {
            calendar.dateInterval(of: .weekOfYear, for: $0.start)?.start ?? $0.start
        }
        return grouped.map { start, samples in
            Week(
                start: start,
                estimated: samples.reduce(0) { $0 + $1.estimated },
                actual: samples.reduce(0) { $0 + $1.actual }
            )
        }
        .sorted { $0.start < $1.start }
    }

    private static func estimatedTimes(
        in sessions: [WorkSession],
        timed: [StoredEntry],
        settings: WorkSettings
    ) -> [String: TimeInterval] {
        var times: [String: TimeInterval] = [:]
        for block in sessions.flatMap(\.blocks) {
            let timerEnds = timed.filter { settings.key(for: $0.project) == block.project }.map(\.end)
            var previous = block.start
            for commit in block.commits {
                // Igual que en el borrador: lo que ya midió el cronómetro no se vuelve a estimar.
                let covered = timerEnds.filter { $0 <= commit.authorDate }.max() ?? previous
                times[commit.fingerprint] = commit.authorDate.timeIntervalSince(max(previous, covered))
                previous = commit.authorDate
            }
        }
        return times
    }

    private func mean(_ values: [TimeInterval]) -> TimeInterval? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }
}
