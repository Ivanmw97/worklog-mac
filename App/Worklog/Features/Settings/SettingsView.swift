import SwiftUI
import WorklogCore

struct SettingsView: View {
    static let windowID = "settings"

    let model: AppModel

    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        VStack(spacing: 0) {
            if let error = model.loadingError ?? model.savingError {
                Label(error, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
                    .textSelection(.enabled)
                    .padding(10)
            }

            TabView {
                ProjectSettingsView(model: model)
                    .tabItem { Text("Proyectos") }
                EmailSettingsView(model: model)
                    .tabItem { Text("Emails") }
                BillingSettingsView(model: model)
                    .tabItem { Text("Facturación") }
                estimation
                    .tabItem { Text("Estimación") }
            }
            .padding(.top, 10)
        }
    }

    private var estimation: some View {
        Form {
            Section {
                Stepper(value: minutes(\.maximumGapMinutes), in: 15...480, step: 15) {
                    LabeledContent(
                        "Misma sesión si pasan como máximo", value: "\(model.settings.maximumGapMinutes) min")
                }
                Stepper(value: minutes(\.leadMinutes), in: 0...240, step: 5) {
                    LabeledContent("Tiempo antes del primer commit", value: "\(model.settings.leadMinutes) min")
                }
            } footer: {
                Text("Las horas que hayas corregido no cambian.")
                    .foregroundStyle(.secondary)
            }

            Section {
                Button("Repetir asistente inicial") {
                    if model.update({ $0.hasCompletedSetup = false }) {
                        openWindow(id: DraftView.windowID)
                        dismissWindow(id: Self.windowID)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .disabled(!model.canEdit)
    }

    private func minutes(_ keyPath: WritableKeyPath<WorkSettings, Int> & Sendable) -> Binding<Int> {
        Binding(
            get: { model.settings[keyPath: keyPath] },
            set: { value in model.update { $0[keyPath: keyPath] = value } }
        )
    }
}
