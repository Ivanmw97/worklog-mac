import Foundation

public enum CalendarRules {
    private static let minimumDuration: TimeInterval = 60
    private static let shortestNameToMatch = 3

    /// Eventos que pueden ser trabajo: de un calendario elegido, con hora y sin rechazar.
    public static func worked(_ events: [CalendarEvent], calendars: Set<String>, until now: Date) -> [CalendarEvent] {
        events
            .filter {
                calendars.contains($0.calendarID) && !$0.isAllDay && !$0.isDeclined
                    && $0.end.timeIntervalSince($0.start) >= minimumDuration && $0.end <= now
            }
            .sorted { ($0.start, $0.id) < ($1.start, $1.id) }
    }

    /// Proyecto de un evento: lo que la persona ya contestó para ese título o, si no, el único nombrado en él.
    /// Sin una respuesta clara devuelve `nil` para preguntar.
    public static func project(
        for title: String,
        remembered: [String: String],
        settings: WorkSettings
    ) -> String? {
        let text = normalized(title)
        if let key = remembered[text], settings.keys.contains(key) {
            return key
        }
        let named = settings.keys.filter { key in
            let name = normalized(settings.name(of: key))
            return name.count >= shortestNameToMatch && " \(text) ".contains(" \(name) ")
        }
        return named.count == 1 ? named[0] : nil
    }

    /// Título sin mayúsculas, tildes ni signos, para reconocer el mismo evento otro día.
    public static func normalized(_ title: String) -> String {
        title.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .split { !$0.isLetter && !$0.isNumber }
            .joined(separator: " ")
    }
}
