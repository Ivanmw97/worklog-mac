import SwiftUI
import WorklogCore

struct MenuView: View {
    let model: AppModel

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if model.settings.hasCompletedSetup {
                TimerCard(model: model, review: { open(.entry($0)) }, isCompact: true)
                MenuSummary(model: model, open: { open($0) })
                Divider()
                actions
            } else {
                Text("Falta elegir tus repos y tus emails.")
                Button("Empezar", action: openDraft)
                    .buttonStyle(.borderedProminent)
                Divider()
            }

            bottomBar
        }
        .padding(14)
        .frame(width: 340)
    }

    private var actions: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                MenuRow(isFilled: true, perform: { open(.newEntry) }) {
                    Label("Añadir horas", systemImage: "plus.circle")
                }
                .disabled(!model.canEdit)
                .help("Añadir horas sin commits")

                MenuRow(isFilled: true, perform: openReport) {
                    Label("Informe PDF", systemImage: "doc.richtext")
                }
                .help("Crear informe o proforma en PDF")
            }

            MenuRow(isFilled: true, perform: openDraft) {
                Label("Revisar mis horas", systemImage: "list.bullet.rectangle")
            }
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 4) {
            if model.settings.hasCompletedSetup {
                tool("Buscar commits nuevos", "arrow.clockwise") {
                    Task { await model.reload() }
                }
                .disabled(model.isLoading)
                Text(readStatus)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            tool("Ajustes", "gearshape", perform: openSettings)
            tool("Salir de Worklog", "power") { NSApp.terminate(nil) }
        }
    }

    private func tool(_ title: String, _ icon: String, perform: @escaping @MainActor () -> Void) -> some View {
        Button(action: perform) {
            Image(systemName: icon)
                .frame(width: 30, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .help(title)
        .accessibilityLabel(title)
    }

    private var readStatus: String {
        if model.isLoading { return "Leyendo…" }
        guard let date = model.lastReadAt else { return "" }
        return "Leído a las \(date.timeText)"
    }

    private func openReport() {
        model.reportPreset = ReportPreset(project: nil, month: .now)
        openWindow(id: ReportView.windowID)
        NSApp.activate()
    }

    private func openSettings() {
        openWindow(id: SettingsView.windowID)
        NSApp.activate()
    }

    private func open(_ request: DraftRequest) {
        model.request = request
        openDraft()
    }

    private func openDraft() {
        openWindow(id: DraftView.windowID)
        NSApp.activate()
    }
}
