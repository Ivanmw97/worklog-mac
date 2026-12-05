import SwiftUI
import WorklogCore

struct Meeting: Identifiable {
    enum Status: Equatable {
        case project(String)
        case unanswered
        case ignored

        var projectKey: String? {
            if case .project(let key) = self { return key }
            return nil
        }
    }

    let event: CalendarEvent
    /// Los de las horas guardadas, si se ajustaron.
    let start: Date
    let end: Date
    let status: Status
    let entryID: String?

    var id: String { event.key }
    var duration: TimeInterval { end.timeIntervalSince(start) }
}

/// Las reuniones de una semana en columnas, una por día.
struct WeekCalendar<Actions: View>: View {
    private var hourHeight: CGFloat { 44 }
    private var minimumHeight: CGFloat { 22 }

    let model: AppModel
    let days: [Date]
    let meetings: [Meeting]
    let open: (Meeting) -> Void
    @ViewBuilder let actions: (Meeting) -> Actions

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            VStack(spacing: 6) {
                Text(" ")
                    .font(.callout)
                ZStack(alignment: .topTrailing) {
                    ForEach(Array(stride(from: firstHour, to: lastHour, by: 2)), id: \.self) { hour in
                        Text("\(hour):00")
                            .offset(y: CGFloat(hour - firstHour) * hourHeight)
                    }
                }
                .frame(width: 40, height: height, alignment: .topTrailing)
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            ForEach(days, id: \.self) { day in
                column(day)
            }
        }
    }

    private func column(_ day: Date) -> some View {
        let ofDay = meetings.filter { Calendar.current.isDate($0.start, inSameDayAs: day) }
        let lanes = lanes(of: ofDay)
        let laneCount = (lanes.values.max() ?? 0) + 1

        return VStack(spacing: 6) {
            Text(day.formatted(.dateTime.weekday(.abbreviated).day()))
                .font(.callout)
                .foregroundStyle(.secondary)
            GeometryReader { geometry in
                let width = geometry.size.width / CGFloat(laneCount)
                ZStack(alignment: .topLeading) {
                    ForEach(ofDay) { meeting in
                        block(meeting)
                            .frame(width: max(width - 2, 0), height: blockHeight(meeting))
                            .offset(x: width * CGFloat(lanes[meeting.id] ?? 0) + 1, y: top(of: meeting.start))
                    }
                }
            }
            .frame(height: height)
            .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
        }
        .frame(maxWidth: .infinity)
    }

    private func block(_ meeting: Meeting) -> some View {
        Button {
            open(meeting)
        } label: {
            Text(meeting.event.title)
                .font(.caption)
                .strikethrough(meeting.status == .ignored)
                .foregroundStyle(meeting.status == .ignored ? .secondary : .primary)
                .padding(.horizontal, 5)
                .padding(.vertical, 3)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(fill(meeting), in: RoundedRectangle(cornerRadius: 6))
                .overlay {
                    if meeting.status == .unanswered {
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(Color.orange, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    }
                }
                .clipped()
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("\(meeting.event.title) · \(meeting.start.timeText) – \(meeting.end.timeText)")
        .accessibilityLabel("\(meeting.event.title), \(statusName(meeting)), \(meeting.duration.hoursText)")
        .contextMenu { actions(meeting) }
    }

    private func fill(_ meeting: Meeting) -> Color {
        guard let key = meeting.status.projectKey else { return .clear }
        return model.color(of: key).opacity(0.35)
    }

    private func statusName(_ meeting: Meeting) -> String {
        switch meeting.status {
        case .project(let key): model.name(of: key)
        case .unanswered: "sin proyecto"
        case .ignored: "no cuenta"
        }
    }

    private var firstHour: Int {
        min(meetings.map { Calendar.current.component(.hour, from: $0.start) }.min() ?? 9, 9)
    }

    private var lastHour: Int {
        let latest = meetings.map { Calendar.current.component(.hour, from: $0.end) + 1 }.max() ?? 18
        return min(max(latest, 18), 24)
    }

    private var height: CGFloat { CGFloat(lastHour - firstHour) * hourHeight }

    private func top(of date: Date) -> CGFloat {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        let hours = CGFloat(parts.hour ?? 0) + CGFloat(parts.minute ?? 0) / 60
        return (hours - CGFloat(firstHour)) * hourHeight
    }

    private func blockHeight(_ meeting: Meeting) -> CGFloat {
        let wanted = max(CGFloat(meeting.duration / 3600) * hourHeight - 2, minimumHeight)
        return min(wanted, max(height - top(of: meeting.start), minimumHeight))
    }

    /// Las reuniones que coinciden se ponen una al lado de otra.
    private func lanes(of meetings: [Meeting]) -> [String: Int] {
        var ends: [Date] = []
        var lanes: [String: Int] = [:]
        for meeting in meetings.sorted(by: { $0.start < $1.start }) {
            if let free = ends.firstIndex(where: { $0 <= meeting.start }) {
                ends[free] = meeting.end
                lanes[meeting.id] = free
            } else {
                lanes[meeting.id] = ends.count
                ends.append(meeting.end)
            }
        }
        return lanes
    }
}
