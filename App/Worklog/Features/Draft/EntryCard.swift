import SwiftUI
import WorklogCore

struct EntryCard: View {
    let model: AppModel
    let entry: DraftEntry
    let isSelected: Bool
    let isJustSaved: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(model.color(of: entry.project))
                    .frame(width: 4)

                VStack(alignment: .trailing, spacing: 3) {
                    Text(entry.start.timeText)
                    Text(entry.end.timeText)
                        .foregroundStyle(.secondary)
                }
                .font(.callout)
                .monospacedDigit()
                .fixedSize()

                VStack(alignment: .leading, spacing: 4) {
                    Text(model.name(of: entry.project))
                        .fontWeight(.semibold)
                        .lineLimit(1)
                    Text(detail)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    // En filas estrechas las etiquetas bajan a una columna en vez de recortarse.
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6) { badges }
                        VStack(alignment: .leading, spacing: 4) { badges }
                    }
                }

                Spacer(minLength: 8)

                Text(entry.duration.hoursText)
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .fixedSize()
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .background(isSelected ? Color.accentColor.opacity(0.14) : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var badges: some View {
        if isJustSaved {
            badge("Recién guardado", color: .green)
        }
        if !entry.warnings.isEmpty {
            badge("Revisar", color: .orange)
        }
        badge(originTitle, color: entry.origin == .estimated ? .gray : .blue)
        if !entry.activity.isEmpty {
            badge(entry.activity, color: .gray)
        }
    }

    private var originTitle: String {
        if entry.isTimed { return "Cronómetro" }
        if entry.origin == .estimated { return entry.isFromCalendar ? "Calendario" : "Estimada" }
        return entry.origin == .manual ? "A mano" : "Revisada"
    }

    private var detail: String {
        if !entry.note.isEmpty { return entry.note.replacingOccurrences(of: "\n", with: " ") }
        guard let first = entry.commits.first else {
            return entry.markCount > 0 ? "Actividad sin commits" : "Sin descripción"
        }
        return entry.commits.count == 1 ? first.subject : "Commits: \(entry.commits.count) · \(first.subject)"
    }

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .fixedSize()
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.18), in: RoundedRectangle(cornerRadius: 5))
    }
}
