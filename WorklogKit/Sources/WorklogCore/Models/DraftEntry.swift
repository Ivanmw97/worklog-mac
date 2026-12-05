import Foundation

public struct DraftEntry: Sendable, Hashable, Identifiable {
    public enum Origin: Sendable, Hashable {
        case estimated, edited, manual
    }

    public enum Warning: Sendable, Hashable {
        case commitBurst, overlap
    }

    public let id: String
    public let storedID: UUID?
    public let origin: Origin
    public let project: String
    public let reference: String
    public let start: Date
    public let end: Date
    public let activity: String
    public let note: String
    public internal(set) var commits: [Commit]
    public internal(set) var commitKeys: [String]
    public internal(set) var warnings: Set<Warning> = []
    public internal(set) var isTimed = false
    /// Ids de las entradas con las que comparte tiempo.
    public internal(set) var overlapping: [String] = []

    public var duration: TimeInterval { end.timeIntervalSince(start) }

    public var isFromCalendar: Bool { commitKeys.contains { $0.hasPrefix(CalendarEvent.keyPrefix) } }

    /// Marcas de actividad, además de los commits, en las que se basan estas horas.
    public var markCount: Int { commitKeys.filter { $0.hasPrefix(ActivitySignal.keyPrefix) }.count }

    public func sharedDuration(with other: DraftEntry) -> TimeInterval {
        max(min(end, other.end).timeIntervalSince(max(start, other.start)), 0)
    }
}

public struct Draft: Sendable, Equatable {
    public let entries: [DraftEntry]
    public let hidden: [DraftEntry]

    /// Eventos que esperan saber de qué proyecto son. No suman horas hasta entonces.
    public let pending: [CalendarEvent]

    public init(entries: [DraftEntry] = [], hidden: [DraftEntry] = [], pending: [CalendarEvent] = []) {
        self.entries = entries
        self.hidden = hidden
        self.pending = pending
    }
}
