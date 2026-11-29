import SwiftUI
import WorklogCore

struct MenuView: View {
    private static let barHeight: CGFloat = 44

    let model: AppModel

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if model.settings.hasCompletedSetup {
                TimerCard(model: model) { open(.entry($0)) }
                reportButton
                summaryAndDetail
            } else {
                Text("Falta elegir tus repos y tus emails.")
                Button("Empezar", action: openDraft)
                    .buttonStyle(.borderedProminent)
            }

            Divider()
            actions
        }
        .padding(14)
        .frame(width: 340)
    }

    private var reportButton: some View {
        Button(action: openReport) {
            Label("Crear informe o proforma en PDF", systemImage: "doc.richtext")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
    }

    @ViewBuilder
    private var summaryAndDetail: some View {
        let summary = WeekSummary(entries: model.draft.entries, containing: .now, calendar: .current)
        let today = model.draft.entries.starting(in: .day, of: .now).totalDuration

        if let error = model.loadingError ?? model.savingError ?? model.errors.first {
            Label(error, systemImage: "exclamationmark.triangle")
                .font(.callout)
                .foregroundStyle(.red)
                .lineLimit(3)
        }

        HStack(alignment: .top) {
            figure("Hoy", today)
            Spacer()
            figure("Esta semana", summary.duration)
        }

        if summary.duration > 0 {
            Text(summary.estimated > 0
                ? "De la semana, \(summary.estimated.hoursText) son una estimación de tus commits que aún no has revisado."
                : "Todas las horas de la semana están revisadas o añadidas por ti.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            bars(for: summary.days)
            projects(summary.totals)
        } else {
            Text("Esta semana todavía no hay horas.")
                .foregroundStyle(.secondary)
            latestEntry
        }

        pending
    }

    private func figure(_ title: String, _ duration: TimeInterval) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .foregroundStyle(.secondary)
            Text(duration.hoursText)
                .font(.system(size: 24, weight: .bold))
                .monospacedDigit()
        }
    }

    private func bars(for days: [WeekSummary.Day]) -> some View {
        let longest = max(days.map(\.duration).max() ?? 0, 1)

        return HStack(alignment: .bottom, spacing: 8) {
            ForEach(days, id: \.date) { day in
                let isToday = Calendar.current.isDateInToday(day.date)

                VStack(spacing: 3) {
                    Text(shortHours(day.duration))
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(day.duration > 0 ? Color.accentColor : Color.secondary.opacity(0.25))
                        .frame(height: max(Self.barHeight * CGFloat(day.duration / longest), 3))
                    Text(day.date.formatted(.dateTime.weekday(.abbreviated)))
                        .font(.caption2)
                        .fontWeight(isToday ? .bold : .regular)
                        .foregroundStyle(isToday ? Color.primary : Color.secondary)
                }
                .frame(maxWidth: .infinity)
                .help("\(day.date.formatted(.dateTime.weekday(.wide).day())): \(day.duration.hoursText)")
            }
        }
        .frame(height: Self.barHeight + 36, alignment: .bottom)
    }

    private func shortHours(_ duration: TimeInterval) -> String {
        guard duration > 0 else { return " " }
        return "\((duration / 3600).formatted(.number.precision(.fractionLength(0 ... 1)))) h"
    }

    private func projects(_ totals: [String: TimeInterval]) -> some View {
        let sorted = totals.sorted { ($1.value, $0.key) < ($0.value, $1.key) }

        return VStack(alignment: .leading, spacing: 2) {
            ForEach(sorted, id: \.key) { total in
                MenuRow(perform: { open(.project(total.key)) }) {
                    Circle()
                        .fill(model.color(of: total.key))
                        .frame(width: 8, height: 8)
                    Text(model.name(of: total.key))
                        .lineLimit(1)
                    Spacer()
                    Text(total.value.hoursText)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                .help("Ver las horas de este proyecto")
            }
        }
    }

    @ViewBuilder
    private var latestEntry: some View {
        if let latest = model.draft.entries.last {
            MenuRow(perform: { open(.entry(latest.id)) }) {
                Image(systemName: "clock.arrow.circlepath")
                VStack(alignment: .leading) {
                    Text("Lo último: \(model.name(of: latest.project))")
                        .lineLimit(1)
                    Text("\(latest.start.formatted(.dateTime.weekday(.wide).day().month())) · \(latest.duration.hoursText)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
    }

    @ViewBuilder
    private var pending: some View {
        let warned = model.draft.entries.filter { !$0.warnings.isEmpty }

        if let latest = warned.last {
            MenuRow(perform: { open(.entry(latest.id)) }) {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(.orange)
                VStack(alignment: .leading) {
                    Text("Entradas con avisos: \(warned.count)")
                    Text("Commits muy seguidos u horas que coinciden. Abre la más reciente.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }
        }
    }

    private var actions: some View {
        VStack(alignment: .leading, spacing: 2) {
            if model.settings.hasCompletedSetup {
                MenuRow(perform: { open(.newEntry) }) {
                    action("Añadir horas sin commits…", "plus.circle")
                }
                .disabled(!model.canEdit)

                MenuRow(perform: openDraft) {
                    action("Ver y revisar mis horas", "list.bullet.rectangle")
                }

                MenuRow(perform: { Task { await model.reload() } }) {
                    action("Buscar commits nuevos", "arrow.clockwise")
                    Text(readStatus)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .disabled(model.isLoading)
            }

            MenuRow(perform: openSettings) {
                action("Ajustes", "gearshape")
            }

            MenuRow(perform: { NSApp.terminate(nil) }) {
                action("Salir de Worklog", "power")
            }
        }
    }

    @ViewBuilder
    private func action(_ title: String, _ icon: String) -> some View {
        Image(systemName: icon)
            .frame(width: 18)
        Text(title)
        Spacer()
    }

    private var readStatus: String {
        if model.isLoading { return "Leyendo…" }
        guard let date = model.lastReadAt else { return "" }
        return "Leído a las \(date.timeText)"
    }

    private func openReport() {
        model.reportPreset = ReportPreset(project: nil, month: .now)
        openWindow(id: ReportView.windowID)
        NSApp.activate()
    }

    private func openSettings() {
        openWindow(id: SettingsView.windowID)
        NSApp.activate()
    }

    private func open(_ request: DraftRequest) {
        model.request = request
        openDraft()
    }

    private func openDraft() {
        openWindow(id: DraftView.windowID)
        NSApp.activate()
    }
}

/// Fila que ocupa todo el ancho y se resalta al pasar el ratón.
private struct MenuRow<Content: View>: View {
    private let perform: @MainActor () -> Void
    private let label: Content

    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled

    init(perform: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Content) {
        self.perform = perform
        self.label = label()
    }

    var body: some View {
        Button(action: perform) {
            HStack(spacing: 8) { label }
                .padding(.horizontal, 6)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    Color.primary.opacity(isHovered && isEnabled ? 0.09 : 0),
                    in: RoundedRectangle(cornerRadius: 6)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.5)
        .onHover { isHovered = $0 }
    }
}
