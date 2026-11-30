import SwiftUI
import WorklogCore

/// Por qué conviene revisar una entrada.
struct EntryWarnings: View {
    let model: AppModel
    let entry: DraftEntry

    @ViewBuilder
    var body: some View {
        if entry.warnings.contains(.commitBurst) {
            warning(
                "La sesión empieza con 3 commits en menos de 2 minutos, así que quizá empezaste antes. Ajusta el inicio o dala por buena."
            )
        }
        ForEach(model.draft.entries.filter { entry.overlapping.contains($0.id) }) { other in
            VStack(alignment: .leading, spacing: 4) {
                warning(
                    "Coincide \(entry.sharedDuration(with: other).hoursText) con \(model.name(of: other.project)) (\(other.start.timeText) – \(other.end.timeText)). Ese rato cuenta dos veces."
                )
                Button("Ver la otra entrada") {
                    model.request = .entry(other.id)
                }
                .buttonStyle(.link)
            }
        }
    }

    private func warning(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.circle")
            .foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true)
    }
}
