import AppKit
import PDFKit
import SwiftUI
import UniformTypeIdentifiers
import WorklogCore

/// Con qué proyecto y mes abrir la ventana del informe.
struct ReportPreset: Equatable {
    let project: String?
    let month: Date
}

private enum ReportKind {
    case hours, proforma
}

private enum ReportTab {
    case content, money, appearance
}

private enum ExportFormat {
    case pdf, csv
}

struct ReportView: View {
    static let windowID = "report"

    let model: AppModel

    @State private var project = ""
    @State private var firstDay = Date.now
    @State private var lastDay = Date.now
    @State private var kind = ReportKind.hours
    @State private var rate: Decimal?
    @State private var client = ""
    @State private var taxName = ""
    @State private var taxPercent: Decimal?
    @State private var currency = "EUR"
    @State private var language = ReportLanguage.spanish
    @State private var template = ReportTemplate.simple
    @State private var detail = ReportDetail.entries
    @State private var includesEstimates = false
    @State private var includesCommits = false
    // Obliga a los campos numéricos a releer su valor al cambiar de proyecto.
    @State private var loads = 0
    @State private var hasDates = false
    @State private var isCustomPeriod = false
    @State private var tab = ReportTab.content
    @State private var savedURL: URL?
    @State private var saveError: String?

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let document = makeDocument()

        HStack(spacing: 0) {
            // Sin proyecto no hay documento que ajustar: primero se elige.
            Group {
                if project.isEmpty {
                    projectChooser
                } else {
                    VStack(spacing: 0) {
                        header
                        Divider()
                        tabPicker
                        form
                        Divider()
                        footer(document)
                    }
                }
            }
            .frame(width: 430)

            Divider()

            if project.isEmpty || document.report.lines.isEmpty {
                ContentUnavailableView(
                    project.isEmpty ? "Vista previa" : "No hay horas que incluir",
                    systemImage: "doc.richtext",
                    description: Text(emptyExplanation(document.report))
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                PDFPreview(document: document)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear(perform: loadDefaults)
        .onChange(of: model.settings.keys) { _, keys in
            if !keys.contains(project) {
                select("")
            }
        }
        .onChange(of: model.reportPreset, initial: true) {
            applyPreset()
        }
    }

    private var projectChooser: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("¿De qué proyecto?")
                .font(.title2.bold())
            Text("Después podrás ajustar el periodo, los datos y el aspecto.")
                .foregroundStyle(.secondary)
                .padding(.bottom, 10)

            if model.settings.keys.isEmpty {
                Text("Todavía no hay proyectos. Añade tus repos en Ajustes.")
                Button("Abrir Ajustes") { openWindow(id: SettingsView.windowID) }
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(model.settings.keys, id: \.self) { key in
                            projectButton(key)
                        }
                    }
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func projectButton(_ key: String) -> some View {
        Button {
            select(key)
        } label: {
            HStack(spacing: 10) {
                Circle()
                    .fill(model.color(of: key))
                    .frame(width: 10, height: 10)
                Text(model.name(of: key))
                    .lineLimit(1)
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 9))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Proyecto")
                    .foregroundStyle(.secondary)
                Spacer()
                Picker("Proyecto", selection: Binding(get: { project }, set: { select($0) })) {
                    Text("Elegir otro…").tag("")
                    ForEach(model.settings.keys, id: \.self) { key in
                        Text(model.name(of: key)).tag(key)
                    }
                }
                .labelsHidden()
                .fixedSize()
            }
            .controlSize(.large)

            SegmentedBar(title: "Tipo de documento", selection: $kind, segments: [
                Segment("Informe de horas", ReportKind.hours),
                Segment("Proforma", ReportKind.proforma),
            ])

            VStack(spacing: 8) {
                SegmentedBar(title: "Periodo", selection: period, segments: [
                    Segment("Este mes", ReportPeriod.thisMonth),
                    Segment("Mes anterior", ReportPeriod.previousMonth),
                    Segment("Otras fechas", ReportPeriod.custom),
                ])

                HStack(spacing: 8) {
                    DateButton(title: "Desde", date: $firstDay)
                    DateButton(title: "Hasta", date: $lastDay)
                }
            }
        }
        .padding(20)
    }

