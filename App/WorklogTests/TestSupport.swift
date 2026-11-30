import Foundation
import WorklogCore

@testable import Worklog

/// Una carpeta de datos desechable, con ajustes sin repos para que no se lea ninguno.
@MainActor
struct Sandbox {
    let files = WorklogFiles(
        directory: URL.temporaryDirectory.appending(path: "worklog-\(UUID().uuidString)")
    )

    init(settings: WorkSettings = WorkSettings(hasCompletedSetup: true)) throws {
        try SettingsStore(url: files.settings).save(settings)
    }

    func makeModel() -> AppModel {
        AppModel(files: files)
    }

    func savedSettings() throws -> WorkSettings? {
        try SettingsStore(url: files.settings).load()
    }

    func savedEntries() throws -> [StoredEntry] {
        try EntryStore(url: files.entries).load().entries
    }
}

let sampleStart = Date(timeIntervalSince1970: 1_767_225_600)
