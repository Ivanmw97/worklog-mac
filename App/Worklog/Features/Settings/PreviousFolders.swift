import SwiftUI
import WorklogCore

/// Rutas donde estuvo un repo. Se escriben porque la carpeta antigua ya no suele existir.
struct PreviousFolders: View {
    let model: AppModel
    let repository: Repository

    @State private var isAdding = false
    @State private var path = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(repository.previousPaths ?? [], id: \.self) { folder in
                HStack {
                    Text(folder)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .help(folder)
                    Spacer()
                    Button("Quitar carpeta", systemImage: "minus.circle") {
                        change { $0.removeAll { $0 == folder } }
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                }
            }
            Button("Añadir carpeta anterior…") {
                path = ""
                isAdding = true
            }
            .buttonStyle(.link)
        }
        .alert("Carpeta anterior", isPresented: $isAdding) {
            TextField("~/Desktop/mi-proyecto", text: $path)
            Button("Añadir", action: add)
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Escribe la ruta donde estaba este repo. Su actividad de entonces contará aquí.")
        }
    }

    private func add() {
        let typed = path.trimmingCharacters(in: .whitespaces)
        guard !typed.isEmpty else { return }
        let folder = URL(fileURLWithPath: (typed as NSString).expandingTildeInPath).standardizedFileURL.path
        guard folder != repository.path else { return }
        change { folders in
            if !folders.contains(folder) {
                folders.append(folder)
            }
        }
    }

    private func change(_ apply: (inout [String]) -> Void) {
        var folders = repository.previousPaths ?? []
        apply(&folders)
        model.update { $0.updateRepository(repository.path) { $0.previousPaths = folders.isEmpty ? nil : folders } }
    }
}
