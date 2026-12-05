import SwiftUI
import WorklogCore

/// Las horas del mes agrupadas por día, con las borradas al final.
struct DraftEntryList: View {
    let model: AppModel
    let entries: [DraftEntry]
    let hidden: [DraftEntry]
    var pending: [CalendarEvent] = []
    @Binding var selection: EditorSelection?

    var body: some View {
        ScrollViewReader { proxy in
            scrollingEntries
                .task(id: selection) {
                    guard case .some(.entry(let id)) = selection else { return }
                    // Si la lista acaba de cambiar de mes o filtro, la fila aún no existe.
                    try? await Task.sleep(for: .milliseconds(100))
                    guard !Task.isCancelled else { return }
                    withAnimation { proxy.scrollTo(id) }
                }
        }
    }

    private var scrollingEntries: some View {
        ScrollView {
            // Sin carga perezosa: el desplazamiento no encuentra filas que aún no se han creado.
            VStack(alignment: .leading, spacing: 8) {
                if !pending.isEmpty {
                    PendingEvents(model: model, events: pending)
                }

                if model.isLoading && model.draft.entries.isEmpty {
                    ProgressView("Leyendo repos…")
                } else if entries.isEmpty {
                    Text(
                        model.settings.keys.isEmpty || model.settings.emails.isEmpty
                            ? "Para ver horas, añade tus repos y marca tus emails en «Ajustes»."
                            : "No hay horas en este mes."
                    )
                    .foregroundStyle(.secondary)
                }

                ForEach(days, id: \.date) { day in
                    HStack {
                        Text(day.date.dayTitle)
                            .font(.headline)
                        Spacer()
                        Text(day.entries.totalDuration.hoursText)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .padding(.top, 12)
                    .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        ForEach(day.entries) { entry in
                            if entry.id != day.entries.first?.id {
                                Divider()
                                    .padding(.leading, 12)
                            }
                            EntryCard(
                                model: model,
                                entry: entry,
                                isSelected: selection == .entry(entry.id),
                                isJustSaved: isJustSaved(entry)
                            ) {
                                selection = .entry(entry.id)
                            }
                            .id(entry.id)
                        }
                    }
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.secondary.opacity(0.2)))
                }

                if !hidden.isEmpty {
                    DisclosureGroup("Borradas: \(hidden.count)") {
                        ForEach(hidden) { entry in
                            HStack {
                                Text(
                                    "\(entry.start.formatted(date: .abbreviated, time: .shortened)) · \(model.name(of: entry.project)) · \(entry.duration.hoursText)"
                                )
                                Spacer()
                                Button("Recuperar") { model.restore(entry) }
                            }
                        }
                    }
                    .padding(.top, 8)
                }
            }
        }
    }

    private func isJustSaved(_ entry: DraftEntry) -> Bool {
        if case .saved(let id, _, _) = model.timerNotice { return entry.id == id }
        return false
    }

    private var days: [(date: Date, entries: [DraftEntry])] {
        Dictionary(grouping: entries) { Calendar.current.startOfDay(for: $0.start) }
            // Lo más reciente arriba, para que lo recién guardado se vea sin buscarlo.
            .map { (date: $0.key, entries: Array($0.value.reversed())) }
            .sorted { $0.date > $1.date }
    }
}
