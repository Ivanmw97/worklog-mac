import Foundation

public enum ReportCSV {
    public static func text(
        for report: WorkReport,
        projectName: String,
        language: ReportLanguage,
        calendar: Calendar
    ) -> String {
        let strings = language.strings
        // Excel en idiomas con coma decimal espera punto y coma como separador.
        let usesComma = language != .english
        let separator = usesComma ? ";" : ","
        let hasAmounts = report.subtotal != nil

        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US_POSIX")
        day.calendar = calendar
        day.timeZone = calendar.timeZone
        day.dateFormat = "yyyy-MM-dd"

        var header = [strings.date, strings.project, strings.description, "Commits", strings.hours]
        if hasAmounts {
            header.append(strings.amount)
        }

        let rows = report.lines.map { line in
            let activity = line.activity.isEmpty ? strings.work : language.activityName(line.activity)
            var row = [
                line.date.map { day.string(from: $0) } ?? "",
                projectName,
                line.note.isEmpty ? activity : "\(activity): \(line.note)",
                line.commits.joined(separator: " | "),
                number(Decimal(line.minutes) / 60, usesComma: usesComma),
            ]
            if let amount = line.amount {
                row.append(number(amount, usesComma: usesComma))
            }
            return row
        }

        // La marca inicial hace que Excel lea bien las tildes.
        return "\u{FEFF}"
            + ([header] + rows)
            .map { $0.map(escaped).joined(separator: separator) }
            .joined(separator: "\r\n") + "\r\n"
    }

    private static func number(_ value: Decimal, usesComma: Bool) -> String {
        let text = value.formatted(
            .number.precision(.fractionLength(2)).grouping(.never).locale(Locale(identifier: "en_US_POSIX"))
        )
        return usesComma ? text.replacingOccurrences(of: ".", with: ",") : text
    }

    private static func escaped(_ field: String) -> String {
        // Una hoja de cálculo ejecutaría como fórmula un mensaje de commit que empiece así.
        let isFormula = field.first.map { "=+-@\t\r".contains($0) } ?? false
        let safe = isFormula ? "'" + field : field
        return "\"" + safe.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
