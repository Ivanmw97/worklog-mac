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

private func draft(_ commits: [Commit], _ book: EntryBook = EntryBook()) -> Draft {
    let sessions = SessionEstimator.sessions(from: commits, project: \.repository)
    return DraftBuilder.draft(sessions: sessions, stored: book.entries)
}

@Test func withoutChangesTheDraftIsTheEstimate() {
    let result = draft([commit(0), commit(60)])

    #expect(result.entries.map(\.origin) == [.estimated])
    #expect(result.entries.map(\.duration) == [90 * 60])
}

@Test func aCorrectionSurvivesRereadingAndRebasing() {
    var book = EntryBook()
    book.save(draft([commit(0)]).entries[0], project: "app", start: date(-180), end: date(0), note: "long one")

    let result = draft([commit(0, hash: "rebased")], book)

    #expect(result.entries.map(\.origin) == [.edited])
    #expect(result.entries.map(\.duration) == [180 * 60])
    #expect(result.entries[0].commits.map(\.hash) == ["rebased"])
}

@Test func newCommitsOnlyAddTimeAfterTheCorrectedOnes() {
    var book = EntryBook()
    book.save(draft([commit(0)]).entries[0], project: "app", start: date(-60), end: date(0), note: "")

    let result = draft([commit(0), commit(45)], book)

    #expect(result.entries.map(\.origin) == [.edited, .estimated])
    #expect(result.entries.map(\.duration) == [60 * 60, 45 * 60])
}

@Test func editingTwiceKeepsASingleRecord() {
    var book = EntryBook()
    let id = book.save(draft([commit(0)]).entries[0], project: "app", start: date(-60), end: date(0), note: "")
    book.save(draft([commit(0)], book).entries[0], project: "app", start: date(-90), end: date(0), note: "")

    #expect(book.entries.map(\.id) == [id])
    #expect(draft([commit(0)], book).entries.map(\.duration) == [90 * 60])
}

@Test func revertingBringsTheEstimateBack() {
    var book = EntryBook()
    let id = book.save(draft([commit(0)]).entries[0], project: "app", start: date(-90), end: date(0), note: "")

    book.revertToEstimate(id)

    #expect(draft([commit(0)], book).entries.map(\.origin) == [.estimated])
    #expect(book.entries.first?.discardedAt != nil)
}

@Test func hiddenEstimateStaysHiddenUntilRestored() throws {
    var book = EntryBook()
    book.hide(draft([commit(0)]).entries[0])

    let hidden = draft([commit(0)], book)
    #expect(hidden.entries.isEmpty)
    #expect(hidden.hidden.count == 1)

    book.restore(try #require(hidden.hidden.first?.storedID))
    #expect(draft([commit(0)], book).entries.map(\.origin) == [.estimated])
}

@Test func restoringManualHoursKeepsThem() throws {
    var book = EntryBook()
    let id = book.save(nil, project: "app", start: date(0), end: date(60), note: "meeting")
    book.hide(try #require(draft([], book).entries.first))

    book.restore(id)

    let restored = draft([], book).entries
    #expect(restored.map(\.origin) == [.manual])
    #expect(restored.map(\.note) == ["meeting"])
}

@Test func overlappingHoursAreFlaggedButNotTrimmed() {
    var book = EntryBook()
    book.save(nil, project: "app", start: date(-10), end: date(20), note: "")

    let result = draft([commit(0)], book)

    #expect(result.entries.allSatisfy { $0.warnings.contains(.overlap) })
    #expect(result.entries.map(\.duration).reduce(0, +) == 60 * 60)
}

@Test func touchingHoursDoNotOverlap() {
    var book = EntryBook()
    book.save(nil, project: "app", start: date(0), end: date(30), note: "")

    #expect(draft([commit(0)], book).entries.allSatisfy { $0.warnings.isEmpty })
}

@Test func commitsInABurstAreFlagged() {
    #expect(draft([commit(0), commit(1), commit(2)]).entries[0].warnings == [.commitBurst])
    #expect(draft([commit(0), commit(2), commit(4)]).entries[0].warnings.isEmpty)
}

@Test func theStoreRoundTripsAndNeverInventsData() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("worklog-store-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = EntryStore(url: folder.appendingPathComponent("entries.json"))

    #expect(try store.load() == EntryBook())

    var book = EntryBook()
    book.save(nil, project: "app", start: date(0), end: date(60), note: "x", now: date(61))
    try store.save(book)
    #expect(try store.load() == book)

    try Data(#"{"version": 99, "entries": []}"#.utf8).write(to: store.url)
    #expect(throws: StoreError.unsupportedVersion(99)) { try store.load() }
}

@Test func manualHoursKeepTheirKindOfWork() {
    var book = EntryBook()
    book.save(nil, project: "app", start: date(0), end: date(60), activity: "Research", note: "line one\nline two")

    let result = draft([], book)

    #expect(result.entries.map(\.activity) == ["Research"])
    #expect(result.entries.map(\.note) == ["line one\nline two"])
    #expect(book.usedActivities == ["Research"])
}

@Test func confirmingAnEstimateWithoutChangesClearsItsWarning() {
    let commits = [commit(0), commit(1), commit(2)]
    let original = draft(commits).entries[0]
    #expect(original.warnings == [.commitBurst])

    var book = EntryBook()
    book.save(original, project: original.project, start: original.start, end: original.end, note: "")

    let result = draft(commits, book)
    #expect(result.entries.map(\.origin) == [.edited])
    #expect(result.entries.map(\.duration) == [original.duration])
    #expect(result.entries[0].warnings.isEmpty)
}

@Test func hoursSavedBeforeKindsOfWorkStillLoad() throws {
    let json =
        #"{"id":"6F1C2B8E-1111-4222-8333-944455556666","project":"app","start":0,"end":60,"note":"","commitKeys":[],"isHidden":false,"isUntouched":false,"modifiedAt":0}"#

    let entry = try JSONDecoder().decode(StoredEntry.self, from: Data(json.utf8))

    #expect(entry.activity == nil)
}
