import Foundation

public struct RepositoryScanner: Sendable {
    private static let ignoredFolders: Set<String> = [
        "DerivedData", "Library", "Pods", "build", "node_modules", "target", "vendor",
    ]

    private let maximumDepth: Int

    public init(maximumDepth: Int = 6) {
        self.maximumDepth = maximumDepth
    }

    /// Carpetas con `.git` dentro de `folder`, incluida ella misma. No entra en los repos que encuentra.
    public func repositories(in folder: URL) -> [String] {
        var found: [String] = []
        scan(folder.standardizedFileURL, depth: 0, into: &found)
        return found.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    private func scan(_ folder: URL, depth: Int, into found: inout [String]) {
        // En worktrees y submódulos `.git` es un archivo, no una carpeta.
        if FileManager.default.fileExists(atPath: folder.appendingPathComponent(".git").path) {
            found.append(folder.path)
            return
        }
        guard depth < maximumDepth else { return }

        let keys: Set<URLResourceKey> = [.isDirectoryKey, .isSymbolicLinkKey]
        let children =
            (try? FileManager.default.contentsOfDirectory(
                at: folder,
                includingPropertiesForKeys: Array(keys),
                options: [.skipsHiddenFiles]
            )) ?? []

        for child in children where !Self.ignoredFolders.contains(child.lastPathComponent) {
            let values = try? child.resourceValues(forKeys: keys)
            if values?.isDirectory == true, values?.isSymbolicLink != true {
                scan(folder.appendingPathComponent(child.lastPathComponent), depth: depth + 1, into: &found)
            }
        }
    }
}
