import Foundation
import Observation
import WorklogCore
import WorklogGit

struct Author: Identifiable {
    let email: String
    let commitCount: Int

    var id: String { email }
}

/// Lo que otra parte de la app pide mostrar en la ventana de horas.
enum DraftRequest: Equatable {
    case entry(String)
    case newEntry
    case project(String)
}

/// Qué pasó al parar el cronómetro, para poder decirlo.
enum TimerNotice: Equatable {
    case saved(id: String, project: String, duration: TimeInterval)
    case tooShort
}

private struct ReadResult: Sendable {
    var commits: [Commit] = []
    var errors: [String] = []
}

@MainActor
@Observable
final class AppModel {
    private(set) var settings: WorkSettings
    private(set) var draft = Draft()
    private(set) var loadingError: String?
    private(set) var savingError: String?
    private(set) var authors: [Author] = []
    private(set) var errors: [String] = []
    private(set) var isLoading = false
    private(set) var lastReadAt: Date?
    private(set) var timer: RunningTimer?
    private(set) var timerNotice: TimerNotice?
    // La barra de menús no refresca por sí sola el tiempo transcurrido.
    private(set) var clock = Date()
    var request: DraftRequest?
    var reportPreset: ReportPreset?

    private var commits: [Commit] = []
    private var sessions: [WorkSession] = []
    private var book = EntryBook()
    private let store = EntryStore(
        url: URL.applicationSupportDirectory.appending(path: "Worklog/entries.json")
    )
    private let settingsStore = SettingsStore(
        url: URL.applicationSupportDirectory.appending(path: "Worklog/settings.json")
    )
    private let timerStore = TimerStore(
        url: URL.applicationSupportDirectory.appending(path: "Worklog/timer.json")
    )
    private var latestLoad = 0
    private var ticking: Task<Void, Never>?
    private static let minimumTimedDuration: TimeInterval = 60

    // Si no se pudo leer un archivo, guardar encima destruiría lo que contiene.
    var canEdit: Bool { loadingError == nil }

    init() {
        var failures: [String] = []

        do {
            if let saved = try settingsStore.load() {
                settings = saved
            } else {
                settings = Self.settingsFromDefaults()
            }
        } catch {
            settings = WorkSettings(hasCompletedSetup: true)
            failures.append("No se pudieron leer tus ajustes en \(settingsStore.url.path): \(error.localizedDescription)")
        }

        do {
            book = try store.load()
        } catch {
            failures.append("No se pudieron leer tus horas guardadas en \(store.url.path): \(error.localizedDescription)")
        }

        do {
            timer = try timerStore.load()
        } catch {
            failures.append("No se pudo leer el cronómetro en \(timerStore.url.path): \(error.localizedDescription)")
        }

        loadingError = failures.isEmpty ? nil : failures.joined(separator: "\n")
        rebuildDraft()
        tick()
        Task { await reload() }
    }

    // La primera versión guardaba los repos y emails en UserDefaults.
    private static func settingsFromDefaults() -> WorkSettings {
        let paths = UserDefaults.standard.stringArray(forKey: "repositories") ?? []
        return WorkSettings(
            repositoryPaths: paths,
            emails: UserDefaults.standard.stringArray(forKey: "emails") ?? [],
            hasCompletedSetup: !paths.isEmpty
        )
    }

    var activities: [String] {
        let common = ReportLanguage.commonActivities
        return common + book.usedActivities.subtracting(common).sorted()
    }

    @discardableResult
    func save(
        _ entry: DraftEntry?,
        project: String,
        start: Date,
        end: Date,
        activity: String,
        note: String
    ) -> String? {
        var id: UUID?
        let saved = change {
            id = $0.save(entry, project: project, start: start, end: end, activity: activity, note: note)
        }
        return saved ? id?.uuidString : nil
    }

    var elapsed: TimeInterval? {
        timer.map { max(clock.timeIntervalSince($0.start), 0) }
    }

    func startTimer(project: String, activity: String, note: String) {
        guard timer == nil, !project.isEmpty else { return }
        if setTimer(RunningTimer(project: project, activity: activity, note: note)) {
            timerNotice = nil
        }
    }

    @discardableResult
    func stopTimer() -> TimerNotice? {
        guard let timer else { return nil }
        let end = Date()
        let duration = end.timeIntervalSince(timer.start)

        guard duration >= Self.minimumTimedDuration else {
            guard setTimer(nil) else { return nil }
            timerNotice = .tooShort
            return timerNotice
        }
        guard change({ $0.record(timer, end: end) }), setTimer(nil) else { return nil }
        timerNotice = .saved(id: timer.id.uuidString, project: timer.project, duration: duration)
        // Los commits hechos mientras corría deben aparecer ya dentro de estas horas.
        Task { await reload() }
        return timerNotice
    }

