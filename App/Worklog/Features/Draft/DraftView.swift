import SwiftUI
import WorklogCore

enum EditorSelection: Equatable {
    case entry(String)
    case new
}

struct DraftView: View {
    static let windowID = "draft"

    let model: AppModel

    @State private var chosenMonth: Date?
    @State private var project: String?
    @State private var selection: EditorSelection?

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if model.settings.hasCompletedSetup {
            browser
        } else {
            SetupView(model: model)
        }
    }

    private var browser: some View {
        NavigationSplitView {
            ProjectsSidebar(
                model: model,
                entries: monthEntries,
                project: $project,
                showSettings: { openWindow(id: SettingsView.windowID) }
            )
            .navigationSplitViewColumnWidth(min: 190, ideal: 230, max: 340)
        } detail: {
            VStack(alignment: .leading, spacing: 16) {
                errors
                monthHeader
                summary
                TimerCard(model: model, review: { reveal($0) }, onStop: { reveal($0) })
                entryList
            }
            .padding(20)
            // En ventanas anchas las filas no se estiran hasta ser difíciles de leer.
            .frame(maxWidth: 860, maxHeight: .infinity, alignment: .topLeading)
            .frame(maxWidth: .infinity)
            .inspector(isPresented: Binding(
                get: { selection != nil },
                set: { if !$0 { selection = nil } }
            )) {
                editor
                    .inspectorColumnWidth(min: 280, ideal: 360, max: 480)
            }
            .toolbar {
                Button("Actualizar", systemImage: "arrow.clockwise") {
                    Task { await model.reload() }
                }
                .disabled(model.isLoading)
            }
        }
        .onChange(of: model.settings.keys) {
            project = nil
            selection = nil
        }
        .onChange(of: Set(model.draft.entries.map(\.project))) { _, withHours in
            // Una fila que solo existía por sus horas desaparece al borrarlas.
            if let project, !withHours.contains(project), !model.settings.keys.contains(project) {
                self.project = nil
            }
        }
        .onChange(of: model.request, initial: true) {
            handleRequest()
        }
    }

    private func handleRequest() {
        guard let request = model.request else { return }
        model.request = nil

        switch request {
        case let .entry(id):
            if let entry = model.draft.entries.first(where: { $0.id == id }) {
                show(id, startingAt: entry.start)
            }
        case .newEntry:
            chosenMonth = monthStart(of: .now)
            project = nil
            selection = .new
        case let .project(key):
            chosenMonth = monthStart(of: .now)
            project = key
            selection = nil
        }
    }

    @ViewBuilder
    private var errors: some View {
        ForEach([model.loadingError, model.savingError].compactMap { $0 } + model.errors, id: \.self) { error in
            Label(error, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.red)
                .textSelection(.enabled)
        }
    }

    private var monthHeader: some View {
        HStack {
            Button("Mes anterior", systemImage: "chevron.left") {
                move(to: months.last { $0 < month })
            }
            .disabled(!months.contains { $0 < month })

            Text(month.formatted(.dateTime.month(.wide).year()))
                .font(.title2.bold())

            Button("Mes siguiente", systemImage: "chevron.right") {
                move(to: months.first { $0 > month })
            }
            .disabled(!months.contains { $0 > month })
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
    }

    private var summary: some View {
        HStack(alignment: .bottom) {
            totals
            Spacer()
            Button("Informe…", systemImage: "doc.richtext") {
                model.reportPreset = ReportPreset(project: project, month: month)
                openWindow(id: ReportView.windowID)
            }
            .controlSize(.large)
            .help("Informe de horas o proforma en PDF, o CSV")
            Button("Añadir horas", systemImage: "plus") {
                selection = .new
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!model.canEdit)
            .help("Para investigación, reuniones o cualquier trabajo sin commits")
        }
    }

    private var totals: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(visibleEntries.totalDuration.hoursText)
                .font(.system(size: 38, weight: .bold))
                .monospacedDigit()
            Text("Sin revisar (estimadas): \(visibleEntries.filter { $0.origin == .estimated }.totalDuration.hoursText)")
                .foregroundStyle(.secondary)
        }
    }

    private var entryList: some View {
        ScrollViewReader { proxy in
            scrollingEntries
                .task(id: selection) {
                    guard case let .some(.entry(id)) = selection else { return }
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
                if model.isLoading && model.draft.entries.isEmpty {
                    ProgressView("Leyendo repos…")
                } else if visibleEntries.isEmpty {
                    Text(model.settings.keys.isEmpty || model.settings.emails.isEmpty
                        ? "Para ver horas, añade tus repos y marca tus emails en «Ajustes»."
                        : "No hay horas en este mes.")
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

                if !hiddenEntries.isEmpty {
                    DisclosureGroup("Borradas: \(hiddenEntries.count)") {
                        ForEach(hiddenEntries) { entry in
                            HStack {
                                Text("\(entry.start.formatted(date: .abbreviated, time: .shortened)) · \(model.name(of: entry.project)) · \(entry.duration.hoursText)")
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

    @ViewBuilder
    private var editor: some View {
        switch selection {
        case .some(.new):
            EntryEditor(
                model: model,
                entry: nil,
                // Solo se preselecciona el proyecto que se está mirando; con «Todos», hay que elegir.
                defaultProject: project,
                defaultStart: defaultStart,
                onSaved: show,
                onClose: close
            )
            .id("new")
        case let .some(.entry(id)):
            if let entry = model.draft.entries.first(where: { $0.id == id }) {
                EntryEditor(
                    model: model,
                    entry: entry,
                    defaultProject: nil,
                    defaultStart: entry.start,
                    onSaved: show,
                    onClose: close
                )
                    // Si la entrada cambia al releer Git, el formulario debe empezar de nuevo.
                    .id(entry)
            } else {
                Text("Esta entrada ya no existe.")
                    .foregroundStyle(.secondary)
                    .frame(maxHeight: .infinity)
            }
        case .none:
            EmptyView()
        }
    }

    private func show(_ id: String, startingAt start: Date) {
        chosenMonth = monthStart(of: start)
        if model.draft.entries.first(where: { $0.id == id })?.project != project {
            project = nil
        }
        selection = .entry(id)
    }

    private func reveal(_ id: String) {
        guard let entry = model.draft.entries.first(where: { $0.id == id }) else { return }
        show(id, startingAt: entry.start)
    }

    private func isJustSaved(_ entry: DraftEntry) -> Bool {
        if case let .saved(id, _, _) = model.timerNotice { return entry.id == id }
        return false
    }

    private func close() {
        selection = nil
    }

    private func move(to newMonth: Date?) {
        chosenMonth = newMonth
        selection = nil
    }

    private func monthStart(of date: Date) -> Date {
        Calendar.current.dateInterval(of: .month, for: date)?.start ?? date
    }

    private var months: [Date] {
        let withEntries = (model.draft.entries + model.draft.hidden).map { monthStart(of: $0.start) }
        return Set(withEntries + [monthStart(of: .now)]).sorted()
    }

    private var month: Date {
        chosenMonth
            ?? model.draft.entries.last.map { monthStart(of: $0.start) }
            ?? monthStart(of: .now)
    }

    private var monthEntries: [DraftEntry] {
        model.draft.entries.starting(in: .month, of: month)
    }

    private var visibleEntries: [DraftEntry] {
        monthEntries.filter { project == nil || $0.project == project }
    }

    private var hiddenEntries: [DraftEntry] {
        model.draft.hidden.starting(in: .month, of: month)
    }

    private var days: [(date: Date, entries: [DraftEntry])] {
        Dictionary(grouping: visibleEntries) { Calendar.current.startOfDay(for: $0.start) }
            // Lo más reciente arriba, para que lo recién guardado se vea sin buscarlo.
            .map { (date: $0.key, entries: Array($0.value.reversed())) }
            .sorted { $0.date > $1.date }
    }

    private var defaultStart: Date {
        if Calendar.current.isDate(month, equalTo: .now, toGranularity: .month) {
            return Date.now.addingTimeInterval(-3600)
        }
        return Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: month) ?? month
    }
}
