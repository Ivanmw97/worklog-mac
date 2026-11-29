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
    @State private var savedURL: URL?
    @State private var saveError: String?

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let document = makeDocument()

        HStack(spacing: 0) {
            VStack(spacing: 0) {
                form
                Divider()
                footer(document)
            }
            .frame(width: 360)

            Divider()

            if project.isEmpty || document.report.lines.isEmpty {
                ContentUnavailableView(
                    project.isEmpty ? "Elige un proyecto" : "No hay horas que incluir",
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

    private var form: some View {
        Form {
            contentSection
            documentSection
            ReportStyleSection(model: model, project: project, template: template, isProforma: kind == .proforma)
        }
        .formStyle(.grouped)
    }

    private var contentSection: some View {
        Section("Qué incluir") {
            Picker("Proyecto", selection: Binding(get: { project }, set: { select($0) })) {
                Text("Elige un proyecto").tag("")
                ForEach(model.settings.keys, id: \.self) { key in
                    Text(model.name(of: key)).tag(key)
                }
            }
            DatePicker("Desde", selection: $firstDay, displayedComponents: .date)
            DatePicker("Hasta", selection: $lastDay, displayedComponents: .date)
            Toggle("Incluir estimaciones sin revisar", isOn: $includesEstimates)
            Toggle("Mostrar mensajes de commit", isOn: $includesCommits)
            if includesCommits {
                Text("Revísalos: pueden contener información que no quieras enviar.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            Picker("Detalle", selection: $detail) {
                Text("Cada entrada").tag(ReportDetail.entries)
                Text("Por tipo de trabajo").tag(ReportDetail.activities)
            }
        }
    }

    private var documentSection: some View {
        Section("Documento") {
            Picker("Tipo", selection: $kind) {
                Text("Informe de horas").tag(ReportKind.hours)
                Text("Proforma con importes").tag(ReportKind.proforma)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            Picker("Diseño", selection: Binding(get: { template }, set: { choose($0) })) {
                ForEach(ReportTemplate.allCases, id: \.self) { option in
                    Text(option.name).tag(option)
                }
            }

            if kind == .proforma {
                DecimalField("Tarifa por hora", prompt: "Obligatoria", value: $rate)
                    .id("rate-\(loads)")
                Picker("Moneda", selection: $currency) {
                    ForEach(Currencies.common, id: \.self) { code in
                        Text(code).tag(code)
                    }
                }
                TextField("Impuesto", text: $taxName, prompt: Text("Nombre (opcional)"))
                DecimalField("Porcentaje", prompt: "Sin impuesto", value: $taxPercent)
                    .id("tax-\(loads)")
                Text("La proforma se marca como «no es una factura».")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Picker("Idioma", selection: $language) {
                ForEach(ReportLanguage.allCases, id: \.self) { option in
                    Text(option.name).tag(option)
                }
            }
            TextField("Cliente", text: $client, prompt: Text("Nombre y datos"), axis: .vertical)
                .lineLimit(2 ... 6)

            if !project.isEmpty && differsFromProject {
                Button("Recordar cliente y tarifa en este proyecto", action: remember)
                    .disabled(!model.canEdit)
            }
            Button(model.settings.billingOrDefault.issuer.isEmpty ? "Añadir tus datos y logo…" : "Cambiar tus datos y logo…") {
                openWindow(id: SettingsView.windowID)
            }
        }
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
            }

            HStack {
                Button("Guardar PDF…") { export(.pdf, document) }
                    .buttonStyle(.borderedProminent)
                Button("Guardar CSV…") { export(.csv, document) }
            }
            .controlSize(.large)
            .disabled(project.isEmpty || report.lines.isEmpty || needsRate)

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
        .padding(14)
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
        let month = preset?.month ?? .now
        guard let interval = Calendar.current.dateInterval(of: .month, for: month) else { return }
        // Sin petición nueva, la ventana conserva lo que ya tenía.
        if preset == nil && hasDates { return }
        hasDates = true
        firstDay = interval.start
        lastDay = interval.contains(.now) ? .now : interval.end.addingTimeInterval(-1)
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
        return view
    }

    func updateNSView(_ view: PDFView, context: Context) {
        guard context.coordinator.shown != document else { return }
        context.coordinator.shown = document
        view.document = ReportPDF.data(for: document).flatMap { PDFDocument(data: $0) }
    }
}
