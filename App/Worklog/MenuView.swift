import SwiftUI

struct MenuView: View {
    let model: AppModel

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            LabeledContent("Hoy", value: model.draft.entries.starting(in: .day, of: .now).totalDuration.hoursText)
            LabeledContent("Este mes", value: model.draft.entries.starting(in: .month, of: .now).totalDuration.hoursText)
            Text("Incluye estimaciones")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            HStack {
                Button("Ver borrador") {
                    openWindow(id: DraftView.windowID)
                    NSApp.activate()
                }
                Button("Actualizar") {
                    Task { await model.reload() }
                }
                .disabled(model.isLoading)
                Spacer()
                Button("Salir") {
                    NSApp.terminate(nil)
                }
            }
        }
        .padding()
        .frame(width: 300)
    }
}
