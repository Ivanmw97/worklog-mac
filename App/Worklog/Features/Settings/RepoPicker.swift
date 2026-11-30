import SwiftUI
import UniformTypeIdentifiers
import WorklogGit

struct RepoPicker: View {
    let model: AppModel

    @State private var found: [String] = []
    @State private var addedHere: Set<String> = []
    @State private var hasSearched = false
    @State private var isSearching = false
    @State private var isChoosingFolder = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button("Elegir carpeta…", systemImage: "folder") {
                    isChoosingFolder = true
                }
                .disabled(isSearching || !model.canEdit)

                if isSearching {
                    ProgressView()
                        .controlSize(.small)
                }
                Spacer()
                if found.contains(where: { !isAdded($0) }) {
                    Button("Seleccionar todos", action: addAll)
                }
            }

            if found.isEmpty {
                Text(
                    hasSearched
                        ? "No hay repos Git en esa carpeta."
                        : "Elige una carpeta, por ejemplo Dev. Se buscan los repos que tenga dentro."
                )
                .foregroundStyle(.secondary)
                Spacer()
            } else {
                List(found, id: \.self) { path in
                    Toggle(
                        isOn: Binding(
                            get: { isAdded(path) },
                            set: { setAdded(path, $0) }
                        )
                    ) {
                        VStack(alignment: .leading) {
                            Text(
                                isAdded(path) && !addedHere.contains(path)
                                    ? "\(URL(fileURLWithPath: path).lastPathComponent) · ya añadido"
                                    : URL(fileURLWithPath: path).lastPathComponent)
                            Text(path)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                    }
                    // Desmarcar un repo que ya tenía ajustes los borraría; se quita desde su lista.
                    .disabled(isAdded(path) && !addedHere.contains(path))
                }
            }
        }
        .fileImporter(
            isPresented: $isChoosingFolder,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result {
                search(urls)
            }
        }
    }

    private func isAdded(_ path: String) -> Bool {
        model.settings.repositories.contains { $0.path == path }
    }

    private func setAdded(_ path: String, _ added: Bool) {
        if added {
            if model.update({ $0.add(paths: [path]) }) {
                addedHere.insert(path)
            }
        } else if model.update({ $0.removeRepository(path) }) {
            addedHere.remove(path)
        }
    }

    private func addAll() {
        let missing = found.filter { !isAdded($0) }
        if model.update({ $0.add(paths: missing) }) {
            addedHere.formUnion(missing)
        }
    }

    @MainActor
    private func search(_ folders: [URL]) {
        isSearching = true
        Task {
            let paths = await Task.detached {
                let scanner = RepositoryScanner()
                return folders.flatMap { scanner.repositories(in: $0) }
            }.value
            var seen: Set<String> = []
            found = paths.filter { seen.insert($0).inserted }
            hasSearched = true
            isSearching = false
        }
    }
}
