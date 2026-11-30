import Foundation
import Testing

@testable import WorklogCore

private var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}

private func date(_ minute: Int) -> Date {
    Date(timeIntervalSince1970: TimeInterval(1_767_225_600 + minute * 60))
}

private func commit(_ minute: Int, subject: String = "feat: x") -> Commit {
    Commit(
        hash: "hash-\(minute)",
        repository: "app",
        authorEmail: "me@example.com",
        authorDate: date(minute),
        committerDate: date(minute),
        subject: subject
    )
}

private func entries(manual: [(start: Int, end: Int, activity: String)], commits: [Commit] = []) -> [DraftEntry] {
    var book = EntryBook()
    for hours in manual {
        book.save(
            nil,
            project: "app",
            start: date(hours.start),
            end: date(hours.end),
            activity: hours.activity,
            note: ""
        )
    }
    let sessions = SessionEstimator.sessions(from: commits, project: \.repository)
    return DraftBuilder.draft(sessions: sessions, stored: book.entries).entries
}

private func query(
    includesEstimates: Bool = false,
    detail: ReportDetail = .entries,
    rate: Decimal? = nil,
    taxPercent: Decimal? = nil
) -> ReportQuery {
    ReportQuery(
        project: "app",
        firstDay: date(0),
        lastDay: date(0),
        includesEstimates: includesEstimates,
        detail: detail,
        rate: rate,
        taxPercent: taxPercent
    )
}

private func report(_ entries: [DraftEntry], _ query: ReportQuery) -> WorkReport {
    WorkReport.make(from: entries, query: query, calendar: utc)
}

@Test func totalsAddUpTheRoundedLines() {
    let hours = entries(manual: [(0, 20, ""), (60, 80, ""), (120, 140, "")])
    let result = report(hours, query(rate: 10, taxPercent: 7))

    #expect(result.minutes == 60)
    #expect(result.subtotal == Decimal(string: "9.99"))
    #expect(result.tax == Decimal(string: "0.70"))
    #expect(result.total == Decimal(string: "10.69"))
}

@Test func withoutARateThereAreNoAmounts() {
    let result = report(entries(manual: [(0, 60, "")]), query(taxPercent: 7))

    #expect(result.subtotal == nil)
    #expect(result.total == nil)
    #expect(result.lines[0].amount == nil)
}

@Test func unreviewedEstimatesAreLeftOutUnlessAsked() {
    let hours = entries(manual: [(0, 60, "")], commits: [commit(600)])

    #expect(report(hours, query()).minutes == 60)
    #expect(report(hours, query()).omittedEstimateMinutes == 30)
    #expect(report(hours, query(includesEstimates: true)).minutes == 90)
}

@Test func onlyTheChosenDaysAndProjectCount() {
    let hours = entries(manual: [(0, 60, ""), (24 * 60, 25 * 60, ""), (-120, -60, "")])

    #expect(report(hours, query()).minutes == 60)
}

@Test func linesCanBeGroupedByActivity() {
    let hours = entries(manual: [(0, 60, "Diseño"), (90, 120, "Diseño"), (150, 180, "Pruebas")])
    let result = report(hours, query(detail: .activities, rate: 20))

    #expect(result.lines.map(\.activity) == ["Diseño", "Pruebas"])
    #expect(result.lines.map(\.minutes) == [90, 30])
    #expect(result.subtotal == 40)
}

@Test func overlappingHoursAreCountedInTheReport() {
    let result = report(entries(manual: [(0, 60, ""), (30, 90, "")]), query())

    #expect(result.overlappingEntries == 2)
}

@Test func overlapsUnderAMinuteAreIgnored() {
    var book = EntryBook()
    book.save(nil, project: "app", start: date(0), end: date(60).addingTimeInterval(40), note: "")
    book.save(nil, project: "app", start: date(60), end: date(90), note: "")

    let result = DraftBuilder.draft(sessions: [], stored: book.entries)

    #expect(result.entries.allSatisfy { $0.warnings.isEmpty && $0.overlapping.isEmpty })
}

@Test func everyOverlappingPairIsLinked() {
    let hours = entries(manual: [(0, 180, ""), (10, 40, ""), (60, 90, "")])

    #expect(hours.map(\.overlapping.count) == [2, 1, 1])
}

@Test func aBurstInTheMiddleOfASessionIsNotFlagged() {
    let commits = [commit(0), commit(60), commit(61), commit(62)]

    #expect(entries(manual: [], commits: commits)[0].warnings.isEmpty)
}

