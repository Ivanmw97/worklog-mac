import SwiftUI
import WorklogCore

struct MenuView: View {
    private static let barHeight: CGFloat = 44

    let model: AppModel

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if model.settings.hasCompletedSetup {
                TimerCard(model: model, review: { open(.entry($0)) }, isCompact: true)
                summaryAndDetail
                Divider()
                actions
            } else {
                Text("Falta elegir tus repos y tus emails.")
                Button("Empezar", action: openDraft)
                    .buttonStyle(.borderedProminent)
                Divider()
            }

            bottomBar
        }
        .padding(14)
        .frame(width: 340)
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
            figure("Esta semana", summary.duration, alignment: .trailing)
        }

        if summary.duration > 0 {
            bars(for: summary.days)
            projects(summary.totals)
        } else {
            Text("Esta semana todavía no hay horas.")
                .foregroundStyle(.secondary)
            latestEntry
        }

        notices(estimated: summary.estimated)
    }

    private func figure(
        _ title: String,
        _ duration: TimeInterval,
        alignment: HorizontalAlignment = .leading
    ) -> some View {
        VStack(alignment: alignment, spacing: 2) {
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
                    chevron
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
    private func notices(estimated: TimeInterval) -> some View {
        let week = Calendar.current.dateInterval(of: .weekOfYear, for: .now)
        let unreviewed = model.draft.entries.last {
            $0.origin == .estimated && week?.contains($0.start) == true
        }
        let warned = model.draft.entries.filter { !$0.warnings.isEmpty }

        if (estimated > 0 && unreviewed != nil) || !warned.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                if estimated > 0, let unreviewed {
                    notice("\(estimated.hoursText) estimadas sin revisar", entry: unreviewed.id)
                        .help("Estimación de tus commits de esta semana. Abre la más reciente.")
                }
                if let latest = warned.last {
                    notice(
                        warned.count == 1 ? "1 entrada con avisos" : "\(warned.count) entradas con avisos",
                        entry: latest.id
                    )
                    .help("Commits muy seguidos u horas que coinciden. Abre la más reciente.")
                }
            }
        }
    }

    private func notice(_ title: String, entry id: String) -> some View {
        MenuRow(perform: { open(.entry(id)) }) {
            Image(systemName: "exclamationmark.circle")
                .foregroundStyle(.orange)
            Text(title)
                .lineLimit(1)
            Spacer()
            chevron
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    private var actions: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                MenuRow(isFilled: true, perform: { open(.newEntry) }) {
                    Label("Añadir horas", systemImage: "plus.circle")
                }
                .disabled(!model.canEdit)
                .help("Añadir horas sin commits")

                MenuRow(isFilled: true, perform: openReport) {
                    Label("Informe PDF", systemImage: "doc.richtext")
                }
                .help("Crear informe o proforma en PDF")
            }

            MenuRow(isFilled: true, perform: openDraft) {
                Label("Revisar mis horas", systemImage: "list.bullet.rectangle")
            }
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 4) {
            if model.settings.hasCompletedSetup {
                tool("Buscar commits nuevos", "arrow.clockwise") {
                    Task { await model.reload() }
                }
                .disabled(model.isLoading)
                Text(readStatus)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            tool("Ajustes", "gearshape", perform: openSettings)
            tool("Salir de Worklog", "power") { NSApp.terminate(nil) }
        }
    }

    private func tool(_ title: String, _ icon: String, perform: @escaping @MainActor () -> Void) -> some View {
        Button(action: perform) {
            Image(systemName: icon)
                .frame(width: 30, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .help(title)
        .accessibilityLabel(title)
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

/// Fila que ocupa todo el ancho y se resalta al pasar el ratón; rellena, hace de botón centrado.
private struct MenuRow<Content: View>: View {
    private let isFilled: Bool
    private let perform: @MainActor () -> Void
    private let label: Content

    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled

    init(
        isFilled: Bool = false,
        perform: @escaping @MainActor () -> Void,
        @ViewBuilder label: () -> Content
    ) {
        self.isFilled = isFilled
        self.perform = perform
        self.label = label()
    }

    var body: some View {
        Button(action: perform) {
            HStack(spacing: 8) { label }
                .padding(.horizontal, 6)
                .padding(.vertical, isFilled ? 8 : 5)
                .frame(maxWidth: .infinity, alignment: isFilled ? .center : .leading)
                .background(
                    Color.primary.opacity(backgroundOpacity),
                    in: RoundedRectangle(cornerRadius: isFilled ? 8 : 6)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.5)
        .onHover { isHovered = $0 }
    }

    private var backgroundOpacity: Double {
        let base = isFilled ? 0.08 : 0
        return isHovered && isEnabled ? base + 0.08 : base
    }
}
