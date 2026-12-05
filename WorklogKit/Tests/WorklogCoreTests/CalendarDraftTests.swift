import Foundation
import Testing

@testable import WorklogCore

private func date(_ minute: Int) -> Date {
    Date(timeIntervalSince1970: TimeInterval(1_767_225_600 + minute * 60))
}

private let meeting = CalendarEvent(
    id: "1", calendarID: "work", title: "Revisión tienda", start: date(0), end: date(30))

private let settings = WorkSettings(repositoryPaths: ["/dev/tienda"], emails: ["me@example.com"])

private func commit(_ minute: Int) -> Commit {
    Commit(
        hash: "hash-\(minute)", repository: "/dev/tienda", authorEmail: "me@example.com",
        authorDate: date(minute), committerDate: date(minute), subject: "feat: \(minute)")
}

private func draft(
    _ commits: [Commit] = [],
    stored: [StoredEntry] = [],
    settings: WorkSettings = settings,
    events: [CalendarEvent] = [meeting]
) -> Draft {
    DraftBuilder.draft(
        sessions: SessionEstimator.sessions(from: commits, for: settings),
        stored: stored, settings: settings, events: events)
}

@Test func aRecognisedEventBecomesAProposedEntry() {
    let entries = draft().entries

    #expect(entries.map(\.note) == ["Revisión tienda"])
    #expect(entries.allSatisfy { $0.isFromCalendar && $0.origin == .estimated })
}

@Test func anUnknownEventWaitsForAnAnswer() {
    let unknown = CalendarEvent(id: "2", calendarID: "work", title: "Daily", start: date(0), end: date(15))
    var answered = settings

    #expect(draft(events: [unknown]).entries.isEmpty)
    #expect(draft(events: [unknown]).pending == [unknown])

    answered.assignEvents(titled: "Daily", to: "/dev/tienda")
    #expect(draft(settings: answered, events: [unknown]).entries.count == 1)

    answered.ignoreEvents(titled: "Daily")
    #expect(draft(settings: answered, events: [unknown]) == Draft())
}

@Test func aMeetingTakesPriorityOverTheEstimate() {
    let entries = draft([commit(45)]).entries

    #expect(entries.count == 2)
    #expect(entries.allSatisfy { $0.overlapping.isEmpty })
}

@Test func aSavedMeetingKeepsItsCommitsAndIsNotProposedAgain() throws {
    let original = try #require(draft([commit(10)]).entries.first)
    var book = EntryBook()
    book.save(original, project: original.project, start: original.start, end: original.end, note: original.note)

    #expect(draft([commit(10)], stored: book.entries).entries.map(\.origin) == [.edited])
}
