import Foundation
import Testing
@testable import WorklogGit

private func makeTree(_ folders: [String]) throws -> URL {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("worklog-scan-\(UUID().uuidString)")
    for folder in folders {
        try FileManager.default.createDirectory(
            at: root.appendingPathComponent(folder),
            withIntermediateDirectories: true
        )
    }
    return root
}

private func relative(_ paths: [String], to root: URL) -> [String] {
    paths.map { String($0.dropFirst(root.standardizedFileURL.path.count)) }
}

@Test func findsNestedRepositoriesAndSkipsDependencies() throws {
    let root = try makeTree([
        "delyo/app/.git",
        "delyo/app/packages/inner/.git",
        "delyo/releases",
        "web/node_modules/dependency/.git",
        ".hidden/repo/.git",
    ])
    defer { try? FileManager.default.removeItem(at: root) }

    #expect(relative(RepositoryScanner().repositories(in: root), to: root) == ["/delyo/app"])
}

@Test func aChosenRepositoryAndTheDepthLimitAreRespected() throws {
    let root = try makeTree(["a/b/c/.git"])
    defer { try? FileManager.default.removeItem(at: root) }

    #expect(RepositoryScanner().repositories(in: root.appendingPathComponent("a/b/c")).count == 1)
    #expect(RepositoryScanner(maximumDepth: 2).repositories(in: root).isEmpty)
}
