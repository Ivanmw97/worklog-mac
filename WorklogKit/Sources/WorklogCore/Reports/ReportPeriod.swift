import Foundation

public enum ReportPeriod: Sendable, Hashable, CaseIterable {
    case thisMonth, previousMonth, custom

    /// Del primer al último día; `nil` cuando las fechas se eligen a mano.
    public func days(now: Date, calendar: Calendar) -> ClosedRange<Date>? {
        switch self {
        case .thisMonth:
            Self.days(inMonthOf: now, now: now, calendar: calendar)
        case .previousMonth:
            calendar.date(byAdding: .month, value: -1, to: now)
                .flatMap { Self.days(inMonthOf: $0, now: now, calendar: calendar) }
        case .custom:
            nil
        }
    }

    /// El mes en curso llega hasta hoy; los demás, hasta su último día.
    public static func days(inMonthOf month: Date, now: Date, calendar: Calendar) -> ClosedRange<Date>? {
        guard let interval = calendar.dateInterval(of: .month, for: month) else { return nil }
        let isCurrent = now >= interval.start && now < interval.end
        return interval.start ... (isCurrent ? now : interval.end.addingTimeInterval(-1))
    }

    public static func matching(firstDay: Date, lastDay: Date, now: Date, calendar: Calendar) -> ReportPeriod {
        let match = [thisMonth, previousMonth].first { period in
            guard let days = period.days(now: now, calendar: calendar) else { return false }
            return calendar.isDate(firstDay, inSameDayAs: days.lowerBound)
                && calendar.isDate(lastDay, inSameDayAs: days.upperBound)
        }
        return match ?? .custom
    }
}
