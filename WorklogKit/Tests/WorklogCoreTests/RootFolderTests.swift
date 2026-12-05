import Testing

@testable import WorklogCore

@Test func reposLeftOutWhenAddingARootAreNotProposedAgain() {
    var settings = WorkSettings(repositoryPaths: ["/dev/app"])
    settings.addRoot("/dev", found: ["/dev/app", "/dev/old"])

    #expect(settings.rootFolders == ["/dev"])
    #expect(settings.unreviewed(["/dev/app", "/dev/old", "/dev/new"]) == ["/dev/new"])
}

@Test func aRemovedRepositoryIsNotNews() {
    var settings = WorkSettings(repositoryPaths: ["/dev/app"])
    settings.removeRepository("/dev/app")

    #expect(settings.unreviewed(["/dev/app"]).isEmpty)

    settings.add(paths: ["/dev/app"])
    settings.delete("/dev/app")
    #expect(settings.unreviewed(["/dev/app"]).isEmpty)
}

@Test func stoppingWatchingARootKeepsItsRepositories() {
    var settings = WorkSettings(repositoryPaths: ["/dev/app"])
    settings.addRoot("/dev", found: ["/dev/app"])
    settings.removeRoot("/dev")

    #expect(settings.rootFolders == [])
    #expect(settings.includedPaths == ["/dev/app"])
}
