import SwiftUI
import WorklogCore

/// Interruptores de las fuentes y qué está encontrando cada una.
struct ActivitySourcesSection: View {
    let model: AppModel

    @State private var isAddingFolders = false

    var body: some View {
        Section {
            ForEach(ActivitySignal.Source.allCases, id: \.self) { source in
                Toggle(isOn: isOn(source)) {
                    Text(source.title)
                    Text(status(of: source))
                        .foregroundStyle(.secondary)
                }
            }
            if findsNothing {
                VStack(alignment: .leading, spacing: 6) {
                    Text("No hay actividad en tus carpetas. Añade donde desarrollas: un repo o una carpeta raíz.")
                    Button("Añadir carpeta…") { isAddingFolders = true }
                }
            }
        } header: {
            Text("Otras fuentes de actividad")
        } footer: {
            Text(
                "Todo se lee en tu Mac. Solo se usan la hora y la carpeta; el contenido no se guarda. ¿Moviste un repo? Añade su carpeta anterior en «Proyectos»."
            )
            .foregroundStyle(.secondary)
        }
        .disabled(!model.canEdit)
        .sheet(isPresented: $isAddingFolders) {
            RepoPickerSheet(model: model) { isAddingFolders = false }
        }
    }

    private var findsNothing: Bool {
        !model.isLoading
            && ActivitySignal.Source.allCases.contains {
                model.settings.reads($0) && model.recentMarks(from: $0) == 0
            }
    }

    private func status(of source: ActivitySignal.Source) -> String {
        guard model.settings.reads(source) else { return source.explanation }
        if model.isLoading { return "Leyendo…" }
        let count = model.recentMarks(from: source)
        if count == 0 {
            return "No encontramos actividad en tus repos en los últimos 30 días. ¿Estaban antes en otra carpeta?"
        }
        return "Marcas en los últimos 30 días: \(count)"
    }

    private func isOn(_ source: ActivitySignal.Source) -> Binding<Bool> {
        Binding(
            get: { model.settings.reads(source) },
            set: { value in model.update { $0.setReads(source, value) } }
        )
    }
}

extension ActivitySignal.Source {
    var title: String {
        switch self {
        case .reflog: "Historial de Git (reflog)"
        case .editorSave: "Guardados de VS Code"
        case .assistantPrompt: "Mensajes a Claude Code"
        }
    }

    var explanation: String {
        switch self {
        case .reflog: "Cambios de rama, rebases y otros movimientos en tus repos."
        case .editorSave: "A qué horas guardaste archivos de tus repos."
        case .assistantPrompt: "A qué horas escribiste al asistente dentro de tus repos."
        }
    }
}
