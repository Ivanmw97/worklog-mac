import Foundation
import Testing

@testable import WorklogCore

private func date(_ minute: Int) -> Date {
    Date(timeIntervalSince1970: TimeInterval(1_767_225_600 + minute * 60))
}

private func commit(_ minute: Int, repository: String = "app") -> Commit {
    Commit(
        hash: "\(repository)-\(minute)",
        repository: repository,
        authorEmail: "me@example.com",
        authorDate: date(minute),
        committerDate: date(minute),
        subject: "feat: \(minute)"
    )
}

private func draft(_ commits: [Commit], _ book: EntryBook) -> Draft {
    let sessions = SessionEstimator.sessions(from: commits, project: \.repository)
    return DraftBuilder.draft(sessions: sessions, stored: book.entries)
}

private func timed(from start: Int, to end: Int, project: String = "app") -> EntryBook {
    var book = EntryBook()
    book.record(RunningTimer(project: project, start: date(start)), end: date(end))
    return book
}

private func minutes(of draft: Draft) -> [Int] {
    draft.entries.map { Int($0.duration / 60) }
}

@Test func commitsMadeWhileTimingBelongToTheTimer() {
    let result = draft([commit(30), commit(60)], timed(from: 0, to: 90))

    #expect(minutes(of: result) == [90])
    #expect(result.entries[0].commits.count == 2)
    #expect(result.entries[0].commitKeys.isEmpty)
}

@Test func theNextEstimateStartsWhereTheTimerStopped() {
    let result = draft([commit(60), commit(100)], timed(from: 0, to: 90))

    #expect(minutes(of: result) == [90, 10])
    #expect(result.entries.allSatisfy { $0.warnings.isEmpty })
}

@Test func theLeadTimeDoesNotReachIntoTheTimer() {
    let result = draft([commit(95)], timed(from: 0, to: 90))

    #expect(minutes(of: result) == [90, 5])
}

@Test func aTimerBetweenTwoCommitsSplitsTheEstimate() {
    let result = draft([commit(0), commit(100)], timed(from: 20, to: 80))

    #expect(result.entries.map(\.origin) == [.estimated, .manual, .estimated])
    #expect(minutes(of: result) == [30, 60, 20])
}

@Test func aTimerOnAnotherProjectIsOnlyFlagged() {
    let result = draft([commit(30)], timed(from: 0, to: 60, project: "other"))

    #expect(result.entries.count == 2)
    #expect(result.entries.allSatisfy { $0.warnings.contains(.overlap) })
}

@Test func deletingTimedHoursBringsTheEstimateBack() {
    var book = timed(from: 0, to: 90)
    book.hide(draft([commit(30)], book).entries[0])

    #expect(draft([commit(30)], book).entries.map(\.origin) == [.estimated])
}

@Test func editingTimedHoursKeepsThemTimedAndRecordingTwiceDoesNotDuplicate() {
    let timer = RunningTimer(project: "app", activity: "Investigación", start: date(0))
    var book = EntryBook()
    book.record(timer, end: date(60))
    book.record(timer, end: date(60))
    book.save(draft([], book).entries[0], project: "app", start: date(0), end: date(75), note: "ajustado")

    #expect(book.entries.count == 1)
    #expect(book.entries[0].isTimed == true)
}

@Test func theTimerStoreRemembersAndForgets() throws {
    let url = FileManager.default.temporaryDirectory.appending(path: "worklog-\(UUID().uuidString)/timer.json")
    let store = TimerStore(url: url)
    defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
    let timer = RunningTimer(project: "app", start: date(0))

    #expect(try store.load() == nil)
    try store.save(timer)
    #expect(try store.load() == timer)
    try store.save(nil)
    #expect(try store.load() == nil)
}
