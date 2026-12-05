import Foundation

public struct Project: Codable, Sendable, Hashable, Identifiable {
    public let id: UUID
    public var name: String
    // Opcional para poder leer ajustes guardados antes de que existiera.
    public var isHidden: Bool?

    public var key: String { "project:\(id.uuidString)" }
}

public struct Repository: Codable, Sendable, Hashable, Identifiable {
    public let path: String
    public var customName: String?
    public var isIncluded: Bool
    public var projectID: UUID?
    /// Carpetas donde estuvo antes: su historial de actividad se quedó allí.
    public var previousPaths: [String]?

    public var id: String { path }

    public init(path: String, customName: String? = nil, isIncluded: Bool = true, projectID: UUID? = nil) {
        self.path = path
        self.customName = customName
        self.isIncluded = isIncluded
        self.projectID = projectID
    }
}

/// Una «clave» identifica una fila de horas: un proyecto o un repo sin proyecto (su ruta).
public struct WorkSettings: Codable, Sendable, Equatable {
    // Carpetas tan genéricas necesitan la carpeta superior para saber qué repo es.
    private static let genericNames: Set<String> = [
        "android", "api", "app", "backend", "client", "frontend", "ios", "mobile", "server", "web",
    ]

    public var projects: [Project]
    public private(set) var repositories: [Repository]
    public var emails: [String]
    public var maximumGapMinutes: Int
    public var leadMinutes: Int
    public var hasCompletedSetup: Bool
    // Opcional para poder leer ajustes guardados antes de que existiera.
    public var billing: Billing?
    // Sin valor no se lee nada fuera de Git: cada fuente la activa la persona.
    public var activitySources: Set<String>?
    // Opcionales para poder leer ajustes guardados antes de que existieran.
    public private(set) var rootFolders: [String]?
    public var calendarIDs: Set<String>?
    /// Lo que la persona contestó para cada título de evento.
    public private(set) var calendarAnswers: [String: String]?
    public private(set) var ignoredEventTitles: Set<String>?
    public private(set) var dismissedPaths: [String]?

    public init(repositoryPaths: [String] = [], emails: [String] = [], hasCompletedSetup: Bool = false) {
        projects = []
        repositories = repositoryPaths.map { Repository(path: $0) }
        self.emails = emails
        maximumGapMinutes = 120
        leadMinutes = 30
        self.hasCompletedSetup = hasCompletedSetup
    }

    public var estimation: EstimationSettings {
        EstimationSettings(
            maximumGap: TimeInterval(maximumGapMinutes * 60),
            leadTime: TimeInterval(leadMinutes * 60)
        )
    }

    public func reads(_ source: ActivitySignal.Source) -> Bool {
        activitySources?.contains(source.rawValue) == true
    }

    /// Recuerda una carpeta raíz. Lo que ya había y no se marcó no se vuelve a proponer.
    public mutating func addRoot(_ root: String, found: [String]) {
        if rootFolders?.contains(root) != true {
            rootFolders = (rootFolders ?? []) + [root]
        }
        dismiss(found.filter { repository(at: $0) == nil })
    }

    /// Deja de vigilar la carpeta. Los repos ya añadidos se quedan.
    public mutating func removeRoot(_ root: String) {
        rootFolders?.removeAll { $0 == root }
    }

    public mutating func dismiss(_ paths: [String]) {
        let known = Set(dismissedPaths ?? [])
        let added = paths.filter { !known.contains($0) }
        if !added.isEmpty {
            dismissedPaths = (dismissedPaths ?? []) + added
        }
    }

    /// De los repos encontrados en las raíces, los que aún no se han añadido ni descartado.
    public func unreviewed(_ found: [String]) -> [String] {
        let dismissed = Set(dismissedPaths ?? [])
        return found.filter { repository(at: $0) == nil && !dismissed.contains($0) }
    }

    public mutating func assignEvents(titled title: String, to key: String) {
        var answers = calendarAnswers ?? [:]
        answers[CalendarRules.normalized(title)] = key
        calendarAnswers = answers
        ignoredEventTitles?.remove(CalendarRules.normalized(title))
    }

    public mutating func ignoreEvents(titled title: String) {
        ignoredEventTitles = (ignoredEventTitles ?? []).union([CalendarRules.normalized(title)])
    }

    public mutating func askAboutIgnoredEvents() {
        ignoredEventTitles = nil
    }

    public func ignoresEvents(titled title: String) -> Bool {
        ignoredEventTitles?.contains(CalendarRules.normalized(title)) == true
    }

    public var usesActivitySources: Bool {
        ActivitySignal.Source.allCases.contains(where: reads)
    }

    public mutating func setReads(_ source: ActivitySignal.Source, _ isOn: Bool) {
        var sources = activitySources ?? []
        if isOn {
            sources.insert(source.rawValue)
        } else {
            sources.remove(source.rawValue)
        }
        activitySources = sources
    }

    /// Cada carpeta antigua de un repo a la vista, con la ruta actual a la que pertenece.
    public var previousFolders: [String: String] {
        repositories.filter(isVisible).reduce(into: [:]) { folders, repository in
            for path in repository.previousPaths ?? [] {
                folders[path] = repository.path
            }
        }
    }

    public var billingOrDefault: Billing { billing ?? Billing() }

