import Foundation
import Observation
import WorklogCore
import WorklogGit
import WorklogSources

/// Lo que otra parte de la app pide mostrar en la ventana de horas.
enum DraftRequest: Equatable {
    case entry(String)
    case newEntry
    case meetings
    case project(String)
}

/// Qué pasó al parar el cronómetro, para poder decirlo.
enum TimerNotice: Equatable {
    case saved(id: String, project: String, duration: TimeInterval)
    case tooShort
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
    var request: DraftRequest?
    var reportPreset: ReportPreset?

    private var commits: [Commit] = []
    private var sessions: [WorkSession] = []
    private(set) var signals: [ActivitySignal] = []
    private var discovered: [String] = []
    private let calendarReader = CalendarReader()
    private(set) var calendarPermission = CalendarReader.permission
    private(set) var calendars: [CalendarInfo] = []
    private var events: [CalendarEvent] = []
    /// `make demo`: reuniones inventadas en lugar del calendario del Mac.
    let usesExampleCalendar = ProcessInfo.processInfo.environment["WORKLOG_DEMO_CALENDAR"] != nil
    private var book = EntryBook()
    private let store: EntryStore
    private let settingsStore: SettingsStore
    private let timerStore: TimerStore
    private let ticker = TimerTicker()
    private var latestLoad = 0

    // Si no se pudo leer un archivo, guardar encima destruiría lo que contiene.
    var canEdit: Bool { loadingError == nil }

    init(files: WorklogFiles = .resolve()) {
        store = EntryStore(url: files.entries)
        settingsStore = SettingsStore(url: files.settings)
        timerStore = TimerStore(url: files.timer)

        var failures: [String] = []

        do {
            if let saved = try settingsStore.load() {
                settings = saved
            } else {
                settings = Self.settingsFromDefaults()
            }
        } catch {
            settings = WorkSettings(hasCompletedSetup: true)
            failures.append(
                "No se pudieron leer tus ajustes en \(settingsStore.url.path): \(error.localizedDescription)")
        }

        do {
            book = try store.load()
        } catch {
            failures.append(
                "No se pudieron leer tus horas guardadas en \(store.url.path): \(error.localizedDescription)")
        }

        do {
            timer = try timerStore.load()
        } catch {
            failures.append("No se pudo leer el cronómetro en \(timerStore.url.path): \(error.localizedDescription)")
        }

        loadingError = failures.isEmpty ? nil : failures.joined(separator: "\n")
        rebuildDraft()
        ticker.restart(isRunning: timer != nil)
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
        timer?.elapsed(at: ticker.now)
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

        guard timer.isWorthSaving(endingAt: end) else {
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
        ticker.restart(isRunning: timer != nil)
        return true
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
        let worked = meetings
        draft = DraftBuilder.draft(sessions: sessions, stored: book.entries, settings: settings, events: worked)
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
        let needsReading =
            updated.includedPaths != settings.includedPaths || updated.activitySources != settings.activitySources
            || updated.previousFolders != settings.previousFolders || updated.rootFolders != settings.rootFolders
        let calendarsChanged = updated.calendarIDs != settings.calendarIDs
        settings = updated
        savingError = nil
        if calendarsChanged {
            readCalendar()
        }
        estimate()
        if needsReading {
            Task { await reload() }
        }
        return true
    }

    func removeProject(_ project: Project) {
        // Las horas apuntadas al proyecto pasan a uno de sus repos para no quedar sueltas.
        if let heir = settings.heir(of: project) {
            guard change({ $0.reassign(from: project.key, to: heir) }) else { return }
            if var running = timer, running.project == project.key {
                running.project = heir
                guard setTimer(running) else { return }
            }
        }
        update { $0.removeProject(project.id) }
    }

    func delete(_ key: String) {
        let references = settings.references(of: key)
        // «Borrar con sus horas» incluye las que se estaban midiendo.
        if let timer, timer.belongs(to: key, in: settings) {
            guard setTimer(nil) else { return }
        }
        guard change({ $0.discard(references: references) }) else { return }
        update { $0.delete(key) }
    }

    func reload() async {
        latestLoad += 1
        let load = latestLoad
        let current = settings
        isLoading = true

        let (result, found, inRoots) = await Task.detached {
            let (result, found) = Self.read(current)
            let scanner = RepositoryScanner()
            let inRoots = (current.rootFolders ?? []).flatMap {
                scanner.repositories(in: URL(fileURLWithPath: $0))
            }
            return (result, found, inRoots)
        }.value

        // Una lectura anterior que termine tarde no debe pisar a la más reciente.
        guard load == latestLoad else { return }

        commits = result.commits
        signals = found
        discovered = inRoots
        readCalendar()
        errors = result.errors
        authors = Author.ranked(in: commits)
        estimate()
        lastReadAt = .now
        isLoading = false
    }

    private nonisolated static func read(_ settings: WorkSettings) -> (RepositoryRead, [ActivitySignal]) {
        let reader = GitRepositoryReader()
        let result = reader.read(settings.includedPaths)
        var signals = ActivityCollector().signals(for: settings)
        if settings.reads(.reflog) {
            // Un repo ilegible ya sale en los errores de la lectura de commits.
            signals += settings.includedPaths.flatMap {
                (try? reader.activity(at: URL(fileURLWithPath: $0))) ?? []
            }
        }
        return (result, signals)
    }

    /// Repos aparecidos en las carpetas raíz que esperan una respuesta.
    var newRepositories: [String] {
        var seen: Set<String> = []
        return settings.unreviewed(discovered).filter { seen.insert($0).inserted }
    }

    func recentMarks(from source: ActivitySignal.Source) -> Int {
        let since = Date.now.addingTimeInterval(-30 * 24 * 3600)
        return signals.filter { $0.source == source && $0.date >= since }.count
    }

    /// Reuniones de los calendarios elegidos que pueden ser trabajo.
    var meetings: [CalendarEvent] {
        CalendarRules.worked(events, calendars: chosenCalendars, until: .now)
    }

    private var chosenCalendars: Set<String> {
        usesExampleCalendar ? [ExampleMeetings.calendarID] : settings.calendarIDs ?? []
    }

    var hasCalendar: Bool {
        usesExampleCalendar || (calendarPermission == .granted && !chosenCalendars.isEmpty)
    }

    func connectCalendar() async {
        await CalendarReader.requestAccess()
        calendarReader.reset()
        readCalendar()
        rebuildDraft()
    }

    private func readCalendar() {
        if usesExampleCalendar {
            let names = settings.keys.map { settings.name(of: $0) }
            events = ExampleMeetings.events(naming: names, now: .now)
            return
        }
        calendarPermission = CalendarReader.permission
        guard calendarPermission == .granted else {
            calendars = []
            events = []
            return
        }
        calendars = calendarReader.calendars()
        events = calendarReader.events(in: settings.calendarIDs ?? [], days: 90)
    }

    func name(of key: String) -> String {
        settings.name(of: key)
    }

    private func estimate() {
        // Los repos recién excluidos siguen en memoria hasta que termina la siguiente lectura.
        sessions = SessionEstimator.sessions(from: commits, signals: signals, for: settings)
        rebuildDraft()
    }
}
