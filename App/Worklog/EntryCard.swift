import SwiftUI
import WorklogCore

struct EntryCard: View {
    let model: AppModel
    let entry: DraftEntry
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            HStack(spacing: 10) {
                Circle()
                    .fill(model.color(of: entry.project))
                    .frame(width: 8, height: 8)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(model.name(of: entry.project))
                            .fontWeight(.semibold)
                            .lineLimit(1)
                        if !entry.warnings.isEmpty {
                            badge("Revisar", color: .orange)
                        }
                        if entry.origin != .estimated {
                            badge(originTitle, color: .blue)
                        }
                        if !entry.activity.isEmpty {
                            badge(entry.activity, color: .gray)
                        }
                    }
                    Text("\(entry.start.timeText) – \(entry.end.timeText) · \(detail)")
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Text(entry.duration.hoursText)
                    .monospacedDigit()
                    .fixedSize()
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? Color.accentColor.opacity(0.1) : .clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(isSelected ? Color.accentColor : Color.secondary.opacity(0.25), lineWidth: isSelected ? 2 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var originTitle: String {
        if entry.isTimed { return "Cronómetro" }
        return entry.origin == .manual ? "A mano" : "Revisada"
    }

    private var detail: String {
        if !entry.note.isEmpty { return entry.note.replacingOccurrences(of: "\n", with: " ") }
        guard let first = entry.commits.first else { return "Sin descripción" }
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
