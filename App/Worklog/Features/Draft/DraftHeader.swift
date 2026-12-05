import SwiftUI
import WorklogCore

struct DraftMonthHeader: View {
    let month: Date
    let months: [Date]
    let move: @MainActor (Date?) -> Void
    let days: [Date]
    @Binding var day: Date?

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

            Spacer()

            Picker("Día", selection: $day) {
                Text("Todo el mes").tag(Date?.none)
                ForEach(days, id: \.self) { date in
                    Text(date.dayTitle).tag(Date?.some(date))
                }
            }
            .fixedSize()
            .help("Ver solo un día. Aparecen los días con horas o reuniones por responder.")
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
    let reveal: @MainActor (String) -> Void

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        // En ventanas estrechas los botones bajan de línea en vez de recortarse.
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .bottom) {
                totals
                Spacer()
                actions
            }
            VStack(alignment: .leading, spacing: 8) {
                totals
                HStack { actions }
            }
        }
    }

    @ViewBuilder
    private var actions: some View {
        TimerButton(model: model, reveal: reveal)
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

    private var totals: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entries.totalDuration.hoursText)
                .font(.system(size: 30, weight: .bold))
                .monospacedDigit()
            Text("Sin revisar (estimadas): \(entries.filter { $0.origin == .estimated }.totalDuration.hoursText)")
                .foregroundStyle(.secondary)
        }
    }
}
