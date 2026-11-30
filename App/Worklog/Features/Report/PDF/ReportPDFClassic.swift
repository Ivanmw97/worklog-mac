import AppKit
import WorklogCore

@MainActor
private enum Palette {
    static let ink = NSColor(srgbRed: 0x16 / 255, green: 0x16 / 255, blue: 0x1A / 255, alpha: 1)
    static let muted = NSColor(srgbRed: 0x5F / 255, green: 0x5F / 255, blue: 0x68 / 255, alpha: 1)
    static let hairline = NSColor(srgbRed: 0xDC / 255, green: 0xDC / 255, blue: 0xE2 / 255, alpha: 1)
}

extension ReportPDF {
    static func drawClassicHeader(of document: ReportDocument, with writer: PageWriter) {
        let strings = document.language.strings
        var logoHeight: CGFloat = 0

        if let path = document.visibleLogoPath, let logo = NSImage(contentsOfFile: path),
            logo.size.width > 0, logo.size.height > 0
        {
            let scale = min(140 / logo.size.width, 56 / logo.size.height, 1)
            let size = CGSize(width: logo.size.width * scale, height: logo.size.height * scale)
            logo.draw(
                in: CGRect(
                    x: PageWriter.right - size.width, y: PageWriter.margin, width: size.width, height: size.height),
                from: .zero,
                operation: .sourceOver,
                fraction: 1,
                respectFlipped: true,
                hints: nil
            )
            logoHeight = size.height
        }

        writer.row([Cell(classicText(document.title, size: 28, bold: true), x: 0, width: 340)])
        if document.isProforma {
            let accent = NSColor(document.style.color)
            // Con un color claro, el texto del aviso va en oscuro para que se lea sobre el blanco.
            let badge = classicText(
                strings.badge.uppercased(with: locale(document)),
                size: 8.5,
                bold: true,
                color: document.style.color.contrastWithWhite >= 4.5 ? accent : Palette.ink
            )
            let width = ceil(badge.size().width)
            writer.space(4)
            writer.box(x: 0, size: CGSize(width: width + 16, height: 18), stroke: accent.cgColor)
            writer.place(Cell(badge, x: 8, width: width + 2), dy: 4)
            writer.space(18)
        }
        writer.clear(height: logoHeight)
        writer.space(24)

        let half = (PageWriter.contentWidth - 24) / 2
        let parties = [
            (strings.from, document.issuer, CGFloat(0)),
            (strings.to, document.client, half + 24),
        ].filter { !$0.1.isEmpty }
        if !parties.isEmpty {
            writer.row(parties.map { Cell(label($0.0, document), x: $0.2, width: half) })
            writer.row(parties.map { Cell(classicText($0.1), x: $0.2, width: half) })
            writer.space(18)
        }

        drawClassicSummary(of: document, with: writer)
    }

    private static func drawClassicSummary(of document: ReportDocument, with writer: PageWriter) {
        let strings = document.language.strings
        let period = "\(day(document.firstDay, document)) – \(day(document.lastDay, document))"
        var columns: [(title: String, value: NSAttributedString, x: CGFloat, width: CGFloat)] = [
            (strings.project, classicText(document.projectName, bold: true), 12, 160),
            (strings.period, classicText(period), 188, 160),
        ]
        if document.style.showsIssueDate {
            columns.append((strings.issued, classicText(day(document.issued, document)), 364, 123))
        }
        let titles = columns.map { Cell(label($0.title, document), x: $0.x, width: $0.width) }
        let values = columns.map { Cell($0.value, x: $0.x, width: $0.width) }
        let titleHeight = titles.map(\.height).max() ?? 0
        let valueHeight = values.map(\.height).max() ?? 0
        let height: CGFloat = titleHeight + valueHeight + 24

        writer.keepTogether(height: height)
        writer.box(
            x: 0, size: CGSize(width: PageWriter.contentWidth, height: height),
            fill: NSColor(document.style.color.tint).cgColor)
        for cell in titles {
            writer.place(cell, dy: 10)
        }
        for cell in values {
            writer.place(cell, dy: 14 + titleHeight)
        }
        writer.space(height + 24)
    }

