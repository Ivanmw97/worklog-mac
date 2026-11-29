import SwiftUI
import WorklogCore

struct EntryEditor: View {
    let model: AppModel
    let entry: DraftEntry?
    let onSaved: @MainActor (String, Date) -> Void
    let onClose: @MainActor () -> Void

    @State private var project: String
    @State private var start: Date
    @State private var end: Date
    @State private var note: String

    init(
        model: AppModel,
        entry: DraftEntry?,
        defaultStart: Date,
        onSaved: @escaping @MainActor (String, Date) -> Void,
        onClose: @escaping @MainActor () -> Void
    ) {
        self.model = model
        self.entry = entry
        self.onSaved = onSaved
        self.onClose = onClose
        _project = State(initialValue: entry?.project ?? model.settings.keys.first ?? "")
        _start = State(initialValue: entry?.start ?? defaultStart)
        _end = State(initialValue: entry?.end ?? defaultStart.addingTimeInterval(3600))
        _note = State(initialValue: entry?.note ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(entry == nil ? "Horas a mano" : "Editar horas")
                    .font(.headline)
                Spacer()
                Button("Cerrar", systemImage: "xmark", action: onClose)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
            }
            .padding([.horizontal, .top], 16)

            Form {
                ForEach(warnings, id: \.self) { warning in
                    Label(warning, systemImage: "exclamationmark.circle")
                        .foregroundStyle(.orange)
                }

                Picker("Proyecto", selection: $project) {
                    ForEach(projects, id: \.self) { key in
                        Text(model.name(of: key)).tag(key)
                    }
                }
                DatePicker("Inicio", selection: $start)
                DatePicker("Fin", selection: $end)
                LabeledContent("Duración", value: end > start ? end.timeIntervalSince(start).hoursText : "—")
                TextField("Nota", text: $note, prompt: Text("Opcional"))

                if end <= start {
                    Text("El fin debe ser posterior al inicio.")
                        .foregroundStyle(.red)
                }

                if let commits = entry?.commits, !commits.isEmpty {
                    Section("Commits: \(commits.count)") {
                        ForEach(commits) { commit in
                            Text(commit.subject)
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                        }
                    }
                }
            }
            .formStyle(.grouped)

            VStack(spacing: 10) {
                Button {
                    if let id = model.save(entry, project: project, start: start, end: end, note: note) {
                        onSaved(id, start)
                    }
                } label: {
                    Text(entry == nil ? "Añadir" : "Guardar corrección")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!canSave)

                if let entry {
                    HStack {
                        if entry.origin == .edited {
                            Button("Volver a la estimación") {
                                model.revertToEstimate(entry)
                                onClose()
                            }
                        }
                        Spacer()
                        Button("Borrar", role: .destructive) {
                            model.hide(entry)
                            onClose()
                        }
                    }
                    .disabled(!model.canEdit)
                }
            }
            .padding(16)
        }
    }

    private var projects: [String] {
        let keys = model.settings.keys
        return keys.contains(project) ? keys : keys + [project]
    }

    private var hasChanges: Bool {
        guard let entry else { return true }
        return project != entry.project || start != entry.start || end != entry.end || note != entry.note
    }

    private var canSave: Bool {
        model.canEdit && hasChanges && end > start && !project.isEmpty
    }

    private var warnings: [String] {
        guard let entry else { return [] }
        var texts: [String] = []
        if entry.warnings.contains(.commitBurst) {
            texts.append("Hay commits muy seguidos. Es posible que empezaras antes.")
        }
        if entry.warnings.contains(.overlap) {
            texts.append("Se solapa con otras horas: ese tiempo cuenta dos veces.")
        }
        return texts
    }
}
