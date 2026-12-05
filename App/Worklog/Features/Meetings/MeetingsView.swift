import SwiftUI
import WorklogCore

struct MeetingsView: View {
    private static let questionsShown = 5

    let model: AppModel

    @State private var chosenWeek: Date?
    @State private var isChoosingCalendars = false
    /// Respuestas sobre los ejemplos: sirven para probar y no se guardan.
    @State private var exampleAnswers: [String: Meeting.Status] = [:]

    var body: some View {
        let all = meetings
        let week = week(of: all)
        let shown = all.filter { week.contains($0.start) }

        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header(week)
                connection
                figures(shown, questions: questions(all).count)
                legend(shown)
                WeekCalendar(model: model, days: days(of: week, showing: shown), meetings: shown, open: open) {
                    actions(for: $0)
                }
                if shown.isEmpty {
                    Text("No hay reuniones terminadas en esta semana.")
                        .foregroundStyle(.secondary)
                }
                questionList(all)
            }
            .padding(20)
            .frame(maxWidth: 860, alignment: .topLeading)
            .frame(maxWidth: .infinity)
        }
        .sheet(isPresented: $isChoosingCalendars) {
            VStack(alignment: .trailing) {
                Form { CalendarSection(model: model) }
                    .formStyle(.grouped)
                Button("Listo") { isChoosingCalendars = false }
                    .keyboardShortcut(.defaultAction)
                    .padding()
            }
            .frame(width: 460, height: 420)
        }
    }

    private func header(_ week: DateInterval) -> some View {
        HStack {
            Text("Reuniones")
                .font(.title.bold())
            Spacer()
            Button("Semana anterior", systemImage: "chevron.left") { move(week, by: -1) }
                .labelStyle(.iconOnly)
            Text("\(shortDate(week.start)) – \(shortDate(week.end.addingTimeInterval(-1)))")
                .monospacedDigit()
            Button("Semana siguiente", systemImage: "chevron.right") { move(week, by: 1) }
                .labelStyle(.iconOnly)
                .disabled(week.end > .now)
        }
    }

    private func shortDate(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated))
    }

    @ViewBuilder
    private var connection: some View {
        HStack {
            if model.usesExampleCalendar {
                Text("Demo con reuniones inventadas.")
            } else if model.hasCalendar {
                Text("De los calendarios que marcaste.")
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Elegir calendarios…") { isChoosingCalendars = true }
            } else {
                Text("Ejemplo con reuniones inventadas: puedes probar, nada se guarda.")
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Button("Conectar mi calendario…") { isChoosingCalendars = true }
                    .buttonStyle(.borderedProminent)
            }
        }
    }

    private func figures(_ shown: [Meeting], questions: Int) -> some View {
        let counted = shown.filter { $0.status.projectKey != nil }
        return HStack(spacing: 12) {
            figure("Suman a tus horas esta semana", counted.reduce(0) { $0 + $1.duration }.hoursText, .secondary)
            figure("Por responder", "\(questions)", questions == 0 ? .secondary : .orange)
        }
    }

    private func figure(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.callout)
            Text(value)
                .font(.title.weight(.semibold))
                .monospacedDigit()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
    }

    private func legend(_ shown: [Meeting]) -> some View {
        let keys = Set(shown.compactMap(\.status.projectKey)).sorted()
        return HStack(spacing: 14) {
            ForEach(keys, id: \.self) { key in
                Label {
                    Text(model.name(of: key))
                } icon: {
                    Circle()
                        .fill(model.color(of: key))
                        .frame(width: 9, height: 9)
                }
            }
            Label {
                Text("Sin proyecto")
            } icon: {
                RoundedRectangle(cornerRadius: 2)
                    .strokeBorder(Color.orange, style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
                    .frame(width: 10, height: 10)
            }
        }
        .font(.callout)
        .lineLimit(1)
    }

    @ViewBuilder
    private func questionList(_ all: [Meeting]) -> some View {
        let pending = questions(all)
        if pending.isEmpty {
            Label("Todo respondido", systemImage: "checkmark.circle")
                .foregroundStyle(.green)
        } else {
            Text("¿De qué proyecto son?")
                .font(.headline)
            ForEach(pending.prefix(Self.questionsShown), id: \.meeting.id) { question in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(question.meeting.event.title)
                        Text(question.count == 1 ? "1 vez" : "\(question.count) veces")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    Menu("Elegir proyecto") {
                        projectButtons(for: question.meeting)
                    }
                    .fixedSize()
                    Button("No es trabajo") { answer(question.meeting, .ignored) }
                }
                .disabled(!model.canEdit)
                Divider()
            }
        }
    }

    @ViewBuilder
    private func actions(for meeting: Meeting) -> some View {
        if meeting.entryID != nil {
            Button("Ajustar horas") { open(meeting) }
        }
        Menu("Es del proyecto") {
            projectButtons(for: meeting)
        }
        Button("No es trabajo") { answer(meeting, .ignored) }
    }

    private func projectButtons(for meeting: Meeting) -> some View {
        ForEach(model.settings.keys, id: \.self) { key in
            Button(model.name(of: key)) { answer(meeting, .project(key)) }
        }
    }

    private func answer(_ meeting: Meeting, _ status: Meeting.Status) {
        guard model.hasCalendar else {
            exampleAnswers[CalendarRules.normalized(meeting.event.title)] = status
            return
        }
        model.update { settings in
            if case .project(let key) = status {
                settings.assignEvents(titled: meeting.event.title, to: key)
            } else {
                settings.ignoreEvents(titled: meeting.event.title)
            }
        }
    }

    private func open(_ meeting: Meeting) {
        if let id = meeting.entryID {
            model.request = .entry(id)
        }
    }

    private var meetings: [Meeting] {
        guard model.hasCalendar else {
            let names = model.settings.keys.map { model.name(of: $0) }
            return ExampleMeetings.events(naming: names, now: .now).map { event in
                let known = CalendarRules.project(for: event.title, remembered: [:], settings: model.settings)
                let status =
                    exampleAnswers[CalendarRules.normalized(event.title)]
                    ?? known.map { Meeting.Status.project($0) } ?? .unanswered
                return Meeting(event: event, start: event.start, end: event.end, status: status, entryID: nil)
            }
        }
        return model.meetings.map(meeting)
    }

    /// Mandan las horas ya guardadas; si no hay, lo que se respondió o se deduce del título.
    private func meeting(_ event: CalendarEvent) -> Meeting {
        if let entry = model.draft.entries.first(where: { $0.commitKeys.contains(event.key) }) {
            return Meeting(
                event: event, start: entry.start, end: entry.end, status: .project(entry.project), entryID: entry.id)
        }
        let ignored =
            model.settings.ignoresEvents(titled: event.title)
            || model.draft.hidden.contains { $0.commitKeys.contains(event.key) }
        let known = CalendarRules.project(
            for: event.title, remembered: model.settings.calendarAnswers ?? [:], settings: model.settings)
        let status: Meeting.Status = ignored ? .ignored : known.map { Meeting.Status.project($0) } ?? .unanswered
        return Meeting(event: event, start: event.start, end: event.end, status: status, entryID: nil)
    }

    private func questions(_ all: [Meeting]) -> [(meeting: Meeting, count: Int)] {
        Dictionary(grouping: all.filter { $0.status == .unanswered }) { CalendarRules.normalized($0.event.title) }
            .values
            .compactMap { group in group.max { $0.start < $1.start }.map { (meeting: $0, count: group.count) } }
            .sorted { $0.meeting.start > $1.meeting.start }
    }

    private func week(of all: [Meeting]) -> DateInterval {
        // Sin elegir, la semana de la última reunión: un lunes por la mañana la actual estaría vacía.
        let date = chosenWeek ?? all.map(\.start).max() ?? .now
        return Calendar.current.dateInterval(of: .weekOfYear, for: date) ?? DateInterval(start: date, duration: 0)
    }

    private func move(_ week: DateInterval, by weeks: Int) {
        chosenWeek = Calendar.current.date(byAdding: .weekOfYear, value: weeks, to: week.start)
    }

    /// De lunes a viernes, y el fin de semana solo si tiene algo.
    private func days(of week: DateInterval, showing shown: [Meeting]) -> [Date] {
        (0..<7)
            .compactMap { Calendar.current.date(byAdding: .day, value: $0, to: week.start) }
            .filter { day in
                !Calendar.current.isDateInWeekend(day)
                    || shown.contains { Calendar.current.isDate($0.start, inSameDayAs: day) }
            }
    }
}
