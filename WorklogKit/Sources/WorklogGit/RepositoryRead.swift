import Foundation
import WorklogCore

public struct RepositoryRead: Sendable {
    public var commits: [Commit] = []
    public var errors: [String] = []
}

extension GitRepositoryReader {
    /// Un repo que falla no impide leer los demás.
    public func read(_ paths: [String]) -> RepositoryRead {
        paths.reduce(into: RepositoryRead()) { result, path in
            do {
                result.commits += try commits(at: URL(fileURLWithPath: path))
            } catch {
                result.errors.append(error.localizedDescription)
            }
        }
    }
}
