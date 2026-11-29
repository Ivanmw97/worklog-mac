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
    private(set) var sessions: [WorkSession] = []
    private(set) var authors: [Author] = []
    private(set) var errors: [String] = []
    private(set) var isLoading = false

    private var commits: [Commit] = []
    private var latestLoad = 0

    private static let repositoriesKey = "repositories"
    private static let emailsKey = "emails"

    init() {
        repositories = UserDefaults.standard.stringArray(forKey: Self.repositoriesKey) ?? []
        selectedEmails = Set(UserDefaults.standard.stringArray(forKey: Self.emailsKey) ?? [])
        Task { await reload() }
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
