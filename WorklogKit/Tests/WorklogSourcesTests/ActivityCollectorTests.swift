import Foundation
import Testing
import WorklogCore

@testable import WorklogSources

private func history(savingIn path: String) throws -> URL {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    let folder = directory.appending(path: "a1")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let index = #"{"resource":"file://\#(path)/main.swift","entries":[{"timestamp":1767225600000}]}"#
    try Data(index.utf8).write(to: folder.appending(path: "entries.json"))
    return directory
}

private func collector(_ directory: URL) -> ActivityCollector {
    ActivityCollector(
        editor: EditorHistoryReader(directory: directory),
        assistant: AssistantSessionReader(directory: directory.appending(path: "none"))
    )
}

@Test func aSourceIsOnlyReadWhenTurnedOn() throws {
    let directory = try history(savingIn: "/work/app")
    var settings = WorkSettings(repositoryPaths: ["/work/app"])

    #expect(collector(directory).signals(for: settings).isEmpty)

    settings.setReads(.editorSave, true)
    #expect(collector(directory).signals(for: settings).map(\.repository) == ["/work/app"])
}

@Test func activityInAPreviousFolderBelongsToTheRepository() throws {
    let directory = try history(savingIn: "/old/app")
    var settings = WorkSettings(repositoryPaths: ["/work/app"])
    settings.setReads(.editorSave, true)
    settings.updateRepository("/work/app") { $0.previousPaths = ["/old/app"] }

    #expect(collector(directory).signals(for: settings).map(\.repository) == ["/work/app"])
}
