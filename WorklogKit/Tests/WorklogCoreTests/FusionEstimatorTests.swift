import Foundation
import Testing

@testable import WorklogCore

private func date(_ minute: Int) -> Date {
    Date(timeIntervalSince1970: TimeInterval(1_767_225_600 + minute * 60))
}

private func commit(_ minute: Int, in repository: String = "app") -> Commit {
    Commit(
        hash: "hash-\(minute)",
        repository: repository,
        authorEmail: "me@example.com",
        authorDate: date(minute),
        committerDate: date(minute),
        subject: "feat: \(minute)"
    )
}

private func save(_ minute: Int, in repository: String = "app") -> ActivitySignal {
    ActivitySignal(source: .editorSave, date: date(minute), repository: repository)
}

private func minutes(_ commits: [Commit], _ signals: [ActivitySignal] = []) -> [String: Int] {
    FusionEstimator.totals(of: FusionEstimator.spans(commits: commits, signals: signals) { $0 })
        .mapValues { Int($0 / 60) }
}

@Test func aLoneCommitGetsTheLeadAndThePadding() {
    #expect(minutes([commit(0)]) == ["app": 35])
}

@Test func nearbyCommitsWithoutSignalsAreJoined() {
    #expect(minutes([commit(0), commit(60)]) == ["app": 95])
    #expect(minutes([commit(0), commit(150)]) == ["app": 70])
}

@Test func observedActivityReplacesTheAssumedLead() {
    let saves = stride(from: -60, to: 0, by: 10).map { save($0) }

    #expect(minutes([commit(0)], saves) == ["app": 70])
}

@Test func timeBeforeAMarkBelongsToItsProject() {
    #expect(minutes([commit(10, in: "other")], [save(0)]) == ["app": 5, "other": 15])
}

@Test func separateSegmentsNeverCountAMinuteTwice() {
    #expect(minutes([], [save(0), save(16)]) == ["app": 20])
}

@Test func nothingToReadMeansNoTime() {
    #expect(minutes([]).isEmpty)
}
