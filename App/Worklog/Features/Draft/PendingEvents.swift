import SwiftUI
import WorklogCore

/// Eventos del calendario que aún no se sabe de qué proyecto son.
struct PendingEvents: View {
    let model: AppModel
    let events: [CalendarEvent]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("¿De qué proyecto son? Sin responder no suman horas.")
                .font(.headline)
            // Una pregunta por título: la respuesta vale para todas sus repeticiones.
            ForEach(questions) { event in
                VStack(alignment: .leading, spacing: 6) {
                    Text(event.title)
                    Text(
                        "\(event.start.formatted(date: .abbreviated, time: .shortened)) · \(event.end.timeIntervalSince(event.start).hoursText)"
                    )
                    .foregroundStyle(.secondary)
                    HStack {
                        Menu("Elegir proyecto") {
                            ForEach(model.settings.keys, id: \.self) { key in
                                Button(model.name(of: key)) {
                                    model.update { $0.assignEvents(titled: event.title, to: key) }
                                }
                            }
                        }
                        .fixedSize()
                        Button("No es trabajo") {
                            model.update { $0.ignoreEvents(titled: event.title) }
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .disabled(!model.canEdit)
    }

    private var questions: [CalendarEvent] {
        var seen: Set<String> = []
        return events.reversed().filter { seen.insert(CalendarRules.normalized($0.title)).inserted }
    }
}