@Test func csvNeverStartsACellWithAFormula() {
    let hours = entries(manual: [], commits: [commit(600, subject: "=1+1")])
    var request = query(includesEstimates: true)
    request.includesCommits = true

    let csv = ReportCSV.text(
        for: report(hours, request),
        projectName: "app",
        language: .spanish,
        calendar: utc
    )

    #expect(csv.contains("\"'=1+1\""))
    #expect(csv.contains("\"0,50\""))
}

@Test func ratesAcceptCommaOrPointButNotThousands() {
    #expect(DecimalInput.parse("32,5") == Decimal(string: "32.5"))
    #expect(DecimalInput.parse(" 40 ") == 40)
    #expect(DecimalInput.parse("1.000") == nil)
    #expect(DecimalInput.parse("12a") == nil)
    #expect(DecimalInput.parse("-3") == nil)
}

@Test func theProjectRateWinsAndSettingsWithoutBillingStillLoad() throws {
    var settings = WorkSettings(repositoryPaths: ["/a"])
    let old = try JSONDecoder().decode(WorkSettings.self, from: JSONEncoder().encode(settings))
    #expect(old.billing == nil)

    settings.updateBilling {
        $0.defaultRate = 30
        $0.update("/a") { $0.rate = 45 }
    }
    #expect(settings.billingOrDefault.rate(of: "/a") == 45)
    #expect(settings.billingOrDefault.rate(of: "/b") == 30)

    settings.delete("/a")
    #expect(settings.billing?.rows.isEmpty == true)
}

@Test func theChosenTemplateIsRememberedAndAnUnknownOneFallsBack() throws {
    var billing = Billing()
    #expect(billing.template == .simple)

    billing.template = .classic
    let saved = try JSONDecoder().decode(Billing.self, from: JSONEncoder().encode(billing))
    #expect(saved.template == .classic)

    billing.templateID = "otro"
    #expect(billing.template == .simple)
}

@Test func aProjectStyleWinsOverTheGeneralOneUntilRemoved() {
    var billing = Billing()
    var general = DocumentStyle()
    general.footnote = "general"
    billing.saveStyle(general, for: "app")

    billing.setOwnStyle(true, for: "app")
    var own = billing.style(of: "app")
    #expect(own.footnote == "general")

    own.colorHex = "#1F6F50"
    billing.saveStyle(own, for: "app")
    #expect(billing.style(of: "app").colorHex == "#1F6F50")
    #expect(billing.style(of: "otro").colorHex == DocumentStyle.defaultColorHex)

    billing.setOwnStyle(false, for: "app")
    #expect(billing.style(of: "app") == general)
    #expect(billing.rows.isEmpty)
}

@Test func aStyleWithMissingOptionsKeepsTheInitialOnes() throws {
    let style = try JSONDecoder().decode(DocumentStyle.self, from: Data(#"{"showsLogo":false}"#.utf8))
    var expected = DocumentStyle()
    expected.showsLogo = false

    #expect(style == expected)
}

@Test func colorsRoundTripAndPickReadableText() {
    #expect(DocumentColor(hex: "#3C38A0")?.hex == "#3C38A0")
    #expect(DocumentColor(hex: "azul") == nil)
    #expect(DocumentColor(hex: "#3C38A0")?.prefersDarkText == false)
    #expect(DocumentColor(hex: "#FFE066")?.prefersDarkText == true)
}

@Test func theCurrentMonthEndsTodayAndThePreviousOneIsWhole() throws {
    let now = date(14 * 24 * 60 + 600)
    let current = try #require(ReportPeriod.thisMonth.days(now: now, calendar: utc))
    let previous = try #require(ReportPeriod.previousMonth.days(now: now, calendar: utc))

    #expect(current.lowerBound == date(0))
    #expect(current.upperBound == now)
    #expect(previous.lowerBound == date(-31 * 24 * 60))
    #expect(previous.upperBound == date(0).addingTimeInterval(-1))
    #expect(ReportPeriod.custom.days(now: now, calendar: utc) == nil)
}

@Test func chosenDatesAreRecognisedAsAPeriod() {
    let now = date(14 * 24 * 60)
    func period(_ first: Int, _ last: Int) -> ReportPeriod {
        ReportPeriod.matching(firstDay: date(first), lastDay: date(last), now: now, calendar: utc)
    }

    #expect(period(0, 14 * 24 * 60) == .thisMonth)
    #expect(period(-31 * 24 * 60, -60) == .previousMonth)
    #expect(period(0, 10 * 24 * 60) == .custom)
}
