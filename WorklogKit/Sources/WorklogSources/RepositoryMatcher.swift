import Foundation

struct RepositoryMatcher {
    let repositories: [String]

    /// El repo más profundo que contiene la ruta; lo de fuera de los repos incluidos se descarta.
    func repository(containing path: String) -> String? {
        repositories
            .filter { path == $0 || path.hasPrefix($0 + "/") }
            .max { $0.count < $1.count }
    }
}
