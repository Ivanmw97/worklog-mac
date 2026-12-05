import Foundation
import WorklogCore
import WorklogGit
import WorklogSources

@main
struct WorklogCLI {
    static func main() {
        var emails: [String] = []
        var paths: [String] = []
        var since: Date?
        var settings = EstimationSettings()
        var listsCommits = false
        var measuresAccuracy = false
        var compares = false
        var aliases: [String: String] = [:]

        var arguments = CommandLine.arguments.dropFirst().makeIterator()
        while let argument = arguments.next() {
            switch argument {
            case "--email":
                guard let value = arguments.next() else { fail("Falta el valor de --email") }
                emails.append(value)
            case "--since":
                guard let value = arguments.next(), let date = day(value) else {
                    fail("--since espera una fecha AAAA-MM-DD")
                }
                since = date
            case "--gap":
                settings.maximumGap = minutes(arguments.next(), for: argument)
            case "--lead":
                settings.leadTime = minutes(arguments.next(), for: argument)
            case "--commits":
                listsCommits = true
            case "--accuracy":
                measuresAccuracy = true
            case "--compare":
                compares = true
            case "--alias":
                let parts = arguments.next()?.split(separator: "=", maxSplits: 1).map { expanded(String($0)) } ?? []
                guard parts.count == 2 else { fail("--alias espera carpeta-antigua=repo") }
                aliases[parts[0]] = parts[1]
            default:
                guard !argument.hasPrefix("--") else { fail("Opción desconocida: \(argument)") }
                paths.append(argument)
            }
        }

        if measuresAccuracy {
            // Usa los repos y márgenes guardados: con otros no se compararía con lo que se corrigió.
            guard CommandLine.arguments.count == 2 else { fail("--accuracy no admite más opciones ni repos") }
            do {
                try printAccuracy(from: WorklogFiles.resolve())
            } catch {
                fail(error.localizedDescription)
            }
            return
        }

        if compares {
            guard CommandLine.arguments.count == 2 + aliases.count * 2 else {
                fail("--compare solo admite --alias")
            }
            do {
                try printComparison(from: WorklogFiles.resolve(), aliases: aliases)
            } catch {
                fail(error.localizedDescription)
            }
            return
        }

        guard aliases.isEmpty else { fail("--alias solo se usa con --compare") }

        guard !paths.isEmpty else {
            fail(
                """
                Uso: worklog-cli [--email correo]... [--since AAAA-MM-DD]
                                 [--gap minutos] [--lead minutos] [--commits] repo...
                     worklog-cli --accuracy | --compare [--alias antigua=repo]...
                """)
        }

        do {
            let reader = GitRepositoryReader()
            let all = try paths.flatMap { try reader.commits(at: URL(fileURLWithPath: $0)) }

            if emails.isEmpty {
                printAuthors(all)
                return
            }

            let mine = CommitSelection.authored(by: emails, in: all)
            let unique = CommitSelection.deduplicated(mine)

            if listsCommits {
                // Se filtra aquí porque `git log --since` usa la fecha de commit, que cambia al hacer rebase.
                printCommits(unique.filter { commit in since.map { commit.authorDate >= $0 } ?? true })
            } else {
                let sessions = SessionEstimator.sessions(from: unique, settings: settings) {
                    repositoryName($0)
                }
                // El filtro va después de calcular para no recortar la sesión que cruza la fecha.
                printSessions(sessions.filter { session in since.map { session.start >= $0 } ?? true })
            }

            print("Copias descartadas en todo el historial: \(mine.count - unique.count)")
        } catch {
            fail(error.localizedDescription)
        }
    }

    private static func printAccuracy(from files: WorklogFiles) throws {
        guard let settings = try SettingsStore(url: files.settings).load() else {
            fail("Todavía no hay ajustes guardados")
        }
        let book = try EntryStore(url: files.entries).load()
        let read = GitRepositoryReader().read(settings.includedPaths)
        for error in read.errors {
            FileHandle.standardError.write(Data((error + "\n").utf8))
        }

        let accuracy = EstimationAccuracy.measure(
            sessions: SessionEstimator.sessions(from: read.commits, for: settings),
            stored: book.entries,
            settings: settings
        )

        print("Entradas corregidas: \(accuracy.corrected.count)")
        print("Dadas por buenas: \(accuracy.confirmed.count)")
        print("Sin emparejar: \(accuracy.unmatched)")

        guard let error = accuracy.meanAbsoluteError, let bias = accuracy.bias else { return }
        print("Error medio por entrada: \(hours(error))")
        print("Sesgo (estimado menos real): \(signedHours(bias))")

        let date = formatter("yyyy-MM-dd")
        print("\nPor semana (estimado, real, diferencia)")
        for week in accuracy.weeks(calendar: .current) {
            let totals = "\(hours(week.estimated))  \(hours(week.actual))  \(signedHours(week.difference))"
            print("    \(date.string(from: week.start))  \(totals)")
        }
    }

