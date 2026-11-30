import AppKit
import WorklogCore

extension ReportPDF {
    static func drawSimpleHeader(of document: ReportDocument, with writer: PageWriter) {
        let strings = document.language.strings
        let half = (PageWriter.contentWidth - 24) / 2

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
        }

        writer.row([Cell(text(document.title, size: 22, bold: true), x: 0, width: 330)])
        if document.isProforma {
            writer.row([Cell(text(strings.disclaimer, bold: true), x: 0, width: 330)])
        }
        if document.style.showsIssueDate {
            writer.row([
                Cell(text("\(strings.issued): \(day(document.issued, document))", gray: true), x: 0, width: 330)
            ])
        }
        writer.space(26)

        let parties = [
            (strings.from, document.issuer, CGFloat(0)),
            (strings.client, document.client, half + 24),
        ].filter { !$0.1.isEmpty }
        if !parties.isEmpty {
            writer.row(parties.map { Cell(text($0.0, size: 9, bold: true, gray: true), x: $0.2, width: half) })
            writer.row(parties.map { Cell(text($0.1), x: $0.2, width: half) })
            writer.space(18)
        }

        let period = "\(day(document.firstDay, document)) – \(day(document.lastDay, document))"
        writer.row([
            Cell(text("\(strings.project): \(document.projectName)", bold: true), x: 0, width: PageWriter.contentWidth)
        ])
        writer.row([Cell(text("\(strings.period): \(period)"), x: 0, width: PageWriter.contentWidth)])
        writer.space(18)
    }

    static func drawSimpleTable(of document: ReportDocument, with writer: PageWriter) {
        let strings = document.language.strings
        let showsDate = document.report.lines.contains { $0.date != nil }
        let dateWidth: CGFloat = showsDate ? 72 : 0
        let amountWidth: CGFloat = document.showsLineAmounts ? 82 : 0
        let hoursWidth: CGFloat = 72
        let descriptionWidth = PageWriter.contentWidth - dateWidth - hoursWidth - amountWidth - 10
        let hoursX = PageWriter.contentWidth - amountWidth - hoursWidth
        let amountX = PageWriter.contentWidth - amountWidth

        func cells(_ date: String, _ description: NSAttributedString, _ hours: String, _ amount: String, bold: Bool)
            -> [Cell]
        {
            var row = [
                Cell(description, x: dateWidth, width: descriptionWidth),
                Cell(text(hours, bold: bold, alignment: .right), x: hoursX, width: hoursWidth),
            ]
            if showsDate {
                row.append(Cell(text(date, bold: bold), x: 0, width: dateWidth))
            }
            if document.showsLineAmounts {
                row.append(Cell(text(amount, bold: bold, alignment: .right), x: amountX, width: amountWidth))
            }
            return row
        }

        let header = cells(
            strings.date, text(strings.description, bold: true), strings.hours, strings.amount, bold: true)
        writer.row(header)
        writer.rule()
        // La cabecera se repite en cada página nueva de la tabla.
        writer.onNewPage = {
            writer.row(header)
            writer.rule()
        }

        for line in document.report.lines {
            let activity = line.activity.isEmpty ? strings.work : document.language.activityName(line.activity)
            let paragraphs = line.note.split(separator: "\n").map(String.init)
            let first = paragraphs.first.map { "\(activity): \($0)" } ?? activity

            writer.row(
                cells(
                    line.date.map { day($0, document) } ?? "",
                    text(first),
                    hours(line.minutes),
                    line.amount.map { money($0, document) } ?? "",
                    bold: false
                ))
            // Cada párrafo va aparte para que una descripción larga pueda pasar de página.
            for paragraph in paragraphs.dropFirst() {
                writer.row([Cell(text(paragraph), x: dateWidth, width: descriptionWidth)])
            }
            for commit in line.commits {
                writer.row([
                    Cell(text("• \(commit)", size: 8.5, gray: true), x: dateWidth + 8, width: descriptionWidth - 8)
                ])
            }
            writer.rule()
        }
        writer.onNewPage = nil
    }

    static func drawSimpleTotals(of document: ReportDocument, with writer: PageWriter) {
        let strings = document.language.strings
        let report = document.report
        var totals = [(strings.totalHours, hours(report.minutes), false)]

        if let rate = document.rate, let subtotal = report.subtotal, let total = report.total {
            if document.style.showsRate {
                totals.append((strings.rate, money(rate, document), false))
            }
            totals.append((strings.subtotal, money(subtotal, document), false))
            if let tax = report.tax, let percent = document.taxPercent {
                let name = document.taxName.isEmpty ? strings.tax : document.taxName
                totals.append(
                    ("\(name) (\(percent.formatted(.number.locale(locale(document)))) %)", money(tax, document), false))
            }
            totals.append((strings.total, money(total, document), true))
        }

        writer.space(8)
        writer.keepTogether(height: CGFloat(totals.count) * 20)
        for (label, value, isTotal) in totals {
            let size: CGFloat = isTotal ? 13 : 10
            writer.row([
                Cell(text(label, size: size, bold: isTotal, alignment: .right), x: 200, width: 180),
                Cell(
                    text(value, size: size, bold: isTotal, alignment: .right), x: 390,
                    width: PageWriter.contentWidth - 390),
            ])
        }
    }
}
