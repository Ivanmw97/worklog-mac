import SwiftUI
import WorklogCore

struct CalendarSection: View {
    let model: AppModel

    var body: some View {
        Section {
            switch model.calendarPermission {
            case .notAsked:
                Text("Tus reuniones y bloques de trabajo pueden aparecer como horas propuestas.")
                Button("Conectar calendario…") {
                    Task { await model.connectCalendar() }
                }
            case .denied:
                Text("macOS no permite a Worklog leer tus calendarios.")
                Link(
                    "Abrir Privacidad y seguridad › Calendarios",
                    destination: URL(
                        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
            case .granted:
                if model.calendars.isEmpty {
                    Text(
                        "No hay calendarios en este Mac. Añade tu cuenta en Ajustes del Sistema › Cuentas de Internet.")
                }
                ForEach(model.calendars) { calendar in
                    Toggle(isOn: isOn(calendar.id)) {
                        Text(calendar.title)
                        Text(calendar.account)
                            .foregroundStyle(.secondary)
                    }
                }
                if model.settings.ignoredEventTitles?.isEmpty == false {
                    Button("Volver a preguntar por lo marcado como «No es trabajo»") {
                        model.update { $0.askAboutIgnoredEvents() }
                    }
                }
            }
        } header: {
            Text("Calendario")
        } footer: {
            Text(
                "Solo se leen los calendarios que marques, de los últimos 90 días. No se cambia nada en ellos. Los eventos de todo el día y los rechazados no cuentan."
            )
            .foregroundStyle(.secondary)
        }
        .disabled(!model.canEdit)
    }

    private func isOn(_ id: String) -> Binding<Bool> {
        Binding(
            get: { model.settings.calendarIDs?.contains(id) == true },
            set: { value in
                model.update { settings in
                    var ids = settings.calendarIDs ?? []
                    if value {
                        ids.insert(id)
                    } else {
                        ids.remove(id)
                    }
                    settings.calendarIDs = ids
                }
            }
        )
    }
}
