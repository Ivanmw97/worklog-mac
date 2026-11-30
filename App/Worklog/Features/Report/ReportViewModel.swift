import Foundation
import Observation
import WorklogCore

/// Con qué proyecto y mes abrir la ventana del informe.
struct ReportPreset: Equatable {
    let project: String?
    let month: Date
}

enum ReportKind {
    case hours, proforma
}

enum ReportTab {
    case content, money, appearance
}

enum ExportFormat {
    case pdf, csv
}

/// Lo que se está preparando en la ventana del informe y las reglas que se le aplican.
@MainActor
@Observable
final class ReportViewModel {
    let model: AppModel

    private(set) var project = ""
    var firstDay = Date.now
    var lastDay = Date.now
    var kind = ReportKind.hours
    var rate: Decimal?
    var client = ""
    var taxName = ""
    var taxPercent: Decimal?
    var currency = "EUR"
    var language = ReportLanguage.spanish
    private(set) var template = ReportTemplate.simple
    var detail = ReportDetail.entries
    var includesEstimates = false
    var includesCommits = false
    // Obliga a los campos numéricos a releer su valor al cambiar de proyecto.
    private(set) var loads = 0
    private var hasDates = false
    private var isCustomPeriod = false
    var tab = ReportTab.content
    private(set) var savedURL: URL?
    private(set) var saveError: String?

    init(model: AppModel) {
        self.model = model
    }

    var period: ReportPeriod {
        get {
            if isCustomPeriod { return .custom }
            return ReportPeriod.matching(firstDay: firstDay, lastDay: lastDay, now: .now, calendar: .current)
        }
        set {
            isCustomPeriod = newValue == .custom
            guard let days = newValue.days(now: .now, calendar: .current) else { return }
            firstDay = days.lowerBound
            lastDay = days.upperBound
        }
    }

    var needsRate: Bool {
        kind == .proforma && rate == nil
    }

    var differsFromProject: Bool {
        let billing = model.settings.billingOrDefault
        return client != billing.client(of: project) || (kind == .proforma && rate != billing.rate(of: project))
    }

    var differsFromDefaults: Bool {
        let billing = model.settings.billingOrDefault
        if language != billing.language { return true }
        guard kind == .proforma else { return false }
        return currency != billing.currency || taxName != billing.taxName || taxPercent != billing.taxPercent
    }

    func summary(_ document: ReportDocument) -> String {
        let hours = TimeInterval(document.report.minutes * 60).hoursText
        guard let total = document.report.total else { return hours }
        return "\(hours) · \(total.formatted(.currency(code: document.currency)))"
    }

    func emptyExplanation(_ report: WorkReport) -> String {
        if project.isEmpty { return "Aquí verás el documento antes de guardarlo." }
        if report.omittedEstimateMinutes > 0 {
            return "Solo hay estimaciones sin revisar. Dalas por buenas en la ventana de horas o actívalas aquí."
        }
        return "Prueba con otras fechas."
    }

    func makeDocument() -> ReportDocument {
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

    func loadDefaults() {
        let billing = model.settings.billingOrDefault
        currency = billing.currency
        language = billing.language
        template = billing.template
        taxName = billing.taxName
        taxPercent = billing.taxPercent
        loads += 1
    }

    func applyPreset() {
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

    func select(_ key: String) {
        let billing = model.settings.billingOrDefault
        project = key
        client = billing.client(of: key)
        rate = billing.rate(of: key)
        kind = rate == nil ? .hours : .proforma
        savedURL = nil
        saveError = nil
        loads += 1
    }

    func choose(_ option: ReportTemplate) {
        template = option
        model.update { $0.updateBilling { $0.template = option } }
    }

    func rememberDefaults() {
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

    func remember() {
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

    func fileName(for format: ExportFormat, _ document: ReportDocument) -> String {
        let month = document.firstDay.formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
        let name = "\(document.title) \(document.projectName) \(month)"
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        return "\(name).\(format == .pdf ? "pdf" : "csv")"
    }

    func save(_ format: ExportFormat, _ document: ReportDocument, to url: URL) {
        let data: Data?
        switch format {
        case .pdf:
            data = ReportPDF.data(for: document)
        case .csv:
            data = Data(
                ReportCSV.text(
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
