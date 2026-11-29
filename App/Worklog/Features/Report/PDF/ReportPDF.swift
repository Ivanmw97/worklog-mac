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
    let template: ReportTemplate
    let style: DocumentStyle

    var isProforma: Bool { report.subtotal != nil }
    var showsLineAmounts: Bool { isProforma && style.showsLineAmounts }
    var visibleLogoPath: String? { style.showsLogo ? logoPath : nil }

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
            footer: document.isProforma ? document.language.strings.disclaimer : "",
            band: document.template == .classic ? NSColor(document.style.color).cgColor : nil
        )
        writer.beginPage()
        switch document.template {
        case .simple:
            drawSimpleHeader(of: document, with: writer)
            drawSimpleTable(of: document, with: writer)
            drawSimpleTotals(of: document, with: writer)
        case .classic:
            drawClassicHeader(of: document, with: writer)
            drawClassicTable(of: document, with: writer)
            drawClassicTotals(of: document, with: writer)
        }
        drawFootnote(of: document, with: writer)
        writer.endPage()
        context.closePDF()
        return output as Data
    }

    private static func drawFootnote(of document: ReportDocument, with writer: PageWriter) {
        let paragraphs = document.style.footnote
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !paragraphs.isEmpty else { return }

        writer.space(24)
        for paragraph in paragraphs {
            writer.row([Cell(text(paragraph, size: 9, gray: true), x: 0, width: PageWriter.contentWidth)])
        }
    }

    // Colores fijos: los del sistema cambiarían con el modo oscuro.
    static func text(
        _ string: String,
        size: CGFloat = 10,
        bold: Bool = false,
        gray: Bool = false,
        alignment: NSTextAlignment = .left,
        color: NSColor? = nil,
        kern: CGFloat = 0
    ) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        var attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: size, weight: bold ? .semibold : .regular),
            .foregroundColor: color ?? NSColor(white: gray ? 0.4 : 0.05, alpha: 1),
            .paragraphStyle: paragraph,
        ]
        // Un kern de 0 explícito desactivaría el ajuste propio de la fuente.
        if kern != 0 {
            attributes[.kern] = kern
        }
        return NSAttributedString(string: string, attributes: attributes)
    }

    static func locale(_ document: ReportDocument) -> Locale {
        Locale(identifier: document.language.localeIdentifier)
    }

    static func day(_ date: Date, _ document: ReportDocument) -> String {
        date.formatted(.dateTime.day(.twoDigits).month(.twoDigits).year().locale(locale(document)))
    }

    static func money(_ amount: Decimal, _ document: ReportDocument) -> String {
        amount.formatted(.currency(code: document.currency).locale(locale(document)))
    }

    static func hours(_ minutes: Int) -> String {
        TimeInterval(minutes * 60).hoursText
    }
}

extension NSColor {
    convenience init(_ color: DocumentColor) {
        self.init(srgbRed: color.red, green: color.green, blue: color.blue, alpha: 1)
    }
}
