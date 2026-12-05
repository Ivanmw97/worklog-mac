import Foundation
import Testing

@testable import WorklogCore

private func date(_ minute: Int) -> Date {
    Date(timeIntervalSince1970: TimeInterval(1_767_225_600 + minute * 60))
}

private func commit(_ minute: Int) -> Commit {
    Commit(
        hash: "hash-\(minute)",
        repository: "/work/app",
        authorEmail: "me@example.com",
        authorDate: date(minute),
        committerDate: date(minute),
        subject: "feat: \(minute)"
    )
}

private func saves(_ minutes: [Int]) -> [ActivitySignal] {
    minutes.map { ActivitySignal(source: .editorSave, date: date($0), repository: "/work/app") }
}

private func settings(reading: Bool = true) -> WorkSettings {
    var settings = WorkSettings(repositoryPaths: ["/work/app"], emails: ["me@example.com"])
    settings.setReads(.editorSave, reading)
    return settings
}

private func draft(
    _ commits: [Commit],
    _ signals: [ActivitySignal],
    stored: [StoredEntry] = [],
    settings: WorkSettings = settings()
) -> Draft {
    let sessions = SessionEstimator.sessions(from: commits, signals: signals, for: settings)
    return DraftBuilder.draft(sessions: sessions, stored: stored, settings: settings)
}

private func minutes(_ entry: DraftEntry) -> Int {
    Int(entry.duration / 60)
}

@Test func withEverySourceOffSignalsChangeNothing() {
    let off = settings(reading: false)

    #expect(draft([], saves([0, 10]), settings: off).entries.isEmpty)
    #expect(draft([commit(0)], saves([-60]), settings: off) == draft([commit(0)], [], settings: off))
}

@Test func activityWithoutCommitsBecomesAnEntry() {
    let entries = draft([], saves([0, 10, 20])).entries

    #expect(entries.map(minutes) == [30])
    #expect(entries.map(\.markCount) == [3])
}

@Test func activityAfterTheLastCommitCounts() {
    let entries = draft([commit(0)], saves([10, 20])).entries

    #expect(entries.map(minutes) == [30])
    #expect(entries.flatMap(\.commits).count == 1)
}

@Test func aCorrectedEntryWithoutCommitsIsNotEstimatedAgain() throws {
    let signals = saves([0, 10, 20])
    let original = try #require(draft([], signals).entries.first)
    var book = EntryBook()
    book.save(original, project: original.project, start: date(10), end: date(20), note: "")

    let entries = draft([], signals, stored: book.entries).entries

    #expect(entries.map(\.origin) == [.edited])
    #expect(entries.map(minutes) == [10])
}

@Test func laterActivityOnlyAddsTimeAfterTheCorrection() throws {
    let original = try #require(draft([], saves([0, 10])).entries.first)
    var book = EntryBook()
    book.save(original, project: original.project, start: original.start, end: original.end, note: "")

    let entries = draft([], saves([0, 10, 20, 30]), stored: book.entries).entries

    #expect(entries.count == 2)
    #expect(entries.allSatisfy { $0.overlapping.isEmpty })
}

@Test func enablingASourceDoesNotReopenACorrectedCommit() throws {
    let off = settings(reading: false)
    let original = try #require(draft([commit(60)], [], settings: off).entries.first)
    var book = EntryBook()
    book.save(original, project: original.project, start: date(50), end: date(60), note: "")

    let entries = draft([commit(60)], saves([20, 30, 40, 50]), stored: book.entries).entries

    #expect(entries.map(\.origin) == [.edited])
}

@Test func activityDuringATimerIsNotEstimated() {
    var book = EntryBook()
    book.record(RunningTimer(project: "/work/app", activity: "", note: "", start: date(-10)), end: date(40))

    let entries = draft([], saves([0, 10, 20]), stored: book.entries).entries

    #expect(entries.map(\.isTimed) == [true])
}
