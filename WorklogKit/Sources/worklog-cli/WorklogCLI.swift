import Foundation
import WorklogCore
import WorklogGit

@main
struct WorklogCLI {
    static func main() {
        var emails: [String] = []
        var paths: [String] = []
        var since: Date?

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
            default:
                paths.append(argument)
            }
        }

        guard !paths.isEmpty else {
            fail("Uso: worklog-cli [--email correo]... [--since AAAA-MM-DD] repo...")
        }

        do {
            let reader = GitRepositoryReader()
            let all = try paths.flatMap { try reader.commits(at: URL(fileURLWithPath: $0)) }

            if emails.isEmpty {
                printAuthors(all)
            } else {
                printCommits(all, emails: emails, since: since)
            }
        } catch {
            fail(error.localizedDescription)
        }
    }

    private static func printAuthors(_ commits: [Commit]) {
        let counts = Dictionary(grouping: commits, by: { $0.authorEmail.lowercased() })
            .mapValues(\.count)
        for (email, count) in counts.sorted(by: { $0.value > $1.value }) {
            print("\(count)\t\(email)")
        }
    }

    private static func printCommits(_ all: [Commit], emails: [String], since: Date?) {
        let mine = CommitSelection.authored(by: emails, in: all)
        let unique = CommitSelection.deduplicated(mine)
        // Se filtra aquí porque `git log --since` usa la fecha de commit, que cambia al hacer rebase.
        let visible = unique.filter { commit in since.map { commit.authorDate >= $0 } ?? true }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"

        for commit in visible {
            let repository = URL(fileURLWithPath: commit.repository).lastPathComponent
            print("\(formatter.string(from: commit.authorDate))  \(repository)  +\(commit.insertions) -\(commit.deletions)  \(commit.subject)")
        }

        print("\nCommits mostrados: \(visible.count)")
        print("Copias descartadas en todo el historial: \(mine.count - unique.count)")
    }

    private static func day(_ value: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.isLenient = false
        return formatter.date(from: value)
    }

    private static func fail(_ message: String) -> Never {
        FileHandle.standardError.write(Data((message + "\n").utf8))
        exit(1)
    }
}
