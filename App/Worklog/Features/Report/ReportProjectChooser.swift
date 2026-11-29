import SwiftUI
import WorklogCore

/// Primer paso: sin proyecto no hay documento que ajustar.
struct ReportProjectChooser: View {
    let viewModel: ReportViewModel

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("¿De qué proyecto?")
                .font(.title2.bold())
            Text("Después podrás ajustar el periodo, los datos y el aspecto.")
                .foregroundStyle(.secondary)
                .padding(.bottom, 10)

            if viewModel.model.settings.keys.isEmpty {
                Text("Todavía no hay proyectos. Añade tus repos en Ajustes.")
                Button("Abrir Ajustes") { openWindow(id: SettingsView.windowID) }
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(viewModel.model.settings.keys, id: \.self) { key in
                            projectButton(key)
                        }
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func projectButton(_ key: String) -> some View {
        Button {
            viewModel.select(key)
        } label: {
            HStack(spacing: 10) {
                Circle()
                    .fill(viewModel.model.color(of: key))
                    .frame(width: 10, height: 10)
                Text(viewModel.model.name(of: key))
                    .lineLimit(1)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 9))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
