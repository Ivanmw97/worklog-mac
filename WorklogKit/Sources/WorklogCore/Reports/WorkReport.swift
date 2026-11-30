import Foundation

public enum ReportDetail: Sendable, Equatable {
    case entries, activities
}

public struct ReportQuery: Sendable, Equatable {
    public var project: String
    public var firstDay: Date
    public var lastDay: Date
    public var includesEstimates: Bool
    public var detail: ReportDetail
    public var includesCommits: Bool
    /// Sin tarifa es un informe de horas, sin importes.
    public var rate: Decimal?
    public var taxPercent: Decimal?

    public init(
        project: String,
        firstDay: Date,
        lastDay: Date,
        includesEstimates: Bool = false,
        detail: ReportDetail = .entries,
        includesCommits: Bool = false,
        rate: Decimal? = nil,
        taxPercent: Decimal? = nil
    ) {
        self.project = project
        self.firstDay = firstDay
        self.lastDay = lastDay
        self.includesEstimates = includesEstimates
        self.detail = detail
        self.includesCommits = includesCommits
        self.rate = rate
        self.taxPercent = taxPercent
    }
}

public struct ReportLine: Sendable, Equatable {
    /// `nil` cuando la línea resume un tipo de trabajo.
    public let date: Date?
    public let activity: String
    public let note: String
    public let commits: [String]
    public let minutes: Int
    public let amount: Decimal?
}

public struct WorkReport: Sendable, Equatable {
    public let lines: [ReportLine]
    public let minutes: Int
    public let subtotal: Decimal?
    public let tax: Decimal?
    public let total: Decimal?
    /// Estimaciones sin revisar que se han dejado fuera.
    public let omittedEstimateMinutes: Int
    /// Entradas incluidas que comparten tiempo con otras, de este u otro proyecto.
    public let overlappingEntries: Int

    public static func make(from entries: [DraftEntry], query: ReportQuery, calendar: Calendar) -> WorkReport {
        let from = calendar.startOfDay(for: query.firstDay)
        let lastStart = calendar.startOfDay(for: query.lastDay)
        let until = calendar.date(byAdding: .day, value: 1, to: lastStart) ?? lastStart

        let inRange =
            entries
            .filter { $0.project == query.project && $0.start >= from && $0.start < until && minutes(of: $0) > 0 }
            .sorted { ($0.start, $0.id) < ($1.start, $1.id) }
        let included = inRange.filter { query.includesEstimates || $0.origin != .estimated }
        let omitted = inRange.filter { !query.includesEstimates && $0.origin == .estimated }

        let lines: [ReportLine]
        switch query.detail {
        case .entries:
            lines = included.map { entry in
                line(
                    date: entry.start,
                    activity: entry.activity,
                    note: entry.note,
                    commits: query.includesCommits ? entry.commits.map(\.subject) : [],
                    minutes: minutes(of: entry),
                    rate: query.rate
                )
            }
        case .activities:
            lines = Dictionary(grouping: included, by: \.activity)
                .sorted { $0.key < $1.key }
                .map { activity, group in
                    line(
                        date: nil,
                        activity: activity,
                        note: "",
                        commits: query.includesCommits ? group.flatMap(\.commits).map(\.subject) : [],
                        minutes: group.reduce(0) { $0 + minutes(of: $1) },
                        rate: query.rate
                    )
                }
        }

        // Los totales suman las líneas ya redondeadas para que la tabla cuadre.
        let subtotal = query.rate.map { _ in lines.reduce(Decimal(0)) { $0 + ($1.amount ?? 0) } }
        let tax = subtotal.flatMap { amount in query.taxPercent.map { cents(amount * $0 / 100) } }

        return WorkReport(
            lines: lines,
            minutes: lines.reduce(0) { $0 + $1.minutes },
            subtotal: subtotal,
            tax: tax,
            total: subtotal.map { $0 + (tax ?? 0) },
            omittedEstimateMinutes: omitted.reduce(0) { $0 + minutes(of: $1) },
            overlappingEntries: included.filter { $0.warnings.contains(.overlap) }.count
        )
    }

    private static func line(
        date: Date?,
        activity: String,
        note: String,
        commits: [String],
        minutes: Int,
        rate: Decimal?
    ) -> ReportLine {
        ReportLine(
            date: date,
            activity: activity,
            note: note,
            commits: commits,
            minutes: minutes,
            amount: rate.map { cents($0 * Decimal(minutes) / 60) }
        )
    }

    private static func minutes(of entry: DraftEntry) -> Int {
        Int((entry.duration / 60).rounded())
    }

    private static func cents(_ value: Decimal) -> Decimal {
        var input = value
        var result = Decimal()
        NSDecimalRound(&result, &input, 2, .plain)
        return result
    }
}
