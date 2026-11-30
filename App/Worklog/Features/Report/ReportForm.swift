import SwiftUI
import WorklogCore

/// Las opciones de la pestaña elegida.
struct ReportForm: View {
    @Bindable var viewModel: ReportViewModel

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Form {
            switch viewModel.tab {
            case .content:
                contentSections
            case .money:
                clientSection
                moneySection
            case .appearance:
                designSection
                ReportStyleSection(
                    model: viewModel.model,
                    project: viewModel.project,
                    template: viewModel.template,
                    isProforma: viewModel.kind == .proforma
                )
            }
        }
        .formStyle(.grouped)
        // Cada pestaña empieza arriba, sin heredar el desplazamiento de otra.
        .id(viewModel.tab)
    }

    @ViewBuilder
    private var contentSections: some View {
        Section("Horas") {
            Toggle("Incluir estimaciones sin revisar", isOn: $viewModel.includesEstimates)
            Toggle("Mostrar mensajes de commit", isOn: $viewModel.includesCommits)
            if viewModel.includesCommits {
                Text("Revísalos: pueden contener información que no quieras enviar.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        Section {
            SegmentedBar(
                title: "Detalle", selection: $viewModel.detail,
                segments: [
                    Segment("Cada entrada", ReportDetail.entries),
                    Segment("Por tipo de trabajo", ReportDetail.activities),
                ])
        } header: {
            Text("Detalle")
        } footer: {
            Text("Estas opciones solo valen para este documento.")
                .foregroundStyle(.secondary)
        }
    }

    private var clientSection: some View {
        Section("Cliente") {
            TextField("Cliente", text: $viewModel.client, prompt: Text("Nombre y datos"), axis: .vertical)
                .lineLimit(2...6)
            if viewModel.kind == .proforma {
                DecimalField("Tarifa por hora", prompt: "Obligatoria", value: $viewModel.rate)
                    .id("rate-\(viewModel.loads)")
            }
            Button(
                viewModel.kind == .proforma
                    ? "Guardar cliente y tarifa en este proyecto"
                    : "Guardar cliente en este proyecto",
                action: { viewModel.remember() }
            )
            .disabled(viewModel.project.isEmpty || !viewModel.differsFromProject || !viewModel.model.canEdit)
        }
    }

    private var moneySection: some View {
        Section {
            if viewModel.kind == .proforma {
                Picker("Moneda", selection: $viewModel.currency) {
                    ForEach(Currencies.common, id: \.self) { code in
                        Text(code).tag(code)
                    }
                }
            }
            Picker("Idioma", selection: $viewModel.language) {
                ForEach(ReportLanguage.allCases, id: \.self) { option in
                    Text(option.name).tag(option)
                }
            }
            if viewModel.kind == .proforma {
                TextField("Impuesto", text: $viewModel.taxName, prompt: Text("Nombre (opcional)"))
                DecimalField("Porcentaje", prompt: "Sin impuesto", value: $viewModel.taxPercent)
                    .id("tax-\(viewModel.loads)")
            }
            Button(
                viewModel.kind == .proforma
                    ? "Usar estos cuatro como predeterminados"
                    : "Usar este idioma como predeterminado",
                action: { viewModel.rememberDefaults() }
            )
            .disabled(!viewModel.differsFromDefaults || !viewModel.model.canEdit)
            Button(
                viewModel.model.settings.billingOrDefault.issuer.isEmpty ? "Añadir tus datos…" : "Cambiar tus datos…"
            ) {
                openWindow(id: SettingsView.windowID)
            }
            .buttonStyle(.link)
        } header: {
            Text(viewModel.kind == .proforma ? "Importes e idioma" : "Idioma")
        } footer: {
            if viewModel.kind == .proforma {
                Text("La proforma se marca como «no es una factura».")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var designSection: some View {
        Section {
            SegmentedBar(
                title: "Diseño",
                selection: Binding(get: { viewModel.template }, set: { viewModel.choose($0) }),
                segments: ReportTemplate.allCases.map { Segment($0.name, $0) }
            )
        } header: {
            Text("Diseño")
        } footer: {
            Text("El diseño es el mismo para todos los proyectos.")
                .foregroundStyle(.secondary)
        }
    }
}
