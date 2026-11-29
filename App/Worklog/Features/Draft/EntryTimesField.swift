import SwiftUI
import WorklogCore

/// Inicio, fin y duraciones habituales.
struct EntryTimesField: View {
    private static let quickDurations: [(label: String, seconds: TimeInterval)] = [
        ("30 min", 1800), ("1 h", 3600), ("2 h", 7200), ("4 h", 14400),
    ]

    @Binding var start: Date
    @Binding var end: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            DatePicker("Inicio", selection: $start)
            DatePicker("Fin", selection: $end)

            HStack(spacing: 6) {
                ForEach(Self.quickDurations, id: \.label) { option in
                    ChipButton(title: option.label, isSelected: end.timeIntervalSince(start) == option.seconds) {
                        end = start.addingTimeInterval(option.seconds)
                    }
                }
            }

            if end > start {
                Text("Duración: \(end.timeIntervalSince(start).hoursText)")
                    .foregroundStyle(.secondary)
            } else {
                Text("El fin debe ser posterior al inicio.")
                    .foregroundStyle(.red)
            }
        }
    }
}
