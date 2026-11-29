import Foundation
import Testing
@testable import WorklogCore

private let base = Date(timeIntervalSince1970: 1_767_225_600)

private func commit(_ minute: Int, in repository: String) -> Commit {
    let date = base.addingTimeInterval(TimeInterval(minute * 60))
    return Commit(
        hash: "\(repository)-\(minute)",
        repository: repository,
        authorEmail: "me@example.com",
        authorDate: date,
        committerDate: date,
        subject: "feat: \(repository) \(minute)"
    )
}

private func draft(_ commits: [Commit], _ settings: WorkSettings, _ book: EntryBook = EntryBook()) -> Draft {
    let sessions = SessionEstimator.sessions(from: commits, settings: settings.estimation) {
        settings.key(for: $0.repository)
    }
    return DraftBuilder.draft(sessions: sessions, stored: book.entries, settings: settings)
}

private func grouped(_ paths: [String]) -> (WorkSettings, Project) {
    var settings = WorkSettings(repositoryPaths: paths)
    let project = settings.addProject(named: "Group")
    for path in paths {
        settings.updateRepository(path) { $0.projectID = project.id }
    }
    return (settings, project)
}

@Test func namesCanBeChangedAndGenericFoldersShowTheirParent() {
    var settings = WorkSettings(repositoryPaths: ["/dev/delyo/app", "/dev/apps/ClipNest"])

    #expect(settings.name(of: "/dev/delyo/app") == "delyo/app")
    #expect(settings.name(of: "/dev/apps/ClipNest") == "ClipNest")

    settings.updateRepository("/dev/delyo/app") { $0.customName = "Delyo" }
    #expect(settings.name(of: "/dev/delyo/app") == "Delyo")

    settings.updateRepository("/dev/delyo/app") { $0.customName = "  " }
    #expect(settings.name(of: "/dev/delyo/app") == "delyo/app")
}

@Test func repositoriesOfAProjectShareOneRow() {
    let (settings, project) = grouped(["/a", "/b"])

    let result = draft([commit(0, in: "/a"), commit(20, in: "/b")], settings)

    #expect(settings.keys == [project.key])
    #expect(result.entries.map(\.project) == [project.key])
    #expect(result.entries.map(\.duration) == [50 * 60])
}

@Test func correctionsFollowTheirRepositoryWhenGroupingChanges() {
    var settings = WorkSettings(repositoryPaths: ["/a"])
    let commits = [commit(0, in: "/a")]
    var book = EntryBook()
    book.save(draft(commits, settings).entries[0], project: "/a", start: base.addingTimeInterval(-3600), end: base, note: "")

    let project = settings.addProject(named: "Group")
    settings.updateRepository("/a") { $0.projectID = project.id }
    let inProject = draft(commits, settings, book)
    #expect(inProject.entries.map(\.project) == [project.key])

    book.save(inProject.entries[0], project: project.key, start: base.addingTimeInterval(-7200), end: base, note: "")
    settings.removeProject(project.id)

    #expect(draft(commits, settings, book).entries.map(\.project) == ["/a"])
}

@Test func excludingARepositoryHidesItsHoursWithoutLosingThem() {
    var settings = WorkSettings(repositoryPaths: ["/a"])
    var book = EntryBook()
    book.save(nil, project: "/a", start: base, end: base.addingTimeInterval(3600), note: "")

    settings.updateRepository("/a") { $0.isIncluded = false }
    #expect(settings.keys.isEmpty)
    #expect(draft([], settings, book).entries.isEmpty)

    settings.updateRepository("/a") { $0.isIncluded = true }
    #expect(draft([], settings, book).entries.count == 1)
}

@Test func addingTheSameRepositoryTwiceKeepsItsSettings() {
    var settings = WorkSettings(repositoryPaths: ["/a"])
    settings.updateRepository("/a") { $0.customName = "A" }

    settings.add(paths: ["/a", "/b"])

    #expect(settings.repositories.map(\.path) == ["/a", "/b"])
    #expect(settings.name(of: "/a") == "A")
}

@Test func settingsRoundTrip() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("worklog-settings-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = SettingsStore(url: folder.appendingPathComponent("settings.json"))

    #expect(try store.load() == nil)

    var (settings, _) = grouped(["/a"])
    settings.emails = ["me@example.com"]
    try store.save(settings)

    #expect(try store.load() == settings)
}

@Test func theWeekSummaryOnlyCountsItsSevenDays() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    calendar.firstWeekday = 2
    var book = EntryBook()
    // `base` es jueves 1 de enero de 2026.
    for day in [-4, -3, 0, 3, 4] {
        let start = base.addingTimeInterval(TimeInterval(day * 86400 + 3600))
        book.save(nil, project: "/a", start: start, end: start.addingTimeInterval(3600), note: "")
    }

    let week = WeekSummary(
        entries: draft([], WorkSettings(), book).entries,
        containing: base,
        calendar: calendar
    )

    #expect(week.days.map(\.duration) == [3600, 0, 0, 3600, 0, 0, 3600])
    let expectedTotals: [String: TimeInterval] = ["/a": 10_800]
    #expect(week.totals == expectedTotals)
}

@Test func hidingAProjectHidesItsRepositoriesAndHoursUntilShownAgain() {
    var (settings, project) = grouped(["/a", "/b"])
    var book = EntryBook()
    book.save(nil, project: project.key, start: base, end: base.addingTimeInterval(3600), note: "")
    book.save(nil, project: "/a", start: base.addingTimeInterval(7200), end: base.addingTimeInterval(9000), note: "")

    settings.setHidden(true, key: project.key)

    #expect(settings.keys.isEmpty)
    #expect(settings.hiddenKeys == [project.key])
    #expect(settings.includedPaths.isEmpty)
    #expect(draft([], settings, book).entries.isEmpty)

    settings.setHidden(false, key: project.key)
    #expect(draft([], settings, book).entries.count == 2)
}

@Test func deletingAProjectForgetsItsRepositoriesAndHoursOnly() {
    var (settings, project) = grouped(["/a", "/b"])
    settings.add(paths: ["/c"])
    var book = EntryBook()
    for reference in [project.key, "/a", "/c"] {
        book.save(nil, project: reference, start: base, end: base.addingTimeInterval(3600), note: "")
    }

    book.discard(references: settings.references(of: project.key))
    settings.delete(project.key)

    #expect(settings.keys == ["/c"])
    #expect(settings.repositories.map(\.path) == ["/c"])
    #expect(draft([], settings, book).entries.map(\.project) == ["/c"])
}

@Test func aRemovedRepositoryThatKeepsHoursCanStillBeHidden() {
    var settings = WorkSettings()
    var book = EntryBook()
    book.save(nil, project: "/gone", start: base, end: base.addingTimeInterval(3600), note: "")

    settings.setHidden(true, key: "/gone")

    #expect(settings.hiddenKeys == ["/gone"])
    #expect(draft([], settings, book).entries.isEmpty)
}

@Test func anyRowCanBeRenamed() {
    var (settings, project) = grouped(["/a"])
    settings.add(paths: ["/dev/delyo/app"])

    settings.rename(project.key, to: "My project")
    settings.rename("/dev/delyo/app", to: "Delyo")

    #expect(settings.keys.map { settings.name(of: $0) } == ["My project", "Delyo"])
}

@Test func projectsSavedWithoutTheHiddenFlagStillLoad() throws {
    let json = #"{"id":"6F1C2B8E-1111-4222-8333-944455556666","name":"Old"}"#

    let project = try JSONDecoder().decode(Project.self, from: Data(json.utf8))

    #expect(project.isHidden == nil)
}
