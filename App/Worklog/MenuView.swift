import SwiftUI
import WorklogCore

struct MenuView: View {
    private static let barHeight: CGFloat = 48

    let model: AppModel

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if model.settings.hasCompletedSetup {
                week
            } else {
                Text("Falta elegir tus repos y tus emails.")
                Button("Configurar", action: openDraft)
                    .buttonStyle(.borderedProminent)
            }

            Divider()

            HStack {
                Button("Abrir borrador", action: openDraft)
                Button("Actualizar", systemImage: "arrow.clockwise") {
                    Task { await model.reload() }
                }
                .labelStyle(.iconOnly)
                .disabled(model.isLoading)
                Button("Ajustes", systemImage: "gearshape") {
                    openWindow(id: SettingsView.windowID)
                    NSApp.activate()
                }
                .labelStyle(.iconOnly)
                Spacer()
                Button("Salir") {
                    NSApp.terminate(nil)
                }
            }
        }
        .padding()
        .frame(width: 320)
    }

    @ViewBuilder
    private var week: some View {
        let summary = WeekSummary(entries: model.draft.entries, containing: .now, calendar: .current)

        VStack(alignment: .leading, spacing: 2) {
            Text("Esta semana")
                .foregroundStyle(.secondary)
            Text(summary.duration.hoursText)
                .font(.system(size: 30, weight: .bold))
                .monospacedDigit()
            Text("Incluye estimaciones")
                .font(.caption)
                .foregroundStyle(.secondary)
        }

        bars(for: summary.days)

        ForEach(summary.totals.sorted { ($1.value, $0.key) < ($0.value, $1.key) }, id: \.key) { total in
            HStack {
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
        }

        let pending = model.draft.entries.filter { !$0.warnings.isEmpty }
        if let latest = pending.last {
            Button("Para revisar: \(pending.count)", systemImage: "exclamationmark.circle") {
                model.requestedEntryID = latest.id
                openDraft()
            }
            .foregroundStyle(.orange)
            .buttonStyle(.borderless)
        }
    }

    private func bars(for days: [WeekSummary.Day]) -> some View {
        let longest = max(days.map(\.duration).max() ?? 0, 1)

        return HStack(alignment: .bottom, spacing: 8) {
            ForEach(days, id: \.date) { day in
                VStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(day.duration > 0 ? Color.accentColor : Color.secondary.opacity(0.25))
                        .frame(height: max(Self.barHeight * CGFloat(day.duration / longest), 3))
                    Text(day.date.formatted(.dateTime.weekday(.narrow)))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .help(day.duration.hoursText)
            }
        }
        .frame(height: Self.barHeight + 18, alignment: .bottom)
    }

    private func openDraft() {
        openWindow(id: DraftView.windowID)
        NSApp.activate()
    }
}
