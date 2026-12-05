import SwiftUI
import WorklogCore

/// En qué se basan unas horas propuestas y cómo se han calculado.
struct EstimateBasis: View {
    let model: AppModel
    let entry: DraftEntry

    @State private var isExplaining = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.isFromCalendar ? "Basada en un evento de tu calendario" : "Basada en \(parts)")
                .foregroundStyle(.secondary)
            DisclosureGroup("¿Cómo se calcula?", isExpanded: $isExplaining) {
                Text(explanation)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var parts: String {
        let commits = "commits: \(entry.commits.count)"
        return entry.markCount == 0 ? commits : "\(commits) · marcas de actividad: \(entry.markCount)"
    }

    private var explanation: String {
        if entry.isFromCalendar {
            return
                "Dura lo que el evento y tiene prioridad sobre lo estimado en ese rato. Es una propuesta: corrígela si no encaja."
        }
        let rule =
            model.settings.usesActivitySources
            ? "Las marcas separadas por 15 minutos o menos forman un rato de trabajo. Si de un rato solo hay commits, se cuentan 30 minutos antes."
            : "Los commits cercanos forman una sesión y se cuenta un margen antes del primero. Puedes cambiar ambos en Ajustes › Estimación."
        return "\(rule) Es una propuesta: corrígela si no encaja y no volverá a cambiar."
    }
}
