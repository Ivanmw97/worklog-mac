import Foundation

public struct RunningTimer: Codable, Sendable, Equatable {
    // Es también el id de las horas al parar: repetir el guardado no las duplica.
    public let id: UUID
    public var project: String
    public var activity: String?
    public var note: String
    public let start: Date

    public static let minimumDuration: TimeInterval = 60

    public func elapsed(at now: Date) -> TimeInterval {
        max(now.timeIntervalSince(start), 0)
    }

    public func isWorthSaving(endingAt end: Date) -> Bool {
        end.timeIntervalSince(start) >= Self.minimumDuration
    }

    /// Si está midiendo horas de una fila o de alguno de sus repos.
    public func belongs(to key: String, in settings: WorkSettings) -> Bool {
        settings.references(of: key).contains(project)
    }

    public init(id: UUID = UUID(), project: String, activity: String = "", note: String = "", start: Date = Date()) {
        self.id = id
        self.project = project
        self.activity = activity.isEmpty ? nil : activity
        self.note = note
        self.start = start
    }
}
