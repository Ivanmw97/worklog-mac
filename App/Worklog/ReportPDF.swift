import AppKit
import WorklogCore

/// Todo lo que aparece en el PDF; si no cambia, no hace falta volver a dibujarlo.
struct ReportDocument: Equatable {
    let report: WorkReport
    let projectName: String
    let client: String
    let issuer: String
    let logoPath: String?
    let rate: Decimal?
    let taxName: String
    let taxPercent: Decimal?
    let currency: String
    let language: ReportLanguage
    let firstDay: Date
    let lastDay: Date
    let issued: Date

    var isProforma: Bool { report.subtotal != nil }

    var title: String {
        isProforma ? language.strings.proformaTitle : language.strings.reportTitle
    }
}

@MainActor
enum ReportPDF {
    static func data(for document: ReportDocument) -> Data? {
        let output = NSMutableData()
        var page = CGRect(origin: .zero, size: PageWriter.size)
        guard let consumer = CGDataConsumer(data: output),
              let context = CGContext(consumer: consumer, mediaBox: &page, nil)
        else { return nil }

        let writer = PageWriter(
            context: context,
            footer: document.isProforma ? document.language.strings.disclaimer : ""
        )
        writer.beginPage()
        drawHeader(of: document, with: writer)
        drawTable(of: document, with: writer)
        drawTotals(of: document, with: writer)
        writer.endPage()
        context.closePDF()
        return output as Data
    }

    private static func drawHeader(of document: ReportDocument, with writer: PageWriter) {
        let strings = document.language.strings
        let half = (PageWriter.contentWidth - 24) / 2

        if let path = document.logoPath, let logo = NSImage(contentsOfFile: path),
           logo.size.width > 0, logo.size.height > 0 {
            let scale = min(140 / logo.size.width, 56 / logo.size.height, 1)
            let size = CGSize(width: logo.size.width * scale, height: logo.size.height * scale)
            logo.draw(
                in: CGRect(x: PageWriter.right - size.width, y: PageWriter.margin, width: size.width, height: size.height),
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
        writer.row([Cell(text("\(strings.issued): \(day(document.issued, document))", gray: true), x: 0, width: 330)])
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
        writer.row([Cell(text("\(strings.project): \(document.projectName)", bold: true), x: 0, width: PageWriter.contentWidth)])
        writer.row([Cell(text("\(strings.period): \(period)"), x: 0, width: PageWriter.contentWidth)])
        writer.space(18)
    }

    private static func drawTable(of document: ReportDocument, with writer: PageWriter) {
        let strings = document.language.strings
        let showsDate = document.report.lines.contains { $0.date != nil }
        let dateWidth: CGFloat = showsDate ? 72 : 0
        let amountWidth: CGFloat = document.isProforma ? 82 : 0
        let hoursWidth: CGFloat = 72
        let descriptionWidth = PageWriter.contentWidth - dateWidth - hoursWidth - amountWidth - 10
        let hoursX = PageWriter.contentWidth - amountWidth - hoursWidth
        let amountX = PageWriter.contentWidth - amountWidth

        func cells(_ date: String, _ description: NSAttributedString, _ hours: String, _ amount: String, bold: Bool) -> [Cell] {
            var row = [
                Cell(description, x: dateWidth, width: descriptionWidth),
                Cell(text(hours, bold: bold, alignment: .right), x: hoursX, width: hoursWidth),
            ]
            if showsDate {
                row.append(Cell(text(date, bold: bold), x: 0, width: dateWidth))
            }
            if document.isProforma {
                row.append(Cell(text(amount, bold: bold, alignment: .right), x: amountX, width: amountWidth))
            }
            return row
        }

        let header = cells(strings.date, text(strings.description, bold: true), strings.hours, strings.amount, bold: true)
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

            writer.row(cells(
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
                writer.row([Cell(text("• \(commit)", size: 8.5, gray: true), x: dateWidth + 8, width: descriptionWidth - 8)])
            }
            writer.rule()
        }
        writer.onNewPage = nil
    }

    private static func drawTotals(of document: ReportDocument, with writer: PageWriter) {
        let strings = document.language.strings
        let report = document.report
        var totals = [(strings.totalHours, hours(report.minutes), false)]

        if let rate = document.rate, let subtotal = report.subtotal, let total = report.total {
            totals.append((strings.rate, money(rate, document), false))
            totals.append((strings.subtotal, money(subtotal, document), false))
            if let tax = report.tax, let percent = document.taxPercent {
                let name = document.taxName.isEmpty ? strings.tax : document.taxName
                totals.append(("\(name) (\(percent.formatted(.number.locale(locale(document)))) %)", money(tax, document), false))
            }
            totals.append((strings.total, money(total, document), true))
        }

        writer.space(8)
        writer.keepTogether(height: CGFloat(totals.count) * 20)
        for (label, value, isTotal) in totals {
            let size: CGFloat = isTotal ? 13 : 10
            writer.row([
                Cell(text(label, size: size, bold: isTotal, alignment: .right), x: 200, width: 180),
                Cell(text(value, size: size, bold: isTotal, alignment: .right), x: 390, width: PageWriter.contentWidth - 390),
            ])
        }
    }

    // Colores fijos: los del sistema cambiarían con el modo oscuro.
    fileprivate static func text(
        _ string: String,
        size: CGFloat = 10,
        bold: Bool = false,
        gray: Bool = false,
        alignment: NSTextAlignment = .left
    ) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        return NSAttributedString(string: string, attributes: [
            .font: NSFont.systemFont(ofSize: size, weight: bold ? .semibold : .regular),
            .foregroundColor: NSColor(white: gray ? 0.4 : 0.05, alpha: 1),
            .paragraphStyle: paragraph,
        ])
    }

    private static func locale(_ document: ReportDocument) -> Locale {
        Locale(identifier: document.language.localeIdentifier)
    }

    private static func day(_ date: Date, _ document: ReportDocument) -> String {
        date.formatted(.dateTime.day(.twoDigits).month(.twoDigits).year().locale(locale(document)))
    }

    private static func money(_ amount: Decimal, _ document: ReportDocument) -> String {
        amount.formatted(.currency(code: document.currency).locale(locale(document)))
    }

    private static func hours(_ minutes: Int) -> String {
        TimeInterval(minutes * 60).hoursText
    }
}

private struct Cell {
    let text: NSAttributedString
    let x: CGFloat
    let width: CGFloat

