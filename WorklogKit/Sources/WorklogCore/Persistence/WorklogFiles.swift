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
}
