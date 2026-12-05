import Foundation

public struct CalendarEvent: Sendable, Hashable, Identifiable {
    public let id: String
    public let calendarID: String
    public let title: String
    public let start: Date
    public let end: Date
    public let isAllDay: Bool
    public let isDeclined: Bool

    /// Identifica el evento en las horas guardadas. La fecha distingue las repeticiones.
    public var key: String { "\(Self.keyPrefix)\(id)|\(Int(start.timeIntervalSince1970))" }

    static let keyPrefix = "event|"

    public init(
        id: String,
        calendarID: String,
        title: String,
        start: Date,
        end: Date,
        isAllDay: Bool = false,
        isDeclined: Bool = false
    ) {
        self.id = id
        self.calendarID = calendarID
        self.title = title
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
        self.isDeclined = isDeclined
    }
}
