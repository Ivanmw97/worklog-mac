import SwiftUI
import WorklogCore

struct TimerCard: View {
    let model: AppModel
    /// Recibe el id de las horas guardadas para poder revisarlas.
    let review: @MainActor (String) -> Void
    var onStop: (@MainActor (String) -> Void)?
    /// Versión estrecha para el menú de la barra.
    var isCompact = false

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

        if isCompact {
            compactIdle
        } else {
            wideIdle
        }
    }

    @ViewBuilder
    private var compactIdle: some View {
        HStack(spacing: 8) {
            PopUpPicker(
                label: "Proyecto",
                selection: $project,
                options: [PopUpPicker.Option(value: "", title: "Proyecto")]
                    + model.settings.keys.map { PopUpPicker.Option(value: $0, title: model.name(of: $0)) }
            )
            .frame(maxWidth: .infinity)

            PopUpPicker(
                label: "Tipo de trabajo",
                selection: $activity,
                options: [PopUpPicker.Option(value: "", title: "Sin tipo")]
                    + model.activities.map { PopUpPicker.Option(value: $0, title: $0) }
            )
            .frame(maxWidth: .infinity)
        }
        noteField
            .controlSize(.large)
        startButton
    }

    @ViewBuilder
    private var wideIdle: some View {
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
            Label(isCompact ? "Empezar cronómetro" : "Empezar", systemImage: "play.fill")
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
                .font(.system(size: isCompact ? 28 : 24, weight: .bold))
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }

        if isConfirmingDiscard {
            if !isCompact {
                stopButton
            }
            // Un diálogo cerraría el panel de la barra de menús, así que se confirma en el sitio.
            HStack {
                Text("¿Perder este tiempo?")
                Spacer()
                Button("Sí, descartar", role: .destructive) {
                    model.discardTimer()
                    isConfirmingDiscard = false
                }
                Button("No") { isConfirmingDiscard = false }
            }
        } else if isCompact {
            HStack(spacing: 8) {
                stopButton
                    .tint(.red)
                Button("Descartar") { isConfirmingDiscard = true }
                    .controlSize(.large)
                    .help("Descartar sin guardar")
            }
        } else {
            stopButton
            Button("Descartar sin guardar") { isConfirmingDiscard = true }
                .buttonStyle(.link)
        }
    }

    private var stopButton: some View {
        Button {
            guard let result = model.stopTimer() else { return }
            note = ""
            isConfirmingDiscard = false
            if case .saved(let id, _, _) = result {
                onStop?(id)
            }
        } label: {
            Label("Parar y guardar", systemImage: "stop.fill")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
    }

    @ViewBuilder
    private var notice: some View {
        switch model.timerNotice {
        case .saved(let id, let project, let duration):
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

/// El cronómetro en la ventana: un botón que, mientras corre, muestra el tiempo.
struct TimerButton: View {
    let model: AppModel
    let reveal: @MainActor (String) -> Void

    @State private var isOpen = false

    var body: some View {
        Button {
            isOpen.toggle()
        } label: {
            if let timer = model.timer {
                HStack(spacing: 6) {
                    Image(systemName: "record.circle.fill")
                        .foregroundStyle(.red)
                    Text(timer.start, style: .timer)
                        .monospacedDigit()
                }
            } else {
                Label("Cronómetro", systemImage: "play.circle")
            }
        }
        .controlSize(.large)
        .fixedSize()
        .help(model.timer == nil ? "Medir un trabajo mientras lo haces" : "Cronómetro en marcha: ver o parar")
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            TimerCard(model: model, review: { open($0) }, onStop: { open($0) }, isCompact: true)
                .padding(10)
                .frame(width: 340)
        }
    }

    private func open(_ id: String) {
        isOpen = false
        reveal(id)
    }
}
