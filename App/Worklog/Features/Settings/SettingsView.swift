import SwiftUI
import WorklogCore

enum SettingsTab: String {
    case projects, emails, billing, estimation

    static let storageKey = "settingsTab"
}

struct SettingsView: View {
    static let windowID = "settings"

    let model: AppModel

    @AppStorage(SettingsTab.storageKey) private var tab = SettingsTab.projects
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

            TabView(selection: $tab) {
                ProjectSettingsView(model: model)
                    .tabItem { Text("Proyectos") }
                    .tag(SettingsTab.projects)
                EmailSettingsView(model: model)
                    .tabItem { Text("Emails") }
                    .tag(SettingsTab.emails)
                BillingSettingsView(model: model)
                    .tabItem { Text("Facturación") }
                    .tag(SettingsTab.billing)
                estimation
                    .tabItem { Text("Estimación") }
                    .tag(SettingsTab.estimation)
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
                Text(
                    model.settings.usesActivitySources
                        ? "Con otras fuentes activadas estos dos valores no se usan. Las horas que hayas corregido no cambian."
                        : "Las horas que hayas corregido no cambian."
                )
                .foregroundStyle(.secondary)
            }
            .disabled(model.settings.usesActivitySources)

            ActivitySourcesSection(model: model)
            CalendarSection(model: model)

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
