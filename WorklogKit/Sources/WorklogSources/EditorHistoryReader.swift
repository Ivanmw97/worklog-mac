import Foundation
import WorklogCore

/// Historial local de VS Code: de cada archivo guardado solo se leen su ruta y las horas.
public struct EditorHistoryReader: Sendable {
    private struct Index: Decodable {
        struct Entry: Decodable {
            let timestamp: Double
        }

        let resource: String
        let entries: [Entry]
    }

    private let directory: URL

    public init(
        directory: URL = URL.applicationSupportDirectory.appending(path: "Code/User/History")
    ) {
        self.directory = directory
    }

    public func signals(in repositories: [String]) -> [ActivitySignal] {
        let matcher = RepositoryMatcher(repositories: repositories)
        let folders =
            (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []

        return folders.flatMap { folder -> [ActivitySignal] in
            guard let data = try? Data(contentsOf: folder.appending(path: "entries.json")),
                let index = try? JSONDecoder().decode(Index.self, from: data),
                let file = URL(string: index.resource), file.isFileURL,
                let repository = matcher.repository(containing: file.path)
            else { return [] }

            return index.entries.map {
                ActivitySignal(
                    source: .editorSave,
                    date: Date(timeIntervalSince1970: $0.timestamp / 1000),
                    repository: repository
                )
            }
        }
    }
}
