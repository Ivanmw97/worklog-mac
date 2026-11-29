import Foundation
import WorklogCore

extension TimeInterval {
    var hoursText: String {
        let minutes = Int((self / 60).rounded())
        return "\(minutes / 60) h \(minutes % 60) min"
    }
}

extension Sequence where Element == WorkSession {
    var totalDuration: TimeInterval {
        reduce(0) { $0 + $1.duration }
    }

    func starting(in component: Calendar.Component, of date: Date) -> [WorkSession] {
        filter { Calendar.current.isDate($0.start, equalTo: date, toGranularity: component) }
    }
}
