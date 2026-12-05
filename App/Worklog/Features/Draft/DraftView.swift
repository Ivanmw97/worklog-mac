import SwiftUI
import WorklogCore

enum DraftSection {
    case hours, meetings
}

enum EditorSelection: Equatable {
    case entry(String)
    case new
}

struct DraftView: View {
    static let windowID = "draft"

    let model: AppModel

    @State private var chosenMonth: Date?
    @State private var chosenDay: Date?
    @State private var project: String?
    @State private var selection: EditorSelection?
    @State private var section = DraftSection.hours

    @Environment(\.openWindow) private var openWindow
    @AppStorage("howItWorksSeen") private var hasSeenGuide = false
    @State private var isShowingGuide = false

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
                section: $section,
                showSettings: { openWindow(id: SettingsView.windowID) },
                showGuide: { isShowingGuide = true }
            )
            .navigationSplitViewColumnWidth(min: 190, ideal: 230, max: 340)
        } detail: {
            switch section {
            case .hours: hours
            case .meetings: MeetingsView(model: model)
            }
        }
        .sheet(isPresented: $isShowingGuide) {
            HowItWorks { isShowingGuide = false }
        }
        .onAppear {
            // En las capturas automáticas la guía taparía la ventana.
            if !hasSeenGuide, ProcessInfo.processInfo.environment["WORKLOG_SCREENSHOTS"] == nil {
                hasSeenGuide = true
                isShowingGuide = true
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

    private var hours: some View {
        VStack(alignment: .leading, spacing: 16) {
            errors
            NewRepositoriesHint(model: model)
            SourcesHint(model: model)
            DraftMonthHeader(month: month, months: months, move: { move(to: $0) }, days: days, day: $chosenDay)
            DraftSummary(
                model: model,
                entries: visibleEntries,
                project: project,
                month: month,
                add: { selection = .new },
                reveal: { reveal($0) }
            )
            DraftEntryList(
                model: model,
                entries: visibleEntries,
                hidden: hiddenEntries,
                pending: model.draft.pending.filter {
                    Calendar.current.isDate($0.start, equalTo: month, toGranularity: .month) && isShown($0.start)
                },
                selection: $selection
            )
        }
        .padding(20)
        // En ventanas anchas las filas no se estiran hasta ser difíciles de leer.
        // Sin altura mínima, lo que no quepa se corta por abajo en vez de empujar toda la ventana.
        .frame(maxWidth: 860, minHeight: 0, maxHeight: .infinity, alignment: .topLeading)
        .frame(maxWidth: .infinity)
        .inspector(
            isPresented: Binding(
                get: { selection != nil },
                set: { if !$0 { selection = nil } }
            )
        ) {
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

    private func handleRequest() {
        guard let request = model.request else { return }
        model.request = nil
        section = .hours

        switch request {
        case .meetings:
            section = .meetings
            selection = nil
        case .entry(let id):
            if let entry = model.draft.entries.first(where: { $0.id == id }) {
                show(id, startingAt: entry.start)
            }
        case .newEntry:
            chosenMonth = monthStart(of: .now)
            chosenDay = nil
            project = nil
            selection = .new
        case .project(let key):
            chosenMonth = monthStart(of: .now)
            chosenDay = nil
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
        case .some(.entry(let id)):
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
        chosenDay = nil
        if model.draft.entries.first(where: { $0.id == id })?.project != project {
            project = nil
        }
        selection = .entry(id)
    }

    private func reveal(_ id: String) {
        guard let entry = model.draft.entries.first(where: { $0.id == id }) else { return }
        show(id, startingAt: entry.start)
    }

    private func close() {
        selection = nil
    }

    private func move(to newMonth: Date?) {
        chosenMonth = newMonth
        chosenDay = nil
        selection = nil
    }

    private func monthStart(of date: Date) -> Date {
        Calendar.current.dateInterval(of: .month, for: date)?.start ?? date
    }

    private var months: [Date] {
        let withEntries = (model.draft.entries + model.draft.hidden).map { monthStart(of: $0.start) }
        let withQuestions = model.draft.pending.map { monthStart(of: $0.start) }
        return Set(withEntries + withQuestions + [monthStart(of: .now)]).sorted()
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
        monthEntries.filter { (project == nil || $0.project == project) && isShown($0.start) }
    }

    private var hiddenEntries: [DraftEntry] {
        model.draft.hidden.starting(in: .month, of: month).filter { isShown($0.start) }
    }

    private func isShown(_ date: Date) -> Bool {
        chosenDay.map { Calendar.current.isDate(date, inSameDayAs: $0) } ?? true
    }

    /// Días del mes que tienen algo que ver, del más reciente al más antiguo.
    private var days: [Date] {
        let dates =
            monthEntries.filter { project == nil || $0.project == project }.map(\.start)
            + model.draft.pending.map(\.start).filter {
                Calendar.current.isDate($0, equalTo: month, toGranularity: .month)
            }
        let found = Set(dates.map { Calendar.current.startOfDay(for: $0) })
        // El día elegido sigue en la lista aunque al cambiar de proyecto se quede vacío.
        return found.union([chosenDay].compactMap { $0 }).sorted(by: >)
    }

    private var defaultStart: Date {
        if let chosenDay, !Calendar.current.isDateInToday(chosenDay) {
            return Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: chosenDay) ?? chosenDay
        }
        if Calendar.current.isDate(month, equalTo: .now, toGranularity: .month) {
            return Date.now.addingTimeInterval(-3600)
        }
        return Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: month) ?? month
    }
}
