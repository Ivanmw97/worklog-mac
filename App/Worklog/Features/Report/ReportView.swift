import SwiftUI
import WorklogCore

struct ReportView: View {
    static let windowID = "report"

    @State private var viewModel: ReportViewModel

    init(model: AppModel) {
        _viewModel = State(initialValue: ReportViewModel(model: model))
    }

    var body: some View {
        let document = viewModel.makeDocument()

        HStack(spacing: 0) {
            // Sin proyecto no hay documento que ajustar: primero se elige.
            Group {
                if viewModel.project.isEmpty {
                    ReportProjectChooser(viewModel: viewModel)
                } else {
                    VStack(spacing: 0) {
                        ReportHeader(viewModel: viewModel)
                        Divider()
                        ReportTabPicker(viewModel: viewModel)
                        ReportForm(viewModel: viewModel)
                        Divider()
                        ReportFooter(viewModel: viewModel, document: document)
                    }
                }
            }
            .frame(width: 430)

            Divider()

            if viewModel.project.isEmpty || document.report.lines.isEmpty {
                ContentUnavailableView(
                    viewModel.project.isEmpty ? "Vista previa" : "No hay horas que incluir",
                    systemImage: "doc.richtext",
                    description: Text(viewModel.emptyExplanation(document.report))
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                PDFPreview(document: document)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear { viewModel.loadDefaults() }
        .onChange(of: viewModel.model.settings.keys) { _, keys in
            if !keys.contains(viewModel.project) {
                viewModel.select("")
            }
        }
        .onChange(of: viewModel.model.reportPreset, initial: true) {
            viewModel.applyPreset()
        }
    }
}
