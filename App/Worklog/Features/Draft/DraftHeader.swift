import SwiftUI
import WorklogCore

struct DraftMonthHeader: View {
    let month: Date
    let months: [Date]
    let move: @MainActor (Date?) -> Void

    var body: some View {
        HStack {
            Button("Mes anterior", systemImage: "chevron.left") {
                move(months.last { $0 < month })
            }
            .disabled(!months.contains { $0 < month })

            Text(month.formatted(.dateTime.month(.wide).year()))
                .font(.title2.bold())

            Button("Mes siguiente", systemImage: "chevron.right") {
                move(months.first { $0 > month })
            }
            .disabled(!months.contains { $0 > month })
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
    }
}

/// Total de lo que se está viendo y las acciones sobre ello.
struct DraftSummary: View {
    let model: AppModel
    let entries: [DraftEntry]
    let project: String?
    let month: Date
    let add: @MainActor () -> Void

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        HStack(alignment: .bottom) {
            totals
            Spacer()
            Button("Informe…", systemImage: "doc.richtext") {
                model.reportPreset = ReportPreset(project: project, month: month)
                openWindow(id: ReportView.windowID)
            }
            .controlSize(.large)
            .help("Informe de horas o proforma en PDF, o CSV")
            Button("Añadir horas", systemImage: "plus") {
                add()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!model.canEdit)
            .help("Para investigación, reuniones o cualquier trabajo sin commits")
        }
    }

    private var totals: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entries.totalDuration.hoursText)
                .font(.system(size: 38, weight: .bold))
                .monospacedDigit()
            Text("Sin revisar (estimadas): \(entries.filter { $0.origin == .estimated }.totalDuration.hoursText)")
                .foregroundStyle(.secondary)
        }
    }
}
