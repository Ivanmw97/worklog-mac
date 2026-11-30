import AppKit
import SwiftUI
import UniformTypeIdentifiers
import WorklogCore

/// Resumen, avisos y botones para guardar.
struct ReportFooter: View {
    let viewModel: ReportViewModel
    let document: ReportDocument

    var body: some View {
        let report = document.report

        return VStack(alignment: .leading, spacing: 8) {
            Text(viewModel.summary(document))
                .font(.headline)

            if report.omittedEstimateMinutes > 0 {
                warning(
                    "Quedan fuera \(TimeInterval(report.omittedEstimateMinutes * 60).hoursText) estimadas sin revisar.")
            }
            if report.overlappingEntries > 0 {
                warning(
                    "Entradas que coinciden con otras: \(report.overlappingEntries). Revísalas para no contar un rato dos veces."
                )
            }
            if viewModel.needsRate {
                warning("Escribe la tarifa para crear la proforma.")
                if viewModel.tab != .money {
                    Button("Ir a la tarifa") { viewModel.tab = .money }
                        .buttonStyle(.link)
                }
            }

            HStack(spacing: 10) {
                Button {
                    export(.pdf, document)
                } label: {
                    Text("Guardar PDF…").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                Button {
                    export(.csv, document)
                } label: {
                    Text("Guardar CSV…").frame(maxWidth: .infinity)
                }
            }
            .controlSize(.large)
            .disabled(report.lines.isEmpty || viewModel.needsRate)

            if let savedURL = viewModel.savedURL {
                Button("Guardado: mostrar \(savedURL.lastPathComponent) en el Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([savedURL])
                }
                .buttonStyle(.link)
                .lineLimit(2)
            }
            if let saveError = viewModel.saveError {
                Text(saveError)
                    .foregroundStyle(.red)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func warning(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.circle")
            .font(.callout)
            .foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func export(_ format: ExportFormat, _ document: ReportDocument) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [format == .pdf ? .pdf : .commaSeparatedText]
        panel.nameFieldStringValue = viewModel.fileName(for: format, document)
        guard panel.runModal() == .OK, let url = panel.url else { return }

        viewModel.save(format, document, to: url)
    }
}
