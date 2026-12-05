import Foundation
import WorklogCore

/// Sesiones de Claude Code. Solo cuentan los mensajes escritos por la persona: la IA puede trabajar sola.
public struct AssistantSessionReader: Sendable {
    private struct Line: Decodable {
        struct Message: Decodable {
            // Los resultados de herramientas también llegan como «user», pero su contenido no es texto.
            let isText: Bool

            private enum CodingKeys: String, CodingKey {
                case content
            }

            init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                isText = (try? container.decode(String.self, forKey: .content)) != nil
            }
        }

        let type: String
        let timestamp: String
        let cwd: String
        let isMeta: Bool?
        let isSidechain: Bool?
        let message: Message
    }

    private let directory: URL

    public init(
        directory: URL = FileManager.default.homeDirectoryForCurrentUser.appending(path: ".claude/projects")
    ) {
        self.directory = directory
    }

    public func signals(in repositories: [String]) -> [ActivitySignal] {
        let matcher = RepositoryMatcher(repositories: repositories)
        let decoder = JSONDecoder()
        guard let files = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil) else {
            return []
        }

        var signals: [ActivitySignal] = []
        for case let file as URL in files where file.pathExtension == "jsonl" {
            guard let text = try? String(contentsOf: file, encoding: .utf8) else { continue }
            for row in text.split(separator: "\n") {
                guard let line = try? decoder.decode(Line.self, from: Data(row.utf8)),
                    line.type == "user", line.message.isText,
                    line.isMeta != true, line.isSidechain != true,
                    let date = date(line.timestamp),
                    let repository = matcher.repository(containing: line.cwd)
                else { continue }

                signals.append(ActivitySignal(source: .assistantPrompt, date: date, repository: repository))
            }
        }
        return signals
    }

    private func date(_ text: String) -> Date? {
        (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text))
            ?? (try? Date.ISO8601FormatStyle().parse(text))
    }
}
