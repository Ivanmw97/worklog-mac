import SwiftUI

/// Aviso para quien solo está usando commits y no sabe que puede sumar más fuentes.
struct SourcesHint: View {
    let model: AppModel

    @AppStorage("sourcesHintDismissed") private var isDismissed = false
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if !isDismissed, !model.settings.usesActivitySources {
            // Sin altura fija: en una ventana estrecha el texto empujaría todo fuera de la vista.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    message.lineLimit(1)
                    Spacer()
                    show
                    close
                }
                VStack(alignment: .leading, spacing: 6) {
                    message.lineLimit(3)
                    HStack {
                        show
                        Spacer()
                        close
                    }
                }
            }
            .padding(10)
            .background(Color.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
        }
    }

    private var message: some View {
        Label("Worklog solo está mirando tus commits. Activa más fuentes para estimar mejor.", systemImage: "lightbulb")
            .help("Worklog solo está mirando tus commits. Activa más fuentes para estimar mejor.")
    }

    private var show: some View {
        Button("Ver fuentes") {
            UserDefaults.standard.set(SettingsTab.estimation.rawValue, forKey: SettingsTab.storageKey)
            openWindow(id: SettingsView.windowID)
        }
    }

    private var close: some View {
        Button("Cerrar aviso", systemImage: "xmark") { isDismissed = true }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
    }
}
