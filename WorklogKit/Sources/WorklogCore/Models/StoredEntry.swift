import Foundation

/// Lo que el usuario ha decidido sobre unas horas. La estimación nunca se guarda.
public struct StoredEntry: Codable, Sendable, Hashable, Identifiable {
    public let id: UUID
    public var project: String
    public var start: Date
    public var end: Date
    // Opcional para poder leer horas guardadas antes de que existiera.
    public var activity: String?
    public var note: String
    public var commitKeys: [String]
    public var isHidden: Bool
    public var isUntouched: Bool
    public var modifiedAt: Date
    // Se conserva el registro descartado para poder propagar el borrado al sincronizar.
    public var discardedAt: Date?
    public var isTimed: Bool?
}
