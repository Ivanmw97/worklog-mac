import SwiftUI
import WorklogCore

struct ProjectsSidebar: View {
    let model: AppModel
    let entries: [DraftEntry]
    @Binding var project: String?
    let showSources: () -> Void

    var body: some View {
        List {
            Section("Proyectos") {
                row(path: nil, name: "Todos", duration: entries.totalDuration)

                ForEach(paths, id: \.self) { path in
                    row(
                        path: path,
                        name: model.name(of: path),
                        duration: entries.filter { $0.project == path }.totalDuration
                    )
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button("Repos y emails", systemImage: "gearshape", action: showSources)
                .buttonStyle(.borderless)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
        }
    }

    // Las horas guardadas de un repo que ya se quitó siguen teniendo su fila.
    private var paths: [String] {
        let removed = Set(entries.map(\.project)).subtracting(model.repositories)
        return model.repositories + removed.sorted()
    }

    private func row(path: String?, name: String, duration: TimeInterval) -> some View {
        Button {
            project = path
        } label: {
            HStack {
                if let path {
                    Circle()
                        .fill(model.color(of: path))
                        .frame(width: 8, height: 8)
                }
                Text(name)
                    .lineLimit(1)
                Spacer()
                Text(duration.hoursText)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .fontWeight(project == path ? .semibold : .regular)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(
            RoundedRectangle(cornerRadius: 6)
                .fill(project == path ? Color.accentColor.opacity(0.18) : .clear)
        )
    }
}
