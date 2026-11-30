import SwiftUI
import WorklogCore

/// Proyecto, tipo de documento y periodo: lo que siempre está a la vista.
struct ReportHeader: View {
    @Bindable var viewModel: ReportViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Proyecto")
                    .foregroundStyle(.secondary)
                Spacer()
                Picker("Proyecto", selection: Binding(get: { viewModel.project }, set: { viewModel.select($0) })) {
                    Text("Elegir otro…").tag("")
                    ForEach(viewModel.model.settings.keys, id: \.self) { key in
                        Text(viewModel.model.name(of: key)).tag(key)
                    }
                }
                .labelsHidden()
                .fixedSize()
            }
            .controlSize(.large)

            SegmentedBar(
                title: "Tipo de documento", selection: $viewModel.kind,
                segments: [
                    Segment("Informe de horas", ReportKind.hours),
                    Segment("Proforma", ReportKind.proforma),
                ])

            VStack(spacing: 8) {
                SegmentedBar(
                    title: "Periodo", selection: $viewModel.period,
                    segments: [
                        Segment("Este mes", ReportPeriod.thisMonth),
                        Segment("Mes anterior", ReportPeriod.previousMonth),
                        Segment("Otras fechas", ReportPeriod.custom),
                    ])

                HStack(spacing: 8) {
                    DateButton(title: "Desde", date: $viewModel.firstDay)
                    DateButton(title: "Hasta", date: $viewModel.lastDay)
                }
            }
        }
        .padding(20)
    }
}

struct ReportTabPicker: View {
    @Bindable var viewModel: ReportViewModel

    var body: some View {
        SegmentedBar(
            title: "Sección", selection: $viewModel.tab,
            segments: [
                Segment("Contenido", ReportTab.content),
                Segment("Cliente e importes", ReportTab.money),
                Segment("Apariencia", ReportTab.appearance),
            ]
        )
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 4)
    }
}