    init(_ text: NSAttributedString, x: CGFloat, width: CGFloat) {
        self.text = text
        self.x = x
        self.width = width
    }

    var height: CGFloat {
        ceil(text.boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading]
        ).height)
    }
}

/// Coloca filas de arriba abajo en páginas A4 y salta de página cuando no caben.
@MainActor
private final class PageWriter {
    static let size = CGSize(width: 595, height: 842)
    static let margin: CGFloat = 48
    static let contentWidth = size.width - margin * 2
    static let right = size.width - margin
    private static let bottom = size.height - margin - 28

    var onNewPage: (() -> Void)?

    private let context: CGContext
    private let footer: String
    private var y = PageWriter.margin
    private var number = 0

    init(context: CGContext, footer: String) {
        self.context = context
        self.footer = footer
    }

    func beginPage() {
        context.beginPDFPage(nil)
        context.translateBy(x: 0, y: Self.size.height)
        context.scaleBy(x: 1, y: -1)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
        number += 1
        y = Self.margin
    }

    func endPage() {
        // El aviso va en todas las páginas para que ninguna suelta parezca una factura.
        let label = footer.isEmpty ? "\(number)" : "\(footer)  ·  \(number)"
        ReportPDF.text(label, size: 8.5, gray: true, alignment: .center).draw(
            in: CGRect(x: Self.margin, y: Self.size.height - Self.margin, width: Self.contentWidth, height: 14)
        )
        NSGraphicsContext.restoreGraphicsState()
        context.endPDFPage()
    }

    func keepTogether(height: CGFloat) {
        guard y + height > Self.bottom else { return }
        endPage()
        beginPage()
        if let onNewPage {
            onNewPage()
        }
    }

    func row(_ cells: [Cell]) {
        let height = cells.map(\.height).max() ?? 0
        keepTogether(height: height)
        for cell in cells {
            cell.text.draw(
                with: CGRect(x: Self.margin + cell.x, y: y, width: cell.width, height: height),
                options: [.usesLineFragmentOrigin, .usesFontLeading]
            )
        }
        y += height + 4
    }

    func rule() {
        context.setStrokeColor(CGColor(gray: 0.8, alpha: 1))
        context.setLineWidth(0.5)
        context.move(to: CGPoint(x: Self.margin, y: y))
        context.addLine(to: CGPoint(x: Self.right, y: y))
        context.strokePath()
        y += 6
    }

    func space(_ height: CGFloat) {
        y += height
    }
}
