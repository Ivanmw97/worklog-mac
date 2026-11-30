import Foundation
import Testing

@testable import WorklogCore

private let start = Date(timeIntervalSince1970: 1_767_225_600)

private func commit(_ hash: String, in repository: String, by email: String = "me@example.com", minute: Int = 0)
    -> Commit
{
    let date = start.addingTimeInterval(TimeInterval(minute * 60))
    return Commit(
        hash: hash,
        repository: repository,
        authorEmail: email,
        authorDate: date,
        committerDate: date,
        subject: "feat: \(hash)"
    )
}

private func grouped(_ paths: [String]) -> (WorkSettings, Project) {
    var settings = WorkSettings(repositoryPaths: paths, emails: ["me@example.com"])
    let project = settings.addProject(named: "Producto")
    for path in paths {
        settings.updateRepository(path) { $0.projectID = project.id }
    }
    return (settings, project)
}

// Cambiar estas rutas haría que la app dejara de ver las horas ya guardadas.
@Test func theDataFilesKeepTheirPaths() {
    let files = WorklogFiles.standard

    #expect(files.entries.path.hasSuffix("/Application Support/Worklog/entries.json"))
    #expect(files.settings.path.hasSuffix("/Application Support/Worklog/settings.json"))
    #expect(files.timer.path.hasSuffix("/Application Support/Worklog/timer.json"))
}

@Test func theDataDirectoryCanBeMovedWithAnEnvironmentVariable() {
    let moved = WorklogFiles.resolve(environment: ["WORKLOG_DATA_DIR": "/tmp/demo"])

    #expect(moved.entries.path == "/tmp/demo/entries.json")
    #expect(WorklogFiles.resolve(environment: [:]).entries == WorklogFiles.standard.entries)
    #expect(WorklogFiles.resolve(environment: ["WORKLOG_DATA_DIR": ""]).entries == WorklogFiles.standard.entries)
}

@Test func aTimerUnderAMinuteIsNotWorthSaving() {
    let timer = RunningTimer(project: "/a", start: start)

    #expect(!timer.isWorthSaving(endingAt: start.addingTimeInterval(59)))
    #expect(timer.isWorthSaving(endingAt: start.addingTimeInterval(60)))
}

@Test func elapsedTimeIsNeverNegative() {
    let timer = RunningTimer(project: "/a", start: start)

    #expect(timer.elapsed(at: start.addingTimeInterval(-30)) == 0)
    #expect(timer.elapsed(at: start.addingTimeInterval(90)) == 90)
}

@Test func aTimerBelongsToAProjectThroughItsRepos() {
    let (settings, project) = grouped(["/a"])

    #expect(RunningTimer(project: "/a").belongs(to: project.key, in: settings))
    #expect(RunningTimer(project: project.key).belongs(to: project.key, in: settings))
    #expect(!RunningTimer(project: "/other").belongs(to: project.key, in: settings))
}

@Test func theHeirOfARemovedProjectIsAnIncludedRepo() {
    var (settings, project) = grouped(["/a", "/b"])
    settings.updateRepository("/a") { $0.isIncluded = false }

    #expect(settings.heir(of: project) == "/b")

    settings.updateRepository("/b") { $0.isIncluded = false }
    #expect(settings.heir(of: project) == "/a")
}

@Test func aProjectWithoutReposHasNoHeir() {
    var settings = WorkSettings()
    let project = settings.addProject(named: "Reuniones")

    #expect(settings.heir(of: project) == nil)
}

@Test func sessionsUseOnlyMyCommitsFromVisibleRepos() {
    var (settings, project) = grouped(["/a", "/b"])
    settings.updateRepository("/b") { $0.isIncluded = false }
    let commits = [
        commit("mine", in: "/a"),
        commit("theirs", in: "/a", by: "other@example.com", minute: 10),
        commit("excluded", in: "/b", minute: 20),
        commit("unknown", in: "/c", minute: 30),
    ]

    let blocks = SessionEstimator.sessions(from: commits, for: settings).flatMap(\.blocks)

    #expect(blocks.flatMap(\.commits).map(\.hash) == ["mine"])
    #expect(blocks.map(\.project) == [project.key])
}

@Test func sessionsFollowTheMarginsInTheSettings() {
    var settings = WorkSettings(repositoryPaths: ["/a"], emails: ["me@example.com"])
    settings.maximumGapMinutes = 10
    settings.leadMinutes = 5
    let commits = [commit("first", in: "/a"), commit("second", in: "/a", minute: 60)]

    let sessions = SessionEstimator.sessions(from: commits, for: settings)

    #expect(sessions.flatMap(\.blocks).map(\.duration) == [300, 300])
}

@Test func authorsAreRankedByCommitsAndThenByEmail() {
    let authors = Author.ranked(in: [
        commit("1", in: "/a", by: "b@example.com"),
        commit("2", in: "/a", by: "Z@example.com"),
        commit("3", in: "/a", by: "z@example.com"),
        commit("4", in: "/a", by: "a@example.com"),
    ])

    #expect(authors.map(\.email) == ["z@example.com", "a@example.com", "b@example.com"])
    #expect(authors.map(\.commitCount) == [2, 1, 1])
}
