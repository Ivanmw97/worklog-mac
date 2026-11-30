import Foundation
import WorklogCore

public struct GitRepositoryReader: Sendable {
    private let executable: URL

    public init(executable: URL = URL(fileURLWithPath: "/usr/bin/git")) {
        self.executable = executable
    }

    public func commits(at repository: URL) throws -> [Commit] {
        // Sin normalizar: los ajustes buscan cada commit por esta ruta y macOS puede quitarle «/private».
        let path = repository.path
        _ = try run(["rev-parse", "--git-dir"], in: path)

        var arguments = [
            "log", "--branches", "--remotes",
            "--no-merges", "--numstat",
            "--no-color", "--no-show-signature", "--no-notes",
            "--encoding=UTF-8",
            "--format=\(GitLogParser.format)",
        ]
        // Un repo sin commits no tiene HEAD y pasarlo haría fallar el log.
        if (try? run(["rev-parse", "--verify", "--quiet", "HEAD"], in: path)) != nil {
            arguments.append("HEAD")
        }
        arguments.append("--")

        return try GitLogParser.parse(run(arguments, in: path), repository: path)
    }

    private func run(_ arguments: [String], in path: String) throws -> String {
        // stderr va a un archivo para que un pipe lleno no bloquee la lectura de stdout.
        let errorFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("worklog-git-\(UUID().uuidString).log")
        _ = FileManager.default.createFile(atPath: errorFile.path, contents: nil)
        defer { try? FileManager.default.removeItem(at: errorFile) }

        let errorHandle = try FileHandle(forWritingTo: errorFile)
        defer { try? errorHandle.close() }

        let output = Pipe()
        let process = Process()
        process.executableURL = executable
        process.arguments = ["-C", path] + arguments
        process.standardOutput = output
        process.standardError = errorHandle

        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let message = (try? String(contentsOf: errorFile, encoding: .utf8)) ?? ""
            throw GitError.commandFailed(
                repository: path,
                message: message.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }

        return String(decoding: data, as: UTF8.self)
    }
}
