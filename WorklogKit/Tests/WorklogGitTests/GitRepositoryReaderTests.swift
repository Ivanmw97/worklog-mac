import Foundation
import Testing
import WorklogCore

@testable import WorklogGit

private struct TemporaryRepository {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("worklog-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        try git("init", "--quiet", "--initial-branch=main")
    }

    func remove() {
        try? FileManager.default.removeItem(at: url)
    }

    func commit(_ file: String, _ content: String, message: String, date: String) throws {
        try write(file, content)
        try git("add", file)
        try git("commit", "--quiet", "-m", message, date: date)
    }

    func write(_ file: String, _ content: String) throws {
        try content.write(to: url.appendingPathComponent(file), atomically: true, encoding: .utf8)
    }

    func git(_ arguments: String..., date: String = "1767225600 +0000") throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = ["-C", url.path, "-c", "commit.gpgsign=false"] + arguments
        // Aísla las pruebas de los hooks y ajustes globales del usuario.
        process.environment = ProcessInfo.processInfo.environment.merging([
            "GIT_CONFIG_GLOBAL": "/dev/null",
            "GIT_CONFIG_NOSYSTEM": "1",
            "GIT_AUTHOR_NAME": "Test",
            "GIT_AUTHOR_EMAIL": "me@example.com",
            "GIT_AUTHOR_DATE": date,
            "GIT_COMMITTER_NAME": "Test",
            "GIT_COMMITTER_EMAIL": "me@example.com",
            "GIT_COMMITTER_DATE": date,
        ]) { _, new in new }

        process.standardOutput = FileHandle.nullDevice

        try process.run()
        process.waitUntilExit()
        try #require(process.terminationStatus == 0, "git \(arguments.joined(separator: " "))")
    }
}

@Test func readsEveryBranchWithStats() throws {
    let repository = try TemporaryRepository()
    defer { repository.remove() }

    try repository.commit("a.txt", "one\ntwo\n", message: "feat: base", date: "1767225600 +0000")
    try repository.git("switch", "--quiet", "-c", "side")
    try repository.commit("b.txt", "three\n", message: "feat: side", date: "1767229200 +0000")
    try repository.git("switch", "--quiet", "main")

    let commits = try GitRepositoryReader().commits(at: repository.url)
    let sorted = CommitSelection.deduplicated(commits)

    #expect(sorted.map(\.subject) == ["feat: base", "feat: side"])
    #expect(sorted.first?.insertions == 2)
    #expect(sorted.first?.filesChanged == 1)
    #expect(sorted.first?.authorDate == Date(timeIntervalSince1970: 1_767_225_600))
}

@Test func countsACherryPickOnce() throws {
    let repository = try TemporaryRepository()
    defer { repository.remove() }

    try repository.commit("a.txt", "one\n", message: "feat: base", date: "1767225600 +0000")
    try repository.git("switch", "--quiet", "-c", "side")
    try repository.commit("b.txt", "two\n", message: "feat: side", date: "1767229200 +0000")
    try repository.git("switch", "--quiet", "main")
    try repository.commit("c.txt", "three\n", message: "feat: main", date: "1767232800 +0000")
    try repository.git("cherry-pick", "side", date: "1767236400 +0000")

    let commits = try GitRepositoryReader().commits(at: repository.url)

    #expect(commits.count == 4)
    #expect(CommitSelection.deduplicated(commits).count == 3)
}

@Test func ignoresTheStash() throws {
    let repository = try TemporaryRepository()
    defer { repository.remove() }

    try repository.commit("a.txt", "one\n", message: "feat: base", date: "1767225600 +0000")
    try repository.write("a.txt", "changed\n")
    try repository.git("stash", "push", "--quiet")

    #expect(try GitRepositoryReader().commits(at: repository.url).count == 1)
}

@Test func emptyRepositoryHasNoCommits() throws {
    let repository = try TemporaryRepository()
    defer { repository.remove() }

    #expect(try GitRepositoryReader().commits(at: repository.url).isEmpty)
}

@Test func missingRepositoryThrows() {
    let missing = URL(fileURLWithPath: "/nonexistent-\(UUID().uuidString)")

    #expect(throws: GitError.self) {
        try GitRepositoryReader().commits(at: missing)
    }
}

@Test func aFailingRepositoryDoesNotStopTheOthers() throws {
    let repository = try TemporaryRepository()
    defer { repository.remove() }
    try repository.commit("a.txt", "one\n", message: "feat: base", date: "1767225600 +0000")

    let missing = "/nonexistent-\(UUID().uuidString)"
    let result = GitRepositoryReader().read([missing, repository.url.path])

    #expect(result.commits.map(\.subject) == ["feat: base"])
    #expect(result.errors.count == 1)
}

@Test func commitsKeepThePathThatWasAsked() throws {
    let repository = try TemporaryRepository()
    defer { repository.remove() }
    try repository.commit("a.txt", "one\n", message: "feat: base", date: "1767225600 +0000")

    // La carpeta temporal cuelga de /var, que en realidad es /private/var.
    let asked = "/private" + repository.url.path
    let result = GitRepositoryReader().read([asked])

    #expect(result.commits.map(\.repository) == [asked])
}
