import Foundation
import WorklogCore

extension GitRepositoryReader {
    // Los commits ya cuentan por sí mismos y traer cambios ajenos no es trabajo.
    private static let ignoredActions = ["clone", "fetch", "pull", "commit:", "commit (initial)", "commit (merge)"]

    /// Operaciones locales de `HEAD`: cambios de rama, rebases, resets o enmiendas.
    public func activity(at repository: URL) throws -> [ActivitySignal] {
        let path = repository.path
        // Sin HEAD no hay reflog que leer.
        guard (try? run(["rev-parse", "--verify", "--quiet", "HEAD"], in: path)) != nil else { return [] }

        let output = try run(["reflog", "--date=unix", "--format=%gd%x09%gs", "HEAD", "--"], in: path)
        return output.split(separator: "\n").compactMap { line in
            let fields = line.split(separator: "\t", maxSplits: 1)
            guard fields.count == 2,
                !Self.ignoredActions.contains(where: { fields[1].hasPrefix($0) }),
                let open = fields[0].lastIndex(of: "{"),
                let seconds = TimeInterval(fields[0][fields[0].index(after: open)...].dropLast())
            else { return nil }

            return ActivitySignal(source: .reflog, date: Date(timeIntervalSince1970: seconds), repository: path)
        }
    }
}
