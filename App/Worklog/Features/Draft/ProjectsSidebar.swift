import SwiftUI
import UniformTypeIdentifiers
import WorklogCore

private struct ChosenFolders: Identifiable {
    let id = UUID()
    let urls: [URL]
}

struct ProjectsSidebar: View {
    let model: AppModel
    let entries: [DraftEntry]
    @Binding var project: String?
    @Binding var section: DraftSection
    let showSettings: () -> Void
    let showGuide: () -> Void

    @State private var hovered: String?
    @State private var renamed: String?
    @State private var newName = ""
    @State private var removed: String?
    @State private var isChoosingFolder = false
    @State private var chosen: ChosenFolders?
    @State private var isDropTarget = false

    var body: some View {
        VStack(spacing: 0) {
            Button {
                isChoosingFolder = true
            } label: {
                Label("Añadir carpeta o repo", systemImage: "folder.badge.plus")
                    .frame(maxWidth: .infinity)
            }
            .controlSize(.large)
            .help("Un repo suelto o una carpeta raíz con todo dentro. También puedes arrastrarla aquí.")
            .disabled(!model.canEdit)
            .padding(10)

            projects
                .frame(minHeight: 0, maxHeight: .infinity)

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                Button("Cómo funciona", systemImage: "questionmark.circle", action: showGuide)
                Button("Ajustes", systemImage: "gearshape", action: showSettings)
            }
            .buttonStyle(.borderless)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        }
        .overlay {
            if isDropTarget {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.accentColor, lineWidth: 2)
                    .allowsHitTesting(false)
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            let folders = urls.filter(\.hasDirectoryPath)
            guard model.canEdit, !folders.isEmpty else { return false }
            chosen = ChosenFolders(urls: folders)
            return true
        } isTargeted: {
            isDropTarget = $0
        }
        .fileImporter(
            isPresented: $isChoosingFolder,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result {
                chosen = ChosenFolders(urls: urls)
            }
        }
        .sheet(item: $chosen) { folders in
            RepoPickerSheet(model: model, folders: folders.urls) { chosen = nil }
        }
        .alert(
            "Cambiar nombre",
            isPresented: Binding(
                get: { renamed != nil },
                set: { if !$0 { renamed = nil } }
            ), presenting: renamed
        ) { key in
            TextField("Nombre", text: $newName)
            Button("Guardar") {
                let name = newName.trimmingCharacters(in: .whitespaces)
                model.update { $0.rename(key, to: name) }
            }
            Button("Cancelar", role: .cancel) {}
        } message: { _ in
            Text("Solo cambia en la app.")
        }
        .removalDialog(of: $removed, in: model)
    }

    private var projects: some View {
        List {
            Section("Ver") {
                sectionRow(.hours, title: "Horas", icon: "clock")
                sectionRow(.meetings, title: "Reuniones", icon: "calendar")
            }

            Section("Proyectos") {
                row(key: nil, name: "Todos", duration: entries.totalDuration)

                ForEach(keys, id: \.self) { key in
                    row(
                        key: key,
                        name: model.name(of: key),
                        duration: entries.filter { $0.project == key }.totalDuration
                    )
                    .contextMenu { actions(for: key) }
                }

                if model.settings.keys.isEmpty {
                    Text("Arrastra aquí tu carpeta de trabajo o pulsa «Añadir carpeta o repo».")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func sectionRow(_ value: DraftSection, title: String, icon: String) -> some View {
        Button {
            section = value
        } label: {
            HStack {
                Label(title, systemImage: icon)
                Spacer(minLength: 6)
                if value == .meetings && !model.draft.pending.isEmpty {
                    Text("\(Set(model.draft.pending.map { CalendarRules.normalized($0.title) }).count)")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 6)
                        .background(Color.orange.opacity(0.25), in: Capsule())
                        .help("Preguntas sobre reuniones")
                }
            }
            .fontWeight(section == value ? .semibold : .regular)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(
            RoundedRectangle(cornerRadius: 6)
                .fill(section == value ? Color.accentColor.opacity(0.18) : .clear)
        )
    }

    // Las horas guardadas de un repo que ya se quitó siguen teniendo su fila.
    private var keys: [String] {
        let current = model.settings.keys
        let orphans = Set(entries.map(\.project)).subtracting(current)
        return current + orphans.sorted()
    }

    @ViewBuilder
    private func actions(for key: String) -> some View {
        Group {
            if model.settings.project(withKey: key) != nil || model.settings.repository(at: key) != nil {
                Button("Cambiar nombre…", systemImage: "pencil") {
                    newName = model.name(of: key)
                    renamed = key
                }
            }
            Button("Quitar…", systemImage: "trash", role: .destructive) {
                removed = key
            }
        }
        .disabled(!model.canEdit)
    }

    private func row(key: String?, name: String, duration: TimeInterval) -> some View {
        HStack(spacing: 4) {
            Button {
                project = key
                section = .hours
            } label: {
                HStack {
                    if let key {
                        Circle()
                            .fill(model.color(of: key))
                            .frame(width: 8, height: 8)
                    }
                    Text(name)
                        .lineLimit(1)
                        .help(name)
                    Spacer(minLength: 6)
                    Text(duration.hoursText)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize()
                }
                .fontWeight(project == key ? .semibold : .regular)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if let key {
                // Siempre ocupa su hueco para que las horas no se muevan al pasar el ratón.
                Menu {
                    actions(for: key)
                } label: {
                    Image(systemName: "ellipsis")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .frame(width: 20)
                .opacity(hovered == key || project == key ? 1 : 0)
                .accessibilityLabel("Acciones de \(name)")
            } else {
                Color.clear.frame(width: 20, height: 1)
            }
        }
        .onHover { inside in
            if inside {
                hovered = key
            } else if hovered == key {
                hovered = nil
            }
        }
        .listRowBackground(
            RoundedRectangle(cornerRadius: 6)
                .fill(project == key ? Color.accentColor.opacity(0.18) : .clear)
        )
    }
}
