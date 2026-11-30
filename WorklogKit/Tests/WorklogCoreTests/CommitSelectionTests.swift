import Foundation
import Testing

@testable import WorklogCore

private func commit(
    _ hash: String,
    email: String = "me@example.com",
    authored: TimeInterval = 100,
    committed: TimeInterval = 100,
    subject: String = "feat: one"
) -> Commit {
    Commit(
        hash: hash,
        repository: "/repo",
        authorEmail: email,
        authorDate: Date(timeIntervalSince1970: authored),
        committerDate: Date(timeIntervalSince1970: committed),
        subject: subject
    )
}

@Test func filtersBySeveralEmailsIgnoringCase() {
    let commits = [
        commit("a", email: "Me@Example.com"),
        commit("b", email: "work@example.com"),
        commit("c", email: "other@example.com"),
    ]

    let mine = CommitSelection.authored(by: ["me@example.com", "work@example.com"], in: commits)

    #expect(mine.map(\.hash) == ["a", "b"])
}

@Test func keepsTheOldestCopyOfARewrittenCommit() {
    let commits = [commit("rebased", committed: 500), commit("original", committed: 100)]

    #expect(CommitSelection.deduplicated(commits).map(\.hash) == ["original"])
}

@Test func keepsCommitsThatDifferInDateOrSubject() {
    let commits = [
        commit("c", authored: 200),
        commit("a"),
        commit("b", subject: "feat: two"),
    ]

    #expect(CommitSelection.deduplicated(commits).map(\.hash) == ["a", "b", "c"])
}
