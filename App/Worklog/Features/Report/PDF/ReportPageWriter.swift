import AppKit

struct Cell {
    let text: NSAttributedString
    let x: CGFloat
    let width: CGFloat

    init(_ text: NSAttributedString, x: CGFloat, width: CGFloat) {
        self.text = text
        self.x = x
        self.width = width
    }

    var height: CGFloat {
        ceil(
            text.boundingRect(
                with: CGSize(width: width, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading]
            ).height)
    }
}

/// Coloca filas de arriba abajo en páginas A4 y salta de página cuando no caben.
@MainActor
final class PageWriter {
    static let size = CGSize(width: 595, height: 842)
    static let margin: CGFloat = 48
    static let contentWidth = size.width - margin * 2
    static let right = size.width - margin
    private static let bottom = size.height - margin - 28

    var onNewPage: (() -> Void)?

    private let context: CGContext
    private let footer: String
    private let band: CGColor?
    private var y = PageWriter.margin
    private var number = 0

    init(context: CGContext, footer: String, band: CGColor? = nil) {
        self.context = context
        self.footer = footer
        self.band = band
    }

    func beginPage() {
        context.beginPDFPage(nil)
        context.translateBy(x: 0, y: Self.size.height)
        context.scaleBy(x: 1, y: -1)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
        number += 1
        y = Self.margin
        if let band {
            context.setFillColor(band)
            context.fill(CGRect(x: 0, y: 0, width: Self.size.width, height: 6))
        }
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

    func rule(color: CGColor = CGColor(gray: 0.8, alpha: 1), width: CGFloat = 0.5) {
        context.setStrokeColor(color)
        context.setLineWidth(width)
        context.move(to: CGPoint(x: Self.margin, y: y))
        context.addLine(to: CGPoint(x: Self.right, y: y))
        context.strokePath()
        y += 6
    }

    func space(_ height: CGFloat) {
        y += height
    }

    /// Baja hasta dejar libre lo que ocupa algo dibujado fuera de las filas, como el logo.
    func clear(height: CGFloat) {
        y = max(y, Self.margin + height)
    }

    /// Dibuja a cierta distancia de la fila actual sin avanzar.
    func place(_ cell: Cell, dy: CGFloat) {
        cell.text.draw(
            with: CGRect(x: Self.margin + cell.x, y: y + dy, width: cell.width, height: cell.height),
            options: [.usesLineFragmentOrigin, .usesFontLeading]
        )
    }

    func box(x: CGFloat, dy: CGFloat = 0, size: CGSize, fill: CGColor? = nil, stroke: CGColor? = nil) {
        let rect = CGRect(origin: CGPoint(x: Self.margin + x, y: y + dy), size: size)
        let path = CGPath(roundedRect: rect, cornerWidth: 5, cornerHeight: 5, transform: nil)
        context.saveGState()
        if let fill {
            context.addPath(path)
            context.setFillColor(fill)
            context.fillPath()
        }
        if let stroke {
            context.addPath(path)
            context.setStrokeColor(stroke)
            context.setLineWidth(1)
            context.strokePath()
        }
        context.restoreGState()
    }
}
