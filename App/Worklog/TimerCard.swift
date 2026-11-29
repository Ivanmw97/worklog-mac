import SwiftUI
import WorklogCore

struct TimerCard: View {
    let model: AppModel
    /// Recibe el id de las horas guardadas para poder revisarlas.
    let review: @MainActor (String) -> Void
    var onStop: (@MainActor (String) -> Void)?

    @State private var project = ""
    @State private var activity = ""
    @State private var note = ""
    @State private var isConfirmingDiscard = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let timer = model.timer {
                running(timer)
            } else {
                idle
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
        .disabled(!model.canEdit)
        .onChange(of: model.settings.keys) { _, keys in
            if !keys.contains(project) {
                project = ""
            }
        }
    }

    @ViewBuilder
    private var idle: some View {
        notice

        Text("Cronómetro")
            .font(.headline)

        // En la ventana cabe en dos filas; en el menú o con el editor abierto, en columna.
        ViewThatFits(in: .horizontal) {
            VStack(spacing: 8) {
                HStack(spacing: 12) {
                    projectPicker
                    activityPicker
                }
                HStack(spacing: 12) {
                    noteField
                    startButton
                        .frame(width: 130)
                }
            }
            .frame(minWidth: 440)

            VStack(spacing: 8) {
                projectPicker
                activityPicker
                noteField
                startButton
            }
        }
    }

    private var projectPicker: some View {
        Picker("Proyecto", selection: $project) {
            Text("Elige un proyecto").tag("")
            ForEach(model.settings.keys, id: \.self) { key in
                Text(model.name(of: key)).tag(key)
            }
        }
    }

    private var activityPicker: some View {
        Picker("Tipo", selection: $activity) {
            Text("Sin tipo").tag("")
            ForEach(model.activities, id: \.self) { name in
                Text(name).tag(name)
            }
        }
    }

    private var noteField: some View {
        TextField("Descripción", text: $note, prompt: Text("¿En qué vas a trabajar? (opcional)"))
            .labelsHidden()
            .textFieldStyle(.roundedBorder)
    }

    private var startButton: some View {
        Button {
            model.startTimer(project: project, activity: activity, note: note)
        } label: {
            Label("Empezar", systemImage: "play.fill")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(project.isEmpty)
    }

    @ViewBuilder
    private func running(_ timer: RunningTimer) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.name(of: model.settings.key(for: timer.project)))
                    .font(.headline)
                    .lineLimit(1)
                Text(subtitle(timer))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer()
            Text(timer.start, style: .timer)
                .font(.system(size: 24, weight: .bold))
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }

        Button {
            guard let result = model.stopTimer() else { return }
            note = ""
            isConfirmingDiscard = false
            if case let .saved(id, _, _) = result {
                onStop?(id)
            }
        } label: {
            Label("Parar y guardar", systemImage: "stop.fill")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)

        // Un diálogo cerraría el panel de la barra de menús, así que se confirma en el sitio.
        if isConfirmingDiscard {
            HStack {
                Text("¿Perder este tiempo?")
                Spacer()
                Button("Sí, descartar", role: .destructive) {
                    model.discardTimer()
                    isConfirmingDiscard = false
                }
                Button("No") { isConfirmingDiscard = false }
            }
        } else {
            Button("Descartar sin guardar") { isConfirmingDiscard = true }
                .buttonStyle(.link)
        }
    }

    @ViewBuilder
    private var notice: some View {
        switch model.timerNotice {
        case let .saved(id, project, duration):
            HStack {
                Label(
                    "Guardado: \(duration.hoursText) en \(model.name(of: model.settings.key(for: project)))",
                    systemImage: "checkmark.circle.fill"
                )
                .lineLimit(2)
                Spacer()
                Button("Revisar") { review(id) }
            }
        case .tooShort:
            Text("No se guardó: el cronómetro duró menos de un minuto.")
                .foregroundStyle(.secondary)
        case .none:
            EmptyView()
        }
    }

    private func subtitle(_ timer: RunningTimer) -> String {
        let since = "Desde las \(timer.start.timeText)"
        let details = [timer.activity, timer.note.isEmpty ? nil : timer.note].compactMap { $0 }
        return ([since] + details).joined(separator: " · ")
    }
}
