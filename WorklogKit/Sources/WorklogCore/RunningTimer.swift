import Foundation

public struct RunningTimer: Codable, Sendable, Equatable {
    // Es también el id de las horas al parar: repetir el guardado no las duplica.
    public let id: UUID
    public var project: String
    public var activity: String?
    public var note: String
    public let start: Date

    public init(id: UUID = UUID(), project: String, activity: String = "", note: String = "", start: Date = Date()) {
        self.id = id
        self.project = project
        self.activity = activity.isEmpty ? nil : activity
        self.note = note
        self.start = start
    }
}