    func discardTimer() {
        if setTimer(nil) {
            timerNotice = nil
        }
    }

    @discardableResult
    private func setTimer(_ newTimer: RunningTimer?) -> Bool {
        guard canEdit else { return false }
        do {
            try timerStore.save(newTimer)
        } catch {
            savingError = "No se pudo guardar el cronómetro: \(error.localizedDescription)"
            return false
        }
        timer = newTimer
        savingError = nil
        tick()
        return true
    }

    private func tick() {
        ticking?.cancel()
        clock = .now
        guard timer != nil else { return }
        ticking = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                self?.clock = .now
            }
        }
    }

    /// Crea un proyecto sin repos, para trabajo que no deja commits.
    func createProject(named name: String, rate: Decimal? = nil) -> String? {
        var key: String?
        let saved = update { settings in
            let project = settings.addProject(named: name)
            if let rate {
                settings.updateBilling { $0.update(project.key) { $0.rate = rate } }
            }
            key = project.key
        }
        return saved ? key : nil
    }

    func hide(_ entry: DraftEntry) {
        change { $0.hide(entry) }
    }

    func restore(_ entry: DraftEntry) {
        guard let id = entry.storedID else { return }
        change { $0.restore(id) }
    }

    func revertToEstimate(_ entry: DraftEntry) {
        guard let id = entry.storedID else { return }
        change { $0.revertToEstimate(id) }
    }

    @discardableResult
    private func change(_ apply: (inout EntryBook) -> Void) -> Bool {
        guard canEdit else { return false }
        var updated = book
        apply(&updated)
        do {
            try store.save(updated)
        } catch {
            savingError = "No se pudo guardar: \(error.localizedDescription)"
            return false
        }
        book = updated
        savingError = nil
        rebuildDraft()
        return true
    }

    private func rebuildDraft() {
        draft = DraftBuilder.draft(sessions: sessions, stored: book.entries, settings: settings)
    }

    @discardableResult
    func update(_ apply: (inout WorkSettings) -> Void) -> Bool {
        guard canEdit else { return false }
        var updated = settings
        apply(&updated)
        guard updated != settings else { return true }
        do {
            try settingsStore.save(updated)
        } catch {
            savingError = "No se pudo guardar: \(error.localizedDescription)"
            return false
        }
        let needsReading = updated.includedPaths != settings.includedPaths
        settings = updated
        savingError = nil
        estimate()
        if needsReading {
            Task { await reload() }
        }
        return true
    }

    func removeProject(_ project: Project) {
        let members = settings.repositories(in: project)
        // Las horas apuntadas al proyecto pasan a uno de sus repos para no quedar sueltas.
        if let heir = members.first(where: \.isIncluded) ?? members.first {
            guard change({ $0.reassign(from: project.key, to: heir.path) }) else { return }
            if var running = timer, running.project == project.key {
                running.project = heir.path
                guard setTimer(running) else { return }
            }
        }
        update { $0.removeProject(project.id) }
    }

    func delete(_ key: String) {
        let references = settings.references(of: key)
        // «Borrar con sus horas» incluye las que se estaban midiendo.
        if let timer, references.contains(timer.project) || timer.project == key {
            guard setTimer(nil) else { return }
        }
        guard change({ $0.discard(references: references) }) else { return }
        update { $0.delete(key) }
    }

    func reload() async {
        latestLoad += 1
        let load = latestLoad
        let paths = settings.includedPaths
        isLoading = true

        let result = await Task.detached { Self.read(paths) }.value

        // Una lectura anterior que termine tarde no debe pisar a la más reciente.
        guard load == latestLoad else { return }

        commits = result.commits
        errors = result.errors
        authors = Dictionary(grouping: commits, by: { $0.authorEmail.lowercased() })
            .map { Author(email: $0.key, commitCount: $0.value.count) }
            .sorted { ($1.commitCount, $0.email) < ($0.commitCount, $1.email) }
        estimate()
        lastReadAt = .now
        isLoading = false
    }

    func name(of key: String) -> String {
        settings.name(of: key)
    }

    private func estimate() {
        let current = settings
        // Los repos recién excluidos siguen en memoria hasta que termina la siguiente lectura.
        let included = Set(current.includedPaths)
        let mine = CommitSelection.authored(by: current.emails, in: commits.filter { included.contains($0.repository) })
        sessions = SessionEstimator.sessions(
            from: CommitSelection.deduplicated(mine),
            settings: current.estimation
        ) { current.key(for: $0.repository) }
        rebuildDraft()
    }

    private nonisolated static func read(_ paths: [String]) -> ReadResult {
        let reader = GitRepositoryReader()
        return paths.reduce(into: ReadResult()) { result, path in
            do {
                result.commits += try reader.commits(at: URL(fileURLWithPath: path))
            } catch {
                result.errors.append(error.localizedDescription)
            }
        }
    }
}
