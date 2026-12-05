import Foundation
import WorklogCore

/// Marcas de las fuentes externas que la persona ha activado.
public struct ActivityCollector: Sendable {
    private let editor: EditorHistoryReader
    private let assistant: AssistantSessionReader

    public init(
        editor: EditorHistoryReader = EditorHistoryReader(),
        assistant: AssistantSessionReader = AssistantSessionReader()
    ) {
        self.editor = editor
        self.assistant = assistant
    }

    public func signals(for settings: WorkSettings) -> [ActivitySignal] {
        let current = settings.includedPaths
        let previous = settings.previousFolders
        // Una ruta antigua que vuelve a ser un repo incluido manda sobre el enlace.
        let searched = Array(Set(current).union(previous.keys))

        var signals: [ActivitySignal] = []
        if settings.reads(.editorSave) {
            signals += editor.signals(in: searched)
        }
        if settings.reads(.assistantPrompt) {
            signals += assistant.signals(in: searched)
        }
        return signals.map { signal in
            guard !current.contains(signal.repository), let repository = previous[signal.repository] else {
                return signal
            }
            return ActivitySignal(source: signal.source, date: signal.date, repository: repository)
        }
    }
}