    private static func expanded(_ path: String) -> String {
        URL(fileURLWithPath: (path as NSString).expandingTildeInPath).standardizedFileURL.path
    }

    private static func printComparison(from files: WorklogFiles, aliases: [String: String]) throws {
        guard let settings = try SettingsStore(url: files.settings).load() else {
            fail("Todavía no hay ajustes guardados")
        }
        let paths = settings.includedPaths
        let reader = GitRepositoryReader()
        let read = reader.read(paths)
        for error in read.errors {
            FileHandle.standardError.write(Data((error + "\n").utf8))
        }
        let commits = CommitSelection.deduplicated(CommitSelection.authored(by: settings.emails, in: read.commits))

        for repository in aliases.values where !paths.contains(repository) {
            fail("No es un repo incluido: \(repository)")
        }
        // Un repo movido o renombrado deja su historial en la ruta antigua.
        let searched = paths + aliases.keys
        let external =
            EditorHistoryReader().signals(in: searched) + AssistantSessionReader().signals(in: searched)
        let signals =
            paths.flatMap { (try? reader.activity(at: URL(fileURLWithPath: $0))) ?? [] }
            + external.map {
                ActivitySignal(source: $0.source, date: $0.date, repository: aliases[$0.repository] ?? $0.repository)
            }

        print("Marcas usadas además de \(commits.count) commits")
        for source in ActivitySignal.Source.allCases {
            print("    \(source.rawValue)  \(signals.filter { $0.source == source }.count)")
        }

        let current = SessionEstimator.totals(of: SessionEstimator.sessions(from: read.commits, for: settings))
        let fusion = FusionEstimator.totals(
            of: FusionEstimator.spans(commits: commits, signals: signals) { settings.key(for: $0) })

        print("\nPor proyecto (actual, fusión)")
        for key in Set(current.keys).union(fusion.keys).sorted(by: { settings.name(of: $0) < settings.name(of: $1) }) {
            print("    \(settings.name(of: key))  \(hours(current[key] ?? 0))  \(hours(fusion[key] ?? 0))")
        }
        let totals = [current, fusion].map { hours($0.values.reduce(0, +)) }
        print("Total  \(totals[0])  \(totals[1])")
    }

    private static func signedHours(_ duration: TimeInterval) -> String {
        (duration < 0 ? "-" : "+") + hours(abs(duration))
    }

    private static func printAuthors(_ commits: [Commit]) {
        let counts = Dictionary(grouping: commits, by: { $0.authorEmail.lowercased() })
            .mapValues(\.count)
        for (email, count) in counts.sorted(by: { $0.value > $1.value }) {
            print("\(count)\t\(email)")
        }
    }

    private static func printCommits(_ commits: [Commit]) {
        let timestamp = formatter("yyyy-MM-dd HH:mm")

        for commit in commits {
            print(
                "\(timestamp.string(from: commit.authorDate))  \(repositoryName(commit))  +\(commit.insertions) -\(commit.deletions)  \(commit.subject)"
            )
        }

        print("\nCommits mostrados: \(commits.count)")
    }

    private static func printSessions(_ sessions: [WorkSession]) {
        let date = formatter("yyyy-MM-dd")
        let time = formatter("HH:mm")

        for session in sessions {
            print(
                "\(date.string(from: session.start))  \(time.string(from: session.start))-\(time.string(from: session.end))  \(hours(session.duration))"
            )
            for block in session.blocks {
                print("    \(block.project)  \(hours(block.duration))")
                for commit in block.commits {
                    print("      - \(commit.subject)")
                }
            }
        }

        let totals = SessionEstimator.totals(of: sessions)
        print("\nHoras estimadas por proyecto")
        for (project, duration) in totals.sorted(by: { $0.value > $1.value }) {
            print("    \(project)  \(hours(duration))")
        }
        print("Total estimado: \(hours(totals.values.reduce(0, +)))")
    }

    private static func repositoryName(_ commit: Commit) -> String {
        URL(fileURLWithPath: commit.repository).lastPathComponent
    }

    private static func hours(_ duration: TimeInterval) -> String {
        let total = Int((duration / 60).rounded())
        return "\(total / 60) h \(total % 60) min"
    }

    private static func formatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = format
        return formatter
    }

    private static func minutes(_ value: String?, for option: String) -> TimeInterval {
        guard let value, let number = Int(value), number >= 0 else {
            fail("\(option) espera un número de minutos")
        }
        return TimeInterval(number * 60)
    }

    private static func day(_ value: String) -> Date? {
        let parser = formatter("yyyy-MM-dd")
        parser.isLenient = false
        return parser.date(from: value)
    }

    private static func fail(_ message: String) -> Never {
        FileHandle.standardError.write(Data((message + "\n").utf8))
        exit(1)
    }
}