    static func drawClassicTable(of document: ReportDocument, with writer: PageWriter) {
        let strings = document.language.strings
        let showsDate = document.report.lines.contains { $0.date != nil }
        let sameYear = Calendar.current.isDate(document.firstDay, equalTo: document.lastDay, toGranularity: .year)
        let dateWidth: CGFloat = showsDate ? (sameYear ? 52 : 70) : 0
        let amountWidth: CGFloat = document.showsLineAmounts ? 78 : 0
        let hoursWidth: CGFloat = 70
        let descriptionWidth = PageWriter.contentWidth - dateWidth - hoursWidth - amountWidth - 8
        let hoursX = PageWriter.contentWidth - amountWidth - hoursWidth
        let amountX = PageWriter.contentWidth - amountWidth

        var header = [
            Cell(label(strings.workDone, document), x: dateWidth, width: descriptionWidth),
            Cell(label(strings.hours, document, alignment: .right), x: hoursX, width: hoursWidth),
        ]
        if showsDate {
            header.append(Cell(label(strings.date, document), x: 0, width: dateWidth))
        }
        if document.showsLineAmounts {
            header.append(Cell(label(strings.amount, document, alignment: .right), x: amountX, width: amountWidth))
        }
        let drawColumnTitles = {
            writer.row(header)
            writer.rule(color: Palette.ink.cgColor, width: 1.5)
        }
        drawColumnTitles()
        writer.onNewPage = drawColumnTitles

        for line in document.report.lines {
            let activity = line.activity.isEmpty ? strings.work : document.language.activityName(line.activity)
            let paragraphs = line.note.split(separator: "\n").map(String.init)

            var title = [
                Cell(classicText(activity, bold: true), x: dateWidth, width: descriptionWidth),
                Cell(classicText(hours(line.minutes), alignment: .right), x: hoursX, width: hoursWidth),
            ]
            if showsDate, let date = line.date {
                let shown = sameYear ? dayAndMonth(date, document) : day(date, document)
                title.append(Cell(classicText(shown, color: Palette.muted), x: 0, width: dateWidth))
            }
            if document.showsLineAmounts, let amount = line.amount {
                title.append(
                    Cell(classicText(money(amount, document), alignment: .right), x: amountX, width: amountWidth))
            }
            let details = paragraphs.map {
                Cell(classicText($0, color: Palette.muted), x: dateWidth, width: descriptionWidth)
            }

            writer.space(2)
            // El título no se queda solo al pie de la página, salvo con un primer párrafo muy largo.
            let titleHeight: CGFloat = title.map(\.height).max() ?? 0
            let firstDetail: CGFloat = details.first?.height ?? 0
            let joined: CGFloat = firstDetail < 200 ? firstDetail + 4 : 0
            writer.keepTogether(height: titleHeight + joined)
            writer.row(title)
            for detail in details {
                writer.row([detail])
            }
            for commit in line.commits {
                let text = classicText("• \(commit)", size: 8.5, color: Palette.muted)
                writer.row([Cell(text, x: dateWidth + 8, width: descriptionWidth - 8)])
            }
            writer.space(2)
            writer.rule(color: Palette.hairline.cgColor)
        }
        writer.onNewPage = nil
    }

    static func drawClassicTotals(of document: ReportDocument, with writer: PageWriter) {
        let strings = document.language.strings
        let report = document.report
        let width: CGFloat = 260
        let x = PageWriter.contentWidth - width

        var rows: [(String, String)] = []
        var highlighted = (strings.totalHours, hours(report.minutes))
        if let rate = document.rate, let subtotal = report.subtotal, let total = report.total {
            rows = [(strings.totalHours, hours(report.minutes))]
            if document.style.showsRate {
                rows.append((strings.rate, money(rate, document)))
            }
            rows.append((strings.subtotal, money(subtotal, document)))
            if let tax = report.tax, let percent = document.taxPercent {
                let name = document.taxName.isEmpty ? strings.tax : document.taxName
                rows.append(
                    ("\(name) (\(percent.formatted(.number.locale(locale(document)))) %)", money(tax, document)))
            }
            highlighted = (strings.total, money(total, document))
        }

        let boxHeight: CGFloat = 38
        writer.space(10)
        writer.keepTogether(height: CGFloat(rows.count) * 18 + 8 + boxHeight)
        for (title, value) in rows {
            writer.row([
                Cell(classicText(title, color: Palette.muted), x: x, width: 150),
                Cell(classicText(value, alignment: .right), x: x + 154, width: width - 154),
            ])
        }
        writer.space(8)
        writer.box(x: x, size: CGSize(width: width, height: boxHeight), fill: NSColor(document.style.color).cgColor)
        let onAccent: NSColor = document.style.color.prefersDarkText ? Palette.ink : .white
        // El título ocupa lo justo para que el importe tenga todo el resto, en cualquier idioma.
        let caption = classicText(highlighted.0, size: 11, bold: true, color: onAccent)
        let captionWidth: CGFloat = ceil(caption.size().width) + 2
        let amount = classicText(highlighted.1, size: 18, bold: true, alignment: .right, color: onAccent)
        let amountX: CGFloat = x + 12 + captionWidth + 8
        let amountWidth: CGFloat = PageWriter.contentWidth - 12 - amountX
        writer.place(Cell(caption, x: x + 12, width: captionWidth), dy: 12)
        writer.place(Cell(amount, x: amountX, width: amountWidth), dy: 8)
        writer.space(boxHeight)
    }

    private static func classicText(
        _ string: String,
        size: CGFloat = 10,
        bold: Bool = false,
        alignment: NSTextAlignment = .left,
        color: NSColor = Palette.ink
    ) -> NSAttributedString {
        text(string, size: size, bold: bold, alignment: alignment, color: color)
    }

    private static func label(
        _ string: String,
        _ document: ReportDocument,
        alignment: NSTextAlignment = .left
    ) -> NSAttributedString {
        text(
            string.uppercased(with: locale(document)),
            size: 8,
            bold: true,
            alignment: alignment,
            color: Palette.muted,
            kern: 0.5
        )
    }

    private static func dayAndMonth(_ date: Date, _ document: ReportDocument) -> String {
        date.formatted(.dateTime.day(.twoDigits).month(.twoDigits).locale(locale(document)))
    }
}
