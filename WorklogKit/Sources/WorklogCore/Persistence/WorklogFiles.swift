import Foundation

/// Dónde se guardan los datos de la app.
public struct WorklogFiles: Sendable {
    public let entries: URL
    public let settings: URL
    public let timer: URL

    public init(directory: URL) {
        entries = directory.appending(path: "entries.json")
        settings = directory.appending(path: "settings.json")
        timer = directory.appending(path: "timer.json")
    }

    public static var standard: WorklogFiles {
        WorklogFiles(directory: URL.applicationSupportDirectory.appending(path: "Worklog"))
    }

    public static let directoryVariable = "WORKLOG_DATA_DIR"

    // La demo y las pruebas usan otra carpeta para no tocar los datos reales.
    public static func resolve(environment: [String: String] = ProcessInfo.processInfo.environment) -> WorklogFiles {
        guard let path = environment[directoryVariable], !path.isEmpty else { return .standard }
        return WorklogFiles(directory: URL(filePath: path, directoryHint: .isDirectory))
    }
}
