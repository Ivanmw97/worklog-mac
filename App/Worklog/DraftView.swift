import SwiftUI
import WorklogCore

struct DraftView: View {
    static let windowID = "draft"

    let model: AppModel

    @State private var selectedMonth: Date?

    var body: some View {
        NavigationSplitView {
            SidebarView(model: model)
                .navigationSplitViewColumnWidth(min: 220, ideal: 260)
        } detail: {
            detail
                .toolbar {
                    Picker("Periodo", selection: $selectedMonth) {
                        Text("Todo el historial").tag(Date?.none)
                        ForEach(months, id: \.self) { month in
                            Text(month.formatted(.dateTime.month(.wide).year())).tag(Date?.some(month))
                        }
                    }

                    Button("Actualizar", systemImage: "arrow.clockwise") {
                        Task { await model.reload() }
                    }
                    .disabled(model.isLoading)
                }
        }
        .onChange(of: months) {
            if let selectedMonth, !months.contains(selectedMonth) {
                self.selectedMonth = nil
            }
        }
    }

    @ViewBuilder
    private var detail: some View {
        if model.isLoading && model.sessions.isEmpty {
            ProgressView("Leyendo repos…")
        } else if model.sessions.isEmpty {
            ContentUnavailableView(
                "Sin horas que mostrar",
                systemImage: "clock",
                description: Text("Añade un repo y marca tus emails.")
            )
        } else {
            List {
                Section("Total estimado: \(visibleSessions.totalDuration.hoursText)") {
                    ForEach(totals, id: \.path) { total in
                        LabeledContent(model.name(of: total.path), value: total.duration.hoursText)
                    }
                }

                ForEach(days, id: \.date) { day in
                    Section("\(day.date.formatted(date: .complete, time: .omitted)) · \(day.sessions.totalDuration.hoursText)") {
                        ForEach(day.sessions, id: \.start) { session in
                            SessionRow(model: model, session: session)
                        }
                    }
                }
            }
        }
    }

    private var months: [Date] {
        let starts = model.sessions.map {
            Calendar.current.dateInterval(of: .month, for: $0.start)?.start ?? $0.start
        }
        return Set(starts).sorted(by: >)
    }

    private var visibleSessions: [WorkSession] {
        guard let selectedMonth else { return model.sessions }
        return model.sessions.starting(in: .month, of: selectedMonth)
    }

    private var totals: [(path: String, duration: TimeInterval)] {
        SessionEstimator.totals(of: visibleSessions)
            .map { (path: $0.key, duration: $0.value) }
            .sorted { $0.duration > $1.duration }
    }

    private var days: [(date: Date, sessions: [WorkSession])] {
        Dictionary(grouping: visibleSessions) { Calendar.current.startOfDay(for: $0.start) }
            .map { (date: $0.key, sessions: $0.value) }
            .sorted { $0.date > $1.date }
    }
}

private struct SessionRow: View {
    let model: AppModel
    let session: WorkSession

    var body: some View {
        DisclosureGroup {
            ForEach(Array(session.blocks.enumerated()), id: \.offset) { _, block in
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(model.name(of: block.project)) · \(block.duration.hoursText)")
                        .font(.headline)
                    ForEach(block.commits) { commit in
                        Text(commit.subject)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
            }
        } label: {
            LabeledContent {
                Text(session.duration.hoursText)
                    .monospacedDigit()
            } label: {
                Text("\(time(session.start)) – \(time(session.end))")
                Text(summary)
            }
        }
    }

    private var summary: String {
        let names = Set(session.blocks.map { model.name(of: $0.project) }).sorted()
        let commitCount = session.blocks.reduce(0) { $0 + $1.commits.count }
        return "\(names.joined(separator: ", ")) · commits: \(commitCount)"
    }

    private func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }
}
