import Foundation
import Testing

@testable import WorklogCore

private func commit(_ minute: Int, in repository: String = "app") -> Commit {
    let date = Date(timeIntervalSince1970: TimeInterval(1_767_225_600 + minute * 60))
    return Commit(
        hash: "\(repository)-\(minute)",
        repository: repository,
        authorEmail: "me@example.com",
        authorDate: date,
        committerDate: date,
        subject: "feat: \(minute)"
    )
}

private func estimate(_ commits: [Commit], settings: EstimationSettings = EstimationSettings()) -> [WorkSession] {
    SessionEstimator.sessions(from: commits, settings: settings, project: \.repository)
}

@Test func noCommitsMeansNoSessions() {
    #expect(estimate([]).isEmpty)
}

@Test func aLoneCommitCountsTheLeadTime() {
    #expect(estimate([commit(0)]).map(\.duration) == [30 * 60])
}

@Test func theMaximumGapIsInclusive() {
    #expect(estimate([commit(0), commit(120)]).map(\.duration) == [150 * 60])
    #expect(estimate([commit(0), commit(121)]).map(\.duration) == [30 * 60, 30 * 60])
}

@Test func inputOrderDoesNotMatter() {
    #expect(estimate([commit(60), commit(0)]) == estimate([commit(0), commit(60)]))
}

@Test func projectsShareASingleTimeline() {
    let sessions = estimate([
        commit(0, in: "a"),
        commit(20, in: "b"),
        commit(30, in: "b"),
        commit(70, in: "a"),
    ])
    let totals = SessionEstimator.totals(of: sessions)

    #expect(sessions.count == 1)
    #expect(sessions[0].blocks.map(\.project) == ["a", "b", "a"])
    #expect(totals == ["a": 70 * 60, "b": 30 * 60])
    #expect(totals.values.reduce(0, +) == sessions[0].duration)
}

@Test func sessionsNeverOverlap() {
    let settings = EstimationSettings(maximumGap: 10 * 60, leadTime: 30 * 60)
    let sessions = estimate([commit(0), commit(15)], settings: settings)

    #expect(sessions.count == 2)
    #expect(sessions[1].start == sessions[0].end)
    #expect(sessions[1].duration == 15 * 60)
}
