@preconcurrency import EventKit
import WorklogCore

struct CalendarInfo: Identifiable, Equatable {
    let id: String
    let title: String
    let account: String
}

enum CalendarPermission {
    case notAsked, granted, denied
}

/// Lee las cuentas de calendario del Mac. Nunca escribe en ellas.
@MainActor
final class CalendarReader {
    private var store = EKEventStore()

    static var permission: CalendarPermission {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .notDetermined: .notAsked
        case .fullAccess: .granted
        default: .denied
        }
    }

    nonisolated static func requestAccess() async {
        _ = try? await EKEventStore().requestFullAccessToEvents()
    }

    /// Un almacén creado antes de conceder el permiso no ve los calendarios.
    func reset() {
        store = EKEventStore()
    }

    func calendars() -> [CalendarInfo] {
        store.calendars(for: .event)
            .map { CalendarInfo(id: $0.calendarIdentifier, title: $0.title, account: $0.source.title) }
            .sorted { ($0.account, $0.title) < ($1.account, $1.title) }
    }

    func events(in ids: Set<String>, days: Int) -> [CalendarEvent] {
        let chosen = store.calendars(for: .event).filter { ids.contains($0.calendarIdentifier) }
        // Con una lista vacía, EventKit buscaría en todos los calendarios.
        guard !chosen.isEmpty else { return [] }
        let start = Date.now.addingTimeInterval(-TimeInterval(days * 24 * 3600))
        let predicate = store.predicateForEvents(withStart: start, end: .now, calendars: chosen)

        return store.events(matching: predicate).map { event in
            CalendarEvent(
                id: event.calendarItemIdentifier,
                calendarID: event.calendar.calendarIdentifier,
                title: event.title ?? "Evento sin título",
                start: event.startDate,
                end: event.endDate,
                isAllDay: event.isAllDay,
                isDeclined: event.attendees?.contains {
                    $0.isCurrentUser && $0.participantStatus == .declined
                } ?? false
            )
        }
    }
}
