import Foundation
import Testing
import WorklogCore

@testable import Worklog

@MainActor
struct ReportViewModelTests {
    private func setUp(defaultRate: Decimal? = nil) throws -> (Sandbox, ReportViewModel, String) {
        var settings = WorkSettings(hasCompletedSetup: true)
        let key = settings.addProject(named: "Web/Panel").key
        settings.updateBilling { billing in
            billing.defaultRate = defaultRate
            billing.currency = "USD"
            billing.update(key) { $0.client = "Cliente" }
        }
        let sandbox = try Sandbox(settings: settings)
        let report = ReportViewModel(model: sandbox.makeModel())
        report.loadDefaults()
        return (sandbox, report, key)
    }

    @Test func aProjectWithARateStartsAsAProforma() throws {
        let (_, report, key) = try setUp(defaultRate: 30)

        report.select(key)

        #expect(report.kind == .proforma)
        #expect(report.rate == 30)
        #expect(report.client == "Cliente")
        #expect(!report.needsRate)
    }

    @Test func aProjectWithoutARateStartsAsAnHoursReport() throws {
        let (_, report, key) = try setUp()

        report.select(key)

        #expect(report.kind == .hours)
    }

    @Test func anHoursReportDoesNotChangeTheDefaultCurrency() throws {
        let (sandbox, report, key) = try setUp()
        report.select(key)
        report.language = .english
        report.currency = "GBP"

        report.rememberDefaults()

        let billing = try #require(try sandbox.savedSettings()).billingOrDefault
        #expect(billing.language == .english)
        #expect(billing.currency == "USD")
    }

    @Test func aRateEqualToTheGeneralOneIsNotCopiedToTheProject() throws {
        let (sandbox, report, key) = try setUp(defaultRate: 30)
        report.select(key)
        report.client = "Otro cliente"

        report.remember()

        let row = try #require(try sandbox.savedSettings()).billingOrDefault.rows[key]
        #expect(row?.rate == nil)
        #expect(row?.client == "Otro cliente")
    }

    @Test func theChosenTemplateIsRemembered() throws {
        let (sandbox, report, _) = try setUp()

        report.choose(.classic)

        #expect(try sandbox.savedSettings()?.billingOrDefault.template == .classic)
    }

    @Test func aCSVIsSavedUnderASafeName() throws {
        let (sandbox, report, key) = try setUp()
        report.select(key)
        let document = report.makeDocument()
        let name = report.fileName(for: .csv, document)
        let url = sandbox.files.settings.deletingLastPathComponent().appending(path: name)

        report.save(.csv, document, to: url)

        #expect(name.hasSuffix(".csv"))
        #expect(!name.contains("/"))
        #expect(report.savedURL == url)
        #expect(FileManager.default.fileExists(atPath: url.path))
    }
}