    private var tabPicker: some View {
        SegmentedBar(title: "Sección", selection: $tab, segments: [
            Segment("Contenido", ReportTab.content),
            Segment("Cliente e importes", ReportTab.money),
            Segment("Apariencia", ReportTab.appearance),
        ])
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 4)
    }

    private var form: some View {
        Form {
            switch tab {
            case .content:
                contentSections
            case .money:
                clientSection
                moneySection
            case .appearance:
                designSection
                ReportStyleSection(model: model, project: project, template: template, isProforma: kind == .proforma)
            }
        }
        .formStyle(.grouped)
        // Cada pestaña empieza arriba, sin heredar el desplazamiento de otra.
        .id(tab)
    }

    @ViewBuilder
    private var contentSections: some View {
        Section("Horas") {
            Toggle("Incluir estimaciones sin revisar", isOn: $includesEstimates)
            Toggle("Mostrar mensajes de commit", isOn: $includesCommits)
            if includesCommits {
                Text("Revísalos: pueden contener información que no quieras enviar.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        Section {
            SegmentedBar(title: "Detalle", selection: $detail, segments: [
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
            TextField("Cliente", text: $client, prompt: Text("Nombre y datos"), axis: .vertical)
                .lineLimit(2 ... 6)
            if kind == .proforma {
                DecimalField("Tarifa por hora", prompt: "Obligatoria", value: $rate)
                    .id("rate-\(loads)")
            }
            Button(
                kind == .proforma
                    ? "Guardar cliente y tarifa en este proyecto"
                    : "Guardar cliente en este proyecto",
                action: remember
            )
            .disabled(project.isEmpty || !differsFromProject || !model.canEdit)
        }
    }

    private var moneySection: some View {
        Section {
            if kind == .proforma {
                Picker("Moneda", selection: $currency) {
                    ForEach(Currencies.common, id: \.self) { code in
                        Text(code).tag(code)
                    }
                }
            }
            Picker("Idioma", selection: $language) {
                ForEach(ReportLanguage.allCases, id: \.self) { option in
                    Text(option.name).tag(option)
                }
            }
            if kind == .proforma {
                TextField("Impuesto", text: $taxName, prompt: Text("Nombre (opcional)"))
                DecimalField("Porcentaje", prompt: "Sin impuesto", value: $taxPercent)
                    .id("tax-\(loads)")
            }
            Button(
                kind == .proforma
                    ? "Usar estos cuatro como predeterminados"
                    : "Usar este idioma como predeterminado",
                action: rememberDefaults
            )
            .disabled(!differsFromDefaults || !model.canEdit)
            Button(model.settings.billingOrDefault.issuer.isEmpty ? "Añadir tus datos…" : "Cambiar tus datos…") {
                openWindow(id: SettingsView.windowID)
            }
            .buttonStyle(.link)
        } header: {
            Text(kind == .proforma ? "Importes e idioma" : "Idioma")
        } footer: {
            if kind == .proforma {
                Text("La proforma se marca como «no es una factura».")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var designSection: some View {
        Section {
            SegmentedBar(
                title: "Diseño",
                selection: Binding(get: { template }, set: { choose($0) }),
                segments: ReportTemplate.allCases.map { Segment($0.name, $0) }
            )
        } header: {
            Text("Diseño")
        } footer: {
            Text("El diseño es el mismo para todos los proyectos.")
                .foregroundStyle(.secondary)
        }
    }

    private var period: Binding<ReportPeriod> {
        Binding(
            get: {
                if isCustomPeriod { return .custom }
                return ReportPeriod.matching(firstDay: firstDay, lastDay: lastDay, now: .now, calendar: .current)
            },
            set: { choice in
                isCustomPeriod = choice == .custom
                guard let days = choice.days(now: .now, calendar: .current) else { return }
                firstDay = days.lowerBound
                lastDay = days.upperBound
            }
        )
    }

    private func footer(_ document: ReportDocument) -> some View {
        let report = document.report

        return VStack(alignment: .leading, spacing: 8) {
            Text(summary(document))
                .font(.headline)

            if report.omittedEstimateMinutes > 0 {
                warning("Quedan fuera \(TimeInterval(report.omittedEstimateMinutes * 60).hoursText) estimadas sin revisar.")
            }
            if report.overlappingEntries > 0 {
                warning("Entradas que coinciden con otras: \(report.overlappingEntries). Revísalas para no contar un rato dos veces.")
            }
            if needsRate {
                warning("Escribe la tarifa para crear la proforma.")
                if tab != .money {
                    Button("Ir a la tarifa") { tab = .money }
                        .buttonStyle(.link)
                }
            }

            HStack(spacing: 10) {
                Button { export(.pdf, document) } label: {
                    Text("Guardar PDF…").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                Button { export(.csv, document) } label: {
                    Text("Guardar CSV…").frame(maxWidth: .infinity)
                }
            }
            .controlSize(.large)
            .disabled(report.lines.isEmpty || needsRate)

            if let savedURL {
                Button("Guardado: mostrar \(savedURL.lastPathComponent) en el Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([savedURL])
                }
                .buttonStyle(.link)
                .lineLimit(2)
            }
            if let saveError {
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

    private var needsRate: Bool {
        kind == .proforma && rate == nil
    }

    private var differsFromProject: Bool {
        let billing = model.settings.billingOrDefault
        return client != billing.client(of: project) || (kind == .proforma && rate != billing.rate(of: project))
    }

    private var differsFromDefaults: Bool {
        let billing = model.settings.billingOrDefault
        if language != billing.language { return true }
        guard kind == .proforma else { return false }
        return currency != billing.currency || taxName != billing.taxName || taxPercent != billing.taxPercent
    }

    private func summary(_ document: ReportDocument) -> String {
        let hours = TimeInterval(document.report.minutes * 60).hoursText
        guard let total = document.report.total else { return hours }
        return "\(hours) · \(total.formatted(.currency(code: document.currency)))"
    }

    private func emptyExplanation(_ report: WorkReport) -> String {
        if project.isEmpty { return "Aquí verás el documento antes de guardarlo." }
        if report.omittedEstimateMinutes > 0 {
            return "Solo hay estimaciones sin revisar. Dalas por buenas en la ventana de horas o actívalas aquí."
        }
        return "Prueba con otras fechas."
    }

    private func makeDocument() -> ReportDocument {
        let query = ReportQuery(
            project: project,
            firstDay: firstDay,
            lastDay: lastDay,
            includesEstimates: includesEstimates,
            detail: detail,
            includesCommits: includesCommits,
            rate: kind == .proforma ? rate : nil,
            taxPercent: kind == .proforma ? taxPercent : nil
        )
        let billing = model.settings.billingOrDefault

        return ReportDocument(
            report: WorkReport.make(from: model.draft.entries, query: query, calendar: .current),
            projectName: model.name(of: project),
            client: client,
            issuer: billing.issuer,
            logoPath: billing.logoPath,
            rate: query.rate,
            taxName: taxName,
            taxPercent: query.taxPercent,
            currency: currency,
            language: language,
            firstDay: firstDay,
            lastDay: lastDay,
            issued: Calendar.current.startOfDay(for: .now),
            template: template,
            style: billing.style(of: project)
        )
    }

    private func loadDefaults() {
        let billing = model.settings.billingOrDefault
        currency = billing.currency
        language = billing.language
        template = billing.template
        taxName = billing.taxName
        taxPercent = billing.taxPercent
        loads += 1
    }

    private func applyPreset() {
        let preset = model.reportPreset
        // Sin petición nueva, la ventana conserva lo que ya tenía.
        if preset == nil && hasDates { return }
        guard let days = ReportPeriod.days(inMonthOf: preset?.month ?? .now, now: .now, calendar: .current)
        else { return }
        hasDates = true
        isCustomPeriod = false
        firstDay = days.lowerBound
        lastDay = days.upperBound
        if let key = preset?.project {
            select(key)
        }
        if preset != nil {
            model.reportPreset = nil
        }
    }

    private func select(_ key: String) {
        let billing = model.settings.billingOrDefault
        project = key
        client = billing.client(of: key)
        rate = billing.rate(of: key)
        kind = rate == nil ? .hours : .proforma
        savedURL = nil
        saveError = nil
        loads += 1
    }

    private func choose(_ option: ReportTemplate) {
        template = option
        model.update { $0.updateBilling { $0.template = option } }
    }

    private func rememberDefaults() {
        let isProforma = kind == .proforma
        let (newLanguage, newCurrency, newTaxName, newTaxPercent) = (language, currency, taxName, taxPercent)
        model.update { settings in
            settings.updateBilling { billing in
                billing.language = newLanguage
                // En el informe de horas no se ven, así que no se tocan.
                guard isProforma else { return }
                billing.currency = newCurrency
                billing.taxName = newTaxName
                billing.taxPercent = newTaxPercent
            }
        }
    }

    private func remember() {
        let key = project
        let newClient = client
        let newRate = kind == .proforma ? rate : model.settings.billingOrDefault.rows[key]?.rate
        model.update { settings in
            settings.updateBilling { billing in
                // Si coincide con la general, el proyecto la sigue usando aunque cambie.
                let own = newRate == billing.defaultRate ? nil : newRate
                billing.update(key) {
                    $0.client = newClient
                    $0.rate = own
                }
            }
        }
    }

    private func export(_ format: ExportFormat, _ document: ReportDocument) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [format == .pdf ? .pdf : .commaSeparatedText]
        let month = document.firstDay.formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
        let name = "\(document.title) \(document.projectName) \(month)"
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        panel.nameFieldStringValue = "\(name).\(format == .pdf ? "pdf" : "csv")"
        guard panel.runModal() == .OK, let url = panel.url else { return }

        let data: Data?
        switch format {
        case .pdf:
            data = ReportPDF.data(for: document)
        case .csv:
            data = Data(ReportCSV.text(
                for: document.report,
                projectName: document.projectName,
                language: document.language,
                calendar: .current
            ).utf8)
        }

        do {
            guard let data else { throw CocoaError(.fileWriteUnknown) }
            try data.write(to: url, options: .atomic)
            savedURL = url
            saveError = nil
        } catch {
            savedURL = nil
            saveError = "No se pudo guardar: \(error.localizedDescription)"
        }
    }
}

private struct PDFPreview: NSViewRepresentable {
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
