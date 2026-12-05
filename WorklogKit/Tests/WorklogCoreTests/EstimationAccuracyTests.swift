import Foundation
import Testing

@testable import WorklogCore

private func date(_ minute: Int) -> Date {
    Date(timeIntervalSince1970: TimeInterval(1_767_225_600 + minute * 60))
}

private func commit(_ minute: Int, hash: String? = nil) -> Commit {
    Commit(
        hash: hash ?? "hash-\(minute)",
        repository: "app",
        authorEmail: "me@example.com",
        authorDate: date(minute),
        committerDate: date(minute),
        subject: "feat: \(minute)"
    )
}

private func sessions(_ commits: [Commit]) -> [WorkSession] {
    SessionEstimator.sessions(from: commits, project: \.repository)
}

private func estimate(_ commits: [Commit], _ book: EntryBook = EntryBook()) -> DraftEntry {
    DraftBuilder.draft(sessions: sessions(commits), stored: book.entries).entries.first { $0.origin == .estimated }!
}

private func correct(_ commits: [Commit], in book: inout EntryBook, from start: Int, to end: Int) {
    book.save(estimate(commits, book), project: "app", start: date(start), end: date(end), note: "")
}

private func measure(_ commits: [Commit], _ book: EntryBook) -> EstimationAccuracy {
    EstimationAccuracy.measure(sessions: sessions(commits), stored: book.entries)
}

@Test func aCorrectionIsComparedWithItsEstimate() {
    let commits = [commit(0), commit(60)]
    var book = EntryBook()
    correct(commits, in: &book, from: -60, to: 60)

    let result = measure(commits, book)

    #expect(result.corrected.map(\.estimated) == [90 * 60])
    #expect(result.corrected.map(\.actual) == [120 * 60])
    #expect(result.meanAbsoluteError == TimeInterval(30 * 60))
    #expect(result.bias == TimeInterval(-30 * 60))
}

@Test func anUnchangedDurationCountsAsConfirmed() {
    var book = EntryBook()
    correct([commit(0)], in: &book, from: -30, to: 0)

    let result = measure([commit(0)], book)

    #expect(result.corrected.isEmpty)
    #expect(result.confirmed.count == 1)
    #expect(result.meanAbsoluteError == nil)
}

@Test func laterCommitsDoNotChangeAnEarlierSample() {
    var book = EntryBook()
    correct([commit(0)], in: &book, from: -60, to: 0)

    #expect(measure([commit(0), commit(45)], book).corrected.map(\.estimated) == [30 * 60])
}

@Test func timedMinutesAreNotEstimatedAgain() {
    var book = EntryBook()
    book.record(RunningTimer(project: "app", start: date(-10)), end: date(20))
    correct([commit(0), commit(45)], in: &book, from: 20, to: 45)

    let result = measure([commit(0), commit(45)], book)

    #expect(result.confirmed.map(\.estimated) == [25 * 60])
}

@Test func missingCommitsAreReportedAsUnmatched() {
    var book = EntryBook()
    correct([commit(0)], in: &book, from: -60, to: 0)

    let result = measure([], book)

    #expect(result.unmatched == 1)
    #expect(result.corrected.isEmpty)
}

@Test func hiddenAndRevertedEntriesAreIgnored() {
    var book = EntryBook()
    book.hide(estimate([commit(0)]))
    let id = book.save(estimate([commit(600)]), project: "app", start: date(500), end: date(600), note: "")
    book.revertToEstimate(id)

    let result = measure([commit(0), commit(600)], book)

    #expect(result.corrected.isEmpty)
    #expect(result.confirmed.isEmpty)
    #expect(result.unmatched == 0)
}

@Test func totalsAreGroupedByWeek() {
    let nextWeek = 7 * 24 * 60
    var book = EntryBook()
    correct([commit(0)], in: &book, from: -60, to: 0)
    correct([commit(0), commit(nextWeek)], in: &book, from: nextWeek - 10, to: nextWeek)
    var calendar = Calendar(identifier: .iso8601)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!

    let weeks = measure([commit(0), commit(nextWeek)], book).weeks(calendar: calendar)

    #expect(weeks.map(\.difference) == [-30 * 60, 20 * 60])
}
