import Foundation
import Testing
import WorklogCore

@testable import WorklogSources

private func folder(with files: [String: String]) throws -> URL {
    let root = FileManager.default.temporaryDirectory.appending(path: "worklog-sources-\(UUID().uuidString)")
    for (path, content) in files {
        let url = root.appending(path: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try content.write(to: url, atomically: true, encoding: .utf8)
    }
    return root
}

@Test func editorSavesOutsideTheIncludedReposAreIgnored() throws {
    let root = try folder(with: [
        "a/entries.json": #"{"resource":"file:///demo/app/main.ts","entries":[{"timestamp":1767225600000}]}"#,
        "b/entries.json": #"{"resource":"file:///demo/application/main.ts","entries":[{"timestamp":1}]}"#,
    ])
    defer { try? FileManager.default.removeItem(at: root) }

    let signals = EditorHistoryReader(directory: root).signals(in: ["/demo/app"])

    #expect(signals.map(\.date) == [Date(timeIntervalSince1970: 1_767_225_600)])
}

@Test func onlyMessagesWrittenByThePersonCount() throws {
    let base = #""timestamp":"2026-01-01T00:00:00.000Z","cwd":"/demo/app/src""#
    let root = try folder(with: [
        "demo/session.jsonl": [
            "{\"type\":\"user\",\(base),\"message\":{\"content\":\"hola\"}}",
            "{\"type\":\"user\",\(base),\"message\":{\"content\":[{\"type\":\"tool_result\"}]}}",
            "{\"type\":\"user\",\(base),\"isSidechain\":true,\"message\":{\"content\":\"agente\"}}",
            "{\"type\":\"assistant\",\(base),\"message\":{\"content\":\"respuesta\"}}",
            "no es json",
        ].joined(separator: "\n")
    ])
    defer { try? FileManager.default.removeItem(at: root) }

    let signals = AssistantSessionReader(directory: root).signals(in: ["/demo/app"])

    #expect(signals.map(\.repository) == ["/demo/app"])
}
