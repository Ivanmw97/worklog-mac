import SwiftUI
import UniformTypeIdentifiers

struct SidebarView: View {
    let model: AppModel

    @State private var isChoosingFolder = false

    var body: some View {
        List {
            Section("Repos") {
                ForEach(model.repositories, id: \.self) { path in
                    Label(model.name(of: path), systemImage: "folder")
                        .help(path)
                        .contextMenu {
                            Button("Quitar", role: .destructive) {
                                model.remove(path)
                            }
                        }
                }

                Button("Añadir repos…", systemImage: "plus") {
                    isChoosingFolder = true
                }
                .buttonStyle(.borderless)
            }

            if !model.authors.isEmpty {
                Section("Mis emails") {
                    ForEach(model.authors) { author in
                        Toggle(isOn: Binding(
                            get: { model.selectedEmails.contains(author.email) },
                            set: { model.setEmail(author.email, selected: $0) }
                        )) {
                            Text(author.email)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .help("\(author.email) · commits: \(author.commitCount)")
                        }
                    }
                }
            }

            if !model.errors.isEmpty {
                Section("Errores") {
                    ForEach(model.errors, id: \.self) { error in
                        Text(error)
                            .foregroundStyle(.red)
                            .textSelection(.enabled)
                    }
                }
            }
        }
        .fileImporter(
            isPresented: $isChoosingFolder,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: true
        ) { result in
            if case let .success(urls) = result {
                model.add(urls)
            }
        }
    }
}
