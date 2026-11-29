import Foundation
import SwiftUI
import WorklogCore

extension TimeInterval {
    var hoursText: String {
        let minutes = Int((self / 60).rounded())
        return "\(minutes / 60) h \(minutes % 60) min"
    }
}

extension Date {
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

    func color(of path: String) -> Color {
        guard let index = repositories.firstIndex(of: path) else { return .gray }
        return Self.palette[index % Self.palette.count]
    }
}
