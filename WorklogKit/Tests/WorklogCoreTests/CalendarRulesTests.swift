import Foundation
import Testing

@testable import WorklogCore

private func date(_ minute: Int) -> Date {
    Date(timeIntervalSince1970: TimeInterval(1_767_225_600 + minute * 60))
}

private func event(
    _ id: String,
    calendar: String = "work",
    from: Int = 0,
    to: Int = 30,
    isAllDay: Bool = false,
    isDeclined: Bool = false
) -> CalendarEvent {
    CalendarEvent(
        id: id, calendarID: calendar, title: id, start: date(from), end: date(to),
        isAllDay: isAllDay, isDeclined: isDeclined)
}

private let settings = WorkSettings(repositoryPaths: ["/dev/tienda", "/dev/blog"])

@Test func onlyFinishedEventsThatCanBeWorkCount() {
    let events = [
        event("kept"),
        event("personal", calendar: "home"),
        event("holiday", isAllDay: true),
        event("declined", isDeclined: true),
        event("future", from: 100, to: 130),
    ]

    #expect(CalendarRules.worked(events, calendars: ["work"], until: date(60)).map(\.id) == ["kept"])
}

@Test func aProjectNamedInTheTitleIsRecognised() {
    #expect(CalendarRules.project(for: "Revisión: Tienda", remembered: [:], settings: settings) == "/dev/tienda")
    #expect(CalendarRules.project(for: "Tiendas del centro", remembered: [:], settings: settings) == nil)
    #expect(CalendarRules.project(for: "Tienda y blog", remembered: [:], settings: settings) == nil)
}

@Test func theRememberedAnswerWins() {
    let remembered = [CalendarRules.normalized("Daily"): "/dev/blog"]

    #expect(CalendarRules.project(for: "¡DAILY!", remembered: remembered, settings: settings) == "/dev/blog")
}
