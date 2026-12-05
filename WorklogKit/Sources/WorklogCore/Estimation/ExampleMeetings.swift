import Foundation

/// Reuniones inventadas para enseñar la función sin leer ningún calendario.
public enum ExampleMeetings {
    public static let calendarID = "example"

    public static func events(naming projects: [String], now: Date, calendar: Calendar = .current) -> [CalendarEvent] {
        let first = projects.first ?? "Tienda web"
        let second = projects.dropFirst().first ?? first
        // Días laborables atrás, hora, minutos de duración y título.
        let plan: [(day: Int, hour: Int, minutes: Int, title: String)] = [
            (1, 9, 15, "Daily del equipo"),
            (1, 12, 45, "Revisión semanal \(first)"),
            (2, 16, 60, "Comparar pasarelas de pago"),
            (3, 9, 15, "Daily del equipo"),
            (3, 11, 90, "Planificación \(second)"),
            (4, 10, 30, "Demo \(first)"),
            (5, 15, 60, "Diseño de la nueva portada"),
        ]
        var workdays: [Date] = []
        var day = calendar.startOfDay(for: now)
        while workdays.count < 5, let previous = calendar.date(byAdding: .day, value: -1, to: day) {
            day = previous
            if !calendar.isDateInWeekend(day) {
                workdays.append(day)
            }
        }
        return plan.enumerated().compactMap { index, item in
            guard let start = calendar.date(bySettingHour: item.hour, minute: 0, second: 0, of: workdays[item.day - 1])
            else { return nil }
            return CalendarEvent(
                id: "example-\(index)", calendarID: calendarID, title: item.title, start: start,
                end: start.addingTimeInterval(TimeInterval(item.minutes * 60)))
        }
    }
}
