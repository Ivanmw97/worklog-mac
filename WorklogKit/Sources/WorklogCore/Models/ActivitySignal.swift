import Foundation

/// Una marca de que hubo actividad en un repo. Solo lleva hora, repo y origen, nunca contenido.
public struct ActivitySignal: Sendable, Hashable {
    public enum Source: String, Sendable, CaseIterable {
        case reflog, editorSave, assistantPrompt
    }

    public let source: Source
    public let date: Date
    public let repository: String

    /// Identifica la marca en las horas guardadas, igual que la huella de un commit.
    public var key: String { "\(Self.keyPrefix)\(source.rawValue)|\(Int(date.timeIntervalSince1970))|\(repository)" }

    static let keyPrefix = "mark|"

    public init(source: Source, date: Date, repository: String) {
        self.source = source
        self.date = date
        self.repository = repository
    }
}
