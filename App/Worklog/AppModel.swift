import Foundation
import Observation
import WorklogCore
import WorklogGit

struct Author: Identifiable {
    let email: String
    let commitCount: Int

    var id: String { email }
}

private struct ReadResult: Sendable {
    var commits: [Commit] = []
    var errors: [String] = []
}

@MainActor
@Observable
final class AppModel {
    private(set) var repositories: [String]
    private(set) var selectedEmails: Set<String>
    private(set) var draft = Draft()
    private(set) var loadingError: String?
    private(set) var savingError: String?
    private(set) var authors: [Author] = []
    private(set) var errors: [String] = []
    private(set) var isLoading = false

    private var commits: [Commit] = []
    private var sessions: [WorkSession] = []
    private var book = EntryBook()
    private let store = EntryStore(
        url: URL.applicationSupportDirectory.appending(path: "Worklog/entries.json")
    )
    private var latestLoad = 0

    private static let repositoriesKey = "repositories"
    private static let emailsKey = "emails"

    // Si no se pudo leer el archivo, guardar encima destruiría las correcciones.
    var canEdit: Bool { loadingError == nil }

    init() {
        repositories = UserDefaults.standard.stringArray(forKey: Self.repositoriesKey) ?? []
        selectedEmails = Set(UserDefaults.standard.stringArray(forKey: Self.emailsKey) ?? [])
        do {
            book = try store.load()
        } catch {
            loadingError = "No se pudieron leer tus horas guardadas en \(store.url.path): \(error.localizedDescription)"
        }
        rebuildDraft()
        Task { await reload() }
    }

    @discardableResult
    func save(_ entry: DraftEntry?, project: String, start: Date, end: Date, note: String) -> String? {
        var id: UUID?
        let saved = change { id = $0.save(entry, project: project, start: start, end: end, note: note) }
        return saved ? id?.uuidString : nil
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
        draft = DraftBuilder.draft(sessions: sessions, stored: book.entries)
    }

    func add(_ urls: [URL]) {
        for path in urls.map(\.standardizedFileURL.path) where !repositories.contains(path) {
            repositories.append(path)
        }
        saveRepositories()
    }

    func remove(_ path: String) {
        repositories.removeAll { $0 == path }
        saveRepositories()
    }

    func setEmail(_ email: String, selected: Bool) {
        if selected {
            selectedEmails.insert(email)
        } else {
            selectedEmails.remove(email)
        }
        UserDefaults.standard.set(selectedEmails.sorted(), forKey: Self.emailsKey)
        estimate()
    }

    func reload() async {
        latestLoad += 1
        let load = latestLoad
        let paths = repositories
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
        isLoading = false
    }

    func name(of path: String) -> String {
        let url = URL(fileURLWithPath: path)
        let name = url.lastPathComponent
        let isRepeated = repositories.filter { URL(fileURLWithPath: $0).lastPathComponent == name }.count > 1
        return isRepeated ? "\(url.deletingLastPathComponent().lastPathComponent)/\(name)" : name
    }

    private func saveRepositories() {
        UserDefaults.standard.set(repositories, forKey: Self.repositoriesKey)
        Task { await reload() }
    }

    private func estimate() {
        let mine = CommitSelection.authored(by: Array(selectedEmails), in: commits)
        sessions = SessionEstimator.sessions(from: CommitSelection.deduplicated(mine), project: \.repository)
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
