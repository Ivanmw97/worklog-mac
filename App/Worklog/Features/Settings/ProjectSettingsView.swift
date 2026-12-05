import SwiftUI
import WorklogCore

struct ProjectSettingsView: View {
    let model: AppModel

    @State private var chosen: String?
    @State private var removed: String?
    @State private var isAdding = false

    var body: some View {
        HStack(spacing: 0) {
            list
                .frame(minWidth: 180, idealWidth: 220, maxWidth: 260)
            Divider()
            detail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .disabled(!model.canEdit)
        .removalDialog(of: $removed, in: model)
        .sheet(isPresented: $isAdding) {
            VStack(spacing: 12) {
                RepoPicker(model: model)
                Button("Listo") { isAdding = false }
                    .keyboardShortcut(.defaultAction)
            }
            .padding()
            .frame(width: 480, height: 400)
        }
    }

    private var selected: String? {
        let all = model.settings.keys + model.settings.hiddenKeys
        if let chosen, all.contains(chosen) { return chosen }
        return all.first
    }

    private var list: some View {
        VStack(spacing: 0) {
            List(selection: Binding(get: { selected }, set: { chosen = $0 })) {
                Section("Proyectos") {
                    ForEach(model.settings.keys, id: \.self) { key in
                        listRow(key)
                    }
                }
                if !model.settings.hiddenKeys.isEmpty {
                    Section("Ocultos") {
                        ForEach(model.settings.hiddenKeys, id: \.self) { key in
                            listRow(key)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Button("Añadir repos…", systemImage: "folder.badge.plus") {
                    isAdding = true
                }
                Button("Agrupar en un proyecto nuevo", systemImage: "plus.square.on.square") {
                    createProject(with: nil)
                }
                .help("Un proyecto suma las horas de varios repos")
            }
            .buttonStyle(.borderless)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
        }
    }

    private func listRow(_ key: String) -> some View {
        Label(
            model.name(of: key),
            systemImage: model.settings.project(withKey: key) == nil ? "folder" : "square.stack"
        )
        .lineLimit(1)
        .tag(key)
        .contextMenu {
            Button("Quitar…", role: .destructive) { removed = key }
        }
    }

    @ViewBuilder
    private var detail: some View {
        if let key = selected {
            Form {
                nameSection(key)
                billingSection(key)

                if let project = model.settings.project(withKey: key) {
                    members(of: project)
                } else if let repository = model.settings.repository(at: key) {
                    folder(of: repository)
                }

                visibility(of: key)
            }
            .formStyle(.grouped)
            // Sin esto, el campo de nombre puede conservar el texto de la fila anterior.
            .id(key)
        } else {
            ContentUnavailableView(
                "Aún no hay proyectos",
                systemImage: "folder",
                description: Text("Pulsa «Añadir repos…» y elige una carpeta.")
            )
        }
    }

    private func nameSection(_ key: String) -> some View {
        Section {
            TextField(
                "Nombre",
                text: Binding(
                    get: { editableName(of: key) },
                    set: { value in model.update { $0.rename(key, to: value) } }
                ),
                prompt: Text(
                    model.settings.repository(at: key) == nil
                        ? "Nombre del proyecto"
                        : model.settings.defaultName(of: key))
            )
            .labelsHidden()
            .textFieldStyle(.roundedBorder)
            .font(.title3)
        } header: {
            Text("Nombre")
        } footer: {
            Text("Pon el que quieras: solo cambia en la app.")
                .foregroundStyle(.secondary)
        }
    }

    private func billingSection(_ key: String) -> some View {
        let billing = model.settings.billingOrDefault
        let general = billing.defaultRate.map { "General: \($0.formatted()) \(billing.currency)" }

        return Section {
            DecimalField(
                "Tarifa por hora (\(billing.currency))",
                prompt: general ?? "Sin tarifa",
                value: Binding(
                    get: { model.settings.billingOrDefault.rows[key]?.rate },
                    set: { value in
                        model.update { $0.updateBilling { $0.update(key) { $0.rate = value } } }
                    }
                )
            )
            TextField(
                "Cliente",
                text: Binding(
                    get: { model.settings.billingOrDefault.client(of: key) },
                    set: { value in
                        model.update { $0.updateBilling { $0.update(key) { $0.client = value } } }
                    }
                ),
                prompt: Text("Nombre y datos"),
                axis: .vertical
            )
            .lineLimit(2...6)
        } header: {
            Text("Informes y proformas")
        } footer: {
            Text("Si dejas la tarifa vacía se usa la general de «Facturación».")
                .foregroundStyle(.secondary)
        }
    }

    private func editableName(of key: String) -> String {
        if let project = model.settings.project(withKey: key) {
            return project.name
        }
        return model.settings.repository(at: key)?.customName ?? ""
    }

    private func members(of project: Project) -> some View {
        Section {
            ForEach(model.settings.repositories(in: project)) { repository in
                HStack {
                    Toggle(
                        isOn: Binding(
                            get: { repository.isIncluded },
                            set: { included in
                                model.update { $0.updateRepository(repository.path) { $0.isIncluded = included } }
                            }
                        )
                    ) {
                        Text(model.name(of: repository.path))
                        path(repository.path)
                    }
                    Spacer()
                    Button("Sacar") {
                        model.update { $0.updateRepository(repository.path) { $0.projectID = nil } }
                    }
                    .help("Vuelve a tener su propia fila")
                }
            }

            ForEach(model.settings.repositories(in: project)) { repository in
                LabeledContent(model.name(of: repository.path)) {
                    PreviousFolders(model: model, repository: repository)
                }
            }

            Menu("Añadir un repo a este proyecto") {
                ForEach(looseRepositories) { repository in
                    Button(model.name(of: repository.path)) {
                        model.update { $0.updateRepository(repository.path) { $0.projectID = project.id } }
                    }
                }
            }
            .disabled(looseRepositories.isEmpty)
        } header: {
            Text("Repos que suman aquí")
        } footer: {
            Text("Desmarca un repo para que sus horas no cuenten.")
                .foregroundStyle(.secondary)
        }
    }

    private func folder(of repository: Repository) -> some View {
        Section("Repo") {
            path(repository.path)
            PreviousFolders(model: model, repository: repository)

            Menu("Juntar con otros repos") {
                ForEach(model.settings.projects.filter { $0.isHidden != true }) { project in
                    Button("Sumar a «\(model.name(of: project.key))»") {
                        if model.update({ $0.updateRepository(repository.path) { $0.projectID = project.id } }) {
                            chosen = project.key
                        }
                    }
                }
                Button("Crear un proyecto con este repo") {
                    createProject(with: repository.path)
                }
            }
        }
    }

    private func visibility(of key: String) -> some View {
        Section {
            if model.settings.hiddenKeys.contains(key) {
                Button("Mostrar de nuevo", systemImage: "eye") {
                    model.update { $0.setHidden(false, key: key) }
                }
            }
            if let project = model.settings.project(withKey: key) {
                Button("Deshacer la agrupación", systemImage: "square.stack.3d.up.slash") {
                    model.removeProject(project)
                }
                .help("Cada repo vuelve a tener su fila y no se pierden horas")
            }
            Button("Quitar…", systemImage: "trash", role: .destructive) {
                removed = key
            }
        }
    }

    private func path(_ path: String) -> some View {
        Text(path)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .truncationMode(.middle)
            .help(path)
    }

    private var looseRepositories: [Repository] {
        model.settings.keys.compactMap { model.settings.repository(at: $0) }
    }

    private func createProject(with repositoryPath: String?) {
        var created: String?
        let saved = model.update { settings in
            let project = settings.addProject(named: "Proyecto nuevo")
            if let repositoryPath {
                settings.updateRepository(repositoryPath) { $0.projectID = project.id }
            }
            created = project.key
        }
        if saved {
            chosen = created
        }
    }
}
