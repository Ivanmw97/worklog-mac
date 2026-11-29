import Foundation

public struct WeekSummary: Sendable, Equatable {
    public struct Day: Sendable, Equatable {
        public let date: Date
        public let duration: TimeInterval
    }

    public let days: [Day]
    public let totals: [String: TimeInterval]

    /// Parte de la semana que sale de los commits y el usuario aún no ha confirmado.
    public let estimated: TimeInterval

    public var duration: TimeInterval { days.reduce(0) { $0 + $1.duration } }

    public init(entries: [DraftEntry], containing date: Date, calendar: Calendar) {
        let start = calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
        let dates = (0 ..< 7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
        let byDay = Dictionary(grouping: entries) { calendar.startOfDay(for: $0.start) }
        let ofWeek = dates.flatMap { byDay[$0] ?? [] }

        days = dates.map { day in
            Day(date: day, duration: (byDay[day] ?? []).reduce(0) { $0 + $1.duration })
        }
        estimated = ofWeek.filter { $0.origin == .estimated }.reduce(0) { $0 + $1.duration }
        totals = ofWeek.reduce(into: [:]) { $0[$1.project, default: 0] += $1.duration }
    }
}
