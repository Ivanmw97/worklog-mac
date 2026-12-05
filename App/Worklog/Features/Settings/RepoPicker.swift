import SwiftUI
import UniformTypeIdentifiers
import WorklogCore
import WorklogGit

struct RepoPicker: View {
    let model: AppModel
    /// Carpetas ya elegidas fuera, desde la barra lateral.
    var initialFolders: [URL] = []

    @State private var found: [String] = []
    @State private var addedHere: Set<String> = []
    @State private var hasSearched = false
    @State private var isSearching = false
    @State private var isChoosingFolder = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button("Elegir carpeta o repo…", systemImage: "folder") {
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
                        : "Elige un repo o una carpeta raíz, por ejemplo Dev. Se buscan los repos que tenga dentro y te avisaremos si aparecen nuevos."
                )
                .foregroundStyle(.secondary)
                Spacer()
            } else {
                List {
                    ForEach(groups, id: \.folder) { group in
                        Section {
                            ForEach(group.paths, id: \.self, content: row)
                        } header: {
                            header(of: group.folder, paths: group.paths)
                        }
                    }
                }
            }

            roots
        }
        .task {
            if !initialFolders.isEmpty, !hasSearched {
                search(initialFolders)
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

    private func row(_ path: String) -> some View {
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

    private func header(of folder: String, paths: [String]) -> some View {
        HStack {
            Text((folder as NSString).abbreviatingWithTildeInPath)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer()
            // Compartir carpeta no significa ser el mismo producto: se ofrece, no se hace solo.
            if groupable(paths).count > 1 {
                Button("Juntar en un proyecto") { group(groupable(paths), named: folder) }
                    .buttonStyle(.link)
            }
        }
    }

    @ViewBuilder
    private var roots: some View {
        if let folders = model.settings.rootFolders, !folders.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("Carpetas raíz vigiladas")
                    .font(.headline)
                ForEach(folders, id: \.self) { root in
                    HStack {
                        Text((root as NSString).abbreviatingWithTildeInPath)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        Button("Ver repos") { search([URL(fileURLWithPath: root)]) }
                            .disabled(isSearching)
                        Button("Dejar de vigilar", systemImage: "minus.circle") {
                            model.update { $0.removeRoot(root) }
                        }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                    }
                }
            }
        }
    }

    private var groups: [(folder: String, paths: [String])] {
        Dictionary(grouping: found) { URL(fileURLWithPath: $0).deletingLastPathComponent().path }
            .map { (folder: $0.key, paths: $0.value) }
            .sorted { $0.folder.localizedStandardCompare($1.folder) == .orderedAscending }
    }

    private func groupable(_ paths: [String]) -> [String] {
        paths.filter { model.settings.repository(at: $0).map { $0.projectID == nil } ?? false }
    }

    private func group(_ paths: [String], named folder: String) {
        model.update { settings in
            let project = settings.addProject(named: URL(fileURLWithPath: folder).lastPathComponent)
            for path in paths {
                settings.updateRepository(path) { $0.projectID = project.id }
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
            let results = await Task.detached {
                let scanner = RepositoryScanner()
                return folders.map { folder in
                    (folder: folder.standardizedFileURL.path, repositories: scanner.repositories(in: folder))
                }
            }.value
            var seen: Set<String> = []
            found = results.flatMap(\.repositories).filter { seen.insert($0).inserted }
            // Un repo elegido directamente no es una raíz.
            let rootResults = results.filter { $0.repositories != [$0.folder] }
            if !rootResults.isEmpty {
                model.update { settings in
                    for result in rootResults {
                        settings.addRoot(result.folder, found: result.repositories)
                    }
                }
            }
            // Quien elige un repo concreto ya ha dicho que lo quiere.
            let direct = results.filter { $0.repositories == [$0.folder] }.map(\.folder).filter { !isAdded($0) }
            if !direct.isEmpty, model.update({ $0.add(paths: direct) }) {
                addedHere.formUnion(direct)
            }
            hasSearched = true
            isSearching = false
        }
    }
}
