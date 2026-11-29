import Foundation
import SwiftUI
import WorklogCore

extension TimeInterval {
    var hoursText: String {
        let minutes = Int((self / 60).rounded())
        let (hours, rest) = (minutes / 60, minutes % 60)
        if hours == 0 { return "\(rest) min" }
        return rest == 0 ? "\(hours) h" : "\(hours) h \(rest) min"
    }
}

extension Date {
    var dayTitle: String {
        if Calendar.current.isDateInToday(self) { return "Hoy" }
        if Calendar.current.isDateInYesterday(self) { return "Ayer" }
        return formatted(.dateTime.weekday(.wide).day())
    }

    var timeText: String {
        formatted(date: .omitted, time: .shortened)
    }
}

extension Sequence where Element == DraftEntry {
    var totalDuration: TimeInterval {
        reduce(0) { $0 + $1.duration }
    }

    func starting(in component: Calendar.Component, of date: Date) -> [DraftEntry] {
        filter { Calendar.current.isDate($0.start, equalTo: date, toGranularity: component) }
    }
}

extension AppModel {
    private static let palette: [Color] = [.blue, .orange, .purple, .teal, .pink, .brown]

    func color(of key: String) -> Color {
        guard let index = settings.keys.firstIndex(of: key) else { return .gray }
        return Self.palette[index % Self.palette.count]
    }
}
