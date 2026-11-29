import SwiftUI
import WorklogCore

struct EntryEditor: View {
    private static let quickDurations: [(label: String, seconds: TimeInterval)] = [
        ("30 min", 1800), ("1 h", 3600), ("2 h", 7200), ("4 h", 14400),
    ]

    let model: AppModel
    let entry: DraftEntry?
    let onSaved: @MainActor (String, Date) -> Void
    let onClose: @MainActor () -> Void

    @State private var project: String
    @State private var start: Date
    @State private var end: Date
    @State private var activity: String
    @State private var note: String
    @State private var isNamingProject = false
    @State private var newProjectName = ""
    @State private var newProjectRate = ""

    init(
        model: AppModel,
        entry: DraftEntry?,
        defaultProject: String?,
        defaultStart: Date,
        onSaved: @escaping @MainActor (String, Date) -> Void,
        onClose: @escaping @MainActor () -> Void
    ) {
        self.model = model
        self.entry = entry
        self.onSaved = onSaved
        self.onClose = onClose
        _project = State(initialValue: entry?.project ?? defaultProject ?? "")
        _start = State(initialValue: entry?.start ?? defaultStart)
        _end = State(initialValue: entry?.end ?? defaultStart.addingTimeInterval(3600))
        _activity = State(initialValue: entry?.activity ?? "")
        _note = State(initialValue: entry?.note ?? "")
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    warnings

                    field("Proyecto") { projectPicker }
                    field("Tipo de trabajo") { activityPicker }
                    field("Cuándo") { times }
                    field("Descripción") { noteEditor }

                    if let commits = entry?.commits, !commits.isEmpty {
                        field("Commits: \(commits.count)") {
                            ForEach(commits) { commit in
                                Text(commit.subject)
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                            }
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Divider()
            footer
        }
        .alert("Proyecto nuevo", isPresented: $isNamingProject) {
            TextField("Nombre", text: $newProjectName)
            TextField("Tarifa por hora (opcional)", text: $newProjectRate)
            Button("Crear") {
                let name = newProjectName.trimmingCharacters(in: .whitespaces)
                if !name.isEmpty, let key = model.createProject(named: name, rate: DecimalInput.parse(newProjectRate)) {
                    project = key
                }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("No necesita repos. La tarifa se puede poner o cambiar en Ajustes › Proyectos.")
        }
    }

    private var header: some View {
        HStack {
            Text(entry == nil ? "Añadir horas" : "Editar horas")
                .font(.title3.bold())
            Spacer()
            Button("Cerrar", systemImage: "xmark", action: onClose)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
        }
        .padding([.horizontal, .top], 16)
    }

    private func field<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            content()
        }
    }

    private var projectPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker("Proyecto", selection: $project) {
                if project.isEmpty {
                    Text("Elige un proyecto").tag("")
                }
                ForEach(projects, id: \.self) { key in
                    Text(model.name(of: key)).tag(key)
                }
            }
            .labelsHidden()
            .controlSize(.large)

            Button("Proyecto nuevo…", systemImage: "plus") {
                newProjectName = ""
                newProjectRate = ""
                isNamingProject = true
            }
            .buttonStyle(.link)
        }
    }

    private var activityPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 108), spacing: 6)], spacing: 6) {
                ForEach(model.activities, id: \.self) { name in
                    chip(name, isSelected: activity == name) {
                        activity = activity == name ? "" : name
                    }
                }
            }
            TextField("Tipo de trabajo", text: $activity, prompt: Text("O escribe otro"))
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
        }
    }

    private var times: some View {
        VStack(alignment: .leading, spacing: 8) {
            DatePicker("Inicio", selection: $start)
            DatePicker("Fin", selection: $end)

            HStack(spacing: 6) {
                ForEach(Self.quickDurations, id: \.label) { option in
                    chip(option.label, isSelected: end.timeIntervalSince(start) == option.seconds) {
                        end = start.addingTimeInterval(option.seconds)
                    }
                }
            }

            if end > start {
                Text("Duración: \(end.timeIntervalSince(start).hoursText)")
                    .foregroundStyle(.secondary)
            } else {
                Text("El fin debe ser posterior al inicio.")
                    .foregroundStyle(.red)
            }
        }
    }

    private var noteEditor: some View {
        TextEditor(text: $note)
            .font(.body)
            .scrollContentBackground(.hidden)
            .padding(8)
            .frame(minHeight: 160)
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
            .overlay(alignment: .topLeading) {
                if note.isEmpty {
                    Text("¿Qué hiciste? Por ejemplo: comparar alternativas, leer documentación…")
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .allowsHitTesting(false)
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.secondary.opacity(0.3)))
            .accessibilityLabel("Descripción")
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Button(action: save) {
                Text(saveTitle)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!canSave)

            if project.isEmpty {
                Text("Elige un proyecto para guardar.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            if let entry {
                HStack {
                    if entry.origin == .edited {
                        Button("Volver a la estimación") {
                            model.revertToEstimate(entry)
                            onClose()
                        }
                    }
                    Spacer()
                    Button("Borrar estas horas", role: .destructive) {
                        model.hide(entry)
                        onClose()
                    }
                }
                .disabled(!model.canEdit)
            }
        }
        .padding(16)
    }

    private func chip(_ title: String, isSelected: Bool, action: @escaping @MainActor () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(
                    isSelected ? Color.accentColor.opacity(0.22) : Color.secondary.opacity(0.1),
                    in: RoundedRectangle(cornerRadius: 7)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .strokeBorder(isSelected ? Color.accentColor : .clear)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var projects: [String] {
        let keys = model.settings.keys
        return project.isEmpty || keys.contains(project) ? keys : keys + [project]
    }

    private var hasChanges: Bool {
        guard let entry else { return true }
        return project != entry.project || start != entry.start || end != entry.end
            || activity != entry.activity || note != entry.note
    }

    // Una estimación se puede confirmar tal cual; lo ya guardado solo si cambia.
    private var isConfirming: Bool {
        entry?.origin == .estimated && !hasChanges
    }

    private var saveTitle: String {
        if entry == nil { return "Añadir horas" }
        return isConfirming ? "Dar por buena" : "Guardar cambios"
    }

    private var canSave: Bool {
        model.canEdit && (hasChanges || isConfirming) && end > start && !project.isEmpty
    }

    private func save() {
        let kind = activity.trimmingCharacters(in: .whitespaces)
        if let id = model.save(entry, project: project, start: start, end: end, activity: kind, note: note) {
            onSaved(id, start)
        }
    }

    @ViewBuilder
    private var warnings: some View {
        if let entry {
            if entry.warnings.contains(.commitBurst) {
                warning("La sesión empieza con 3 commits en menos de 2 minutos, así que quizá empezaste antes. Ajusta el inicio o dala por buena.")
            }
            ForEach(model.draft.entries.filter { entry.overlapping.contains($0.id) }) { other in
                VStack(alignment: .leading, spacing: 4) {
                    warning("Coincide \(entry.sharedDuration(with: other).hoursText) con \(model.name(of: other.project)) (\(other.start.timeText) – \(other.end.timeText)). Ese rato cuenta dos veces.")
                    Button("Ver la otra entrada") {
                        model.request = .entry(other.id)
                    }
                    .buttonStyle(.link)
                }
            }
        }
    }

    private func warning(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.circle")
            .foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true)
    }
}
