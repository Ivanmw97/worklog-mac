import PDFKit
import SwiftUI

struct PDFPreview: NSViewRepresentable {
    let document: ReportDocument

    final class Coordinator {
        var shown: ReportDocument?
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        // Para que la hoja no quede pegada a los bordes.
        view.pageBreakMargins = NSEdgeInsets(top: 24, left: 24, bottom: 24, right: 24)
        return view
    }

    func updateNSView(_ view: PDFView, context: Context) {
        guard context.coordinator.shown != document else { return }
        context.coordinator.shown = document
        view.document = ReportPDF.data(for: document).flatMap { PDFDocument(data: $0) }
    }
}