    public mutating func updateBilling(_ change: (inout Billing) -> Void) {
        var updated = billingOrDefault
        change(&updated)
        billing = updated
    }

    public var includedPaths: [String] {
        repositories.filter(isVisible).map(\.path)
    }

    /// Referencias cuyas horas no deben verse: repos excluidos y todo lo de un proyecto oculto.
    public var excludedReferences: Set<String> {
        Set(repositories.filter { !isVisible($0) }.map(\.path) + projects.filter { $0.isHidden == true }.map(\.key))
    }

    public var keys: [String] {
        projects.filter { $0.isHidden != true }.map(\.key)
            + repositories.filter { $0.isIncluded && project(of: $0) == nil }.map(\.path)
    }

    public var hiddenKeys: [String] {
        projects.filter { $0.isHidden == true }.map(\.key)
            + repositories.filter { !$0.isIncluded && project(of: $0) == nil }.map(\.path)
    }

    public func project(withKey key: String) -> Project? {
        projects.first { $0.key == key }
    }

    public func repository(at path: String) -> Repository? {
        repositories.first { $0.path == path }
    }

    /// Referencias que pertenecen a una fila: ella misma y, si es un proyecto, sus repos.
    public func references(of key: String) -> Set<String> {
        let members = project(withKey: key).map { repositories(in: $0).map(\.path) } ?? []
        return Set(members + [key])
    }

    public mutating func rename(_ key: String, to name: String) {
        if let index = projects.firstIndex(where: { $0.key == key }) {
            projects[index].name = name
        } else {
            updateRepository(key) { $0.customName = name.isEmpty ? nil : name }
        }
    }

    public mutating func setHidden(_ isHidden: Bool, key: String) {
        if let index = projects.firstIndex(where: { $0.key == key }) {
            projects[index].isHidden = isHidden
            return
        }
        // Un repo quitado que conserva horas se vuelve a registrar para poder ocultarlo.
        if isHidden, !key.hasPrefix("project:") {
            add(paths: [key])
        }
        updateRepository(key) { $0.isIncluded = !isHidden }
    }

    /// Olvida la fila y sus repos. Las carpetas y Git no se tocan.
    public mutating func delete(_ key: String) {
        let owned = references(of: key)
        dismiss(repositories.map(\.path).filter(owned.contains))
        repositories.removeAll { owned.contains($0.path) }
        projects.removeAll { $0.key == key }
        for reference in owned {
            billing?.rows[reference] = nil
        }
    }

    public mutating func add(paths: [String]) {
        dismissedPaths?.removeAll(where: paths.contains)
        for path in paths where !repositories.contains(where: { $0.path == path }) {
            repositories.append(Repository(path: path))
        }
    }

    public mutating func removeRepository(_ path: String) {
        // Quitado a propósito: aunque siga dentro de una raíz, no es una novedad.
        dismiss([path])
        repositories.removeAll { $0.path == path }
    }

    public mutating func updateRepository(_ path: String, _ change: (inout Repository) -> Void) {
        guard let index = repositories.firstIndex(where: { $0.path == path }) else { return }
        change(&repositories[index])
    }

    @discardableResult
    public mutating func addProject(named name: String) -> Project {
        let project = Project(id: UUID(), name: name)
        projects.append(project)
        return project
    }

    public mutating func removeProject(_ id: UUID) {
        for project in projects where project.id == id {
            billing?.rows[project.key] = nil
        }
        projects.removeAll { $0.id == id }
        for index in repositories.indices where repositories[index].projectID == id {
            repositories[index].projectID = nil
        }
    }

    public func repositories(in project: Project) -> [Repository] {
        repositories.filter { $0.projectID == project.id }
    }

    /// Repo que se queda las horas apuntadas directamente a un proyecto que se elimina.
    public func heir(of project: Project) -> String? {
        let members = repositories(in: project)
        return (members.first(where: \.isIncluded) ?? members.first)?.path
    }

    /// Las horas guardan la ruta del repo, así que agrupar o desagrupar no las reescribe.
    public func key(for reference: String) -> String {
        guard let repository = repositories.first(where: { $0.path == reference }),
            let owner = project(of: repository)
        else { return reference }
        return owner.key
    }

    public func name(of key: String) -> String {
        if let project = projects.first(where: { $0.key == key }) {
            let name = project.name.trimmingCharacters(in: .whitespaces)
            return name.isEmpty ? "Proyecto sin nombre" : name
        }
        if key.hasPrefix("project:") {
            return "Proyecto eliminado"
        }
        let custom = repositories.first { $0.path == key }?.customName?.trimmingCharacters(in: .whitespaces)
        if let custom, !custom.isEmpty {
            return custom
        }
        return defaultName(of: key)
    }

    public func defaultName(of path: String) -> String {
        let url = URL(fileURLWithPath: path)
        let name = url.lastPathComponent
        let isRepeated = repositories.filter { URL(fileURLWithPath: $0.path).lastPathComponent == name }.count > 1
        guard isRepeated || Self.genericNames.contains(name.lowercased()) else { return name }
        return "\(url.deletingLastPathComponent().lastPathComponent)/\(name)"
    }

    private func isVisible(_ repository: Repository) -> Bool {
        repository.isIncluded && project(of: repository)?.isHidden != true
    }

    private func project(of repository: Repository) -> Project? {
        projects.first { $0.id == repository.projectID }
    }
}
