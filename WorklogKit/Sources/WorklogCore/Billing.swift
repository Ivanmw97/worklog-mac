import Foundation

public struct RowBilling: Codable, Sendable, Equatable {
    public var rate: Decimal?
    public var client: String?

    public init(rate: Decimal? = nil, client: String? = nil) {
        self.rate = rate
        self.client = client
    }
}

public struct Billing: Codable, Sendable, Equatable {
    public var defaultRate: Decimal?
    public var currency = "EUR"
    public var language = ReportLanguage.spanish
    public var taxName = ""
    public var taxPercent: Decimal?
    public var issuer = ""
    public var logoPath: String?
    // Opcional y como texto: así se leen los ajustes anteriores y los de un diseño que no exista aquí.
    public var templateID: String?
    /// Por clave de fila, para que un repo suelto también pueda tener tarifa.
    public var rows: [String: RowBilling] = [:]

    public init() {}

    public var template: ReportTemplate {
        get { templateID.flatMap { ReportTemplate(rawValue: $0) } ?? .simple }
        set { templateID = newValue.rawValue }
    }

    public func rate(of key: String) -> Decimal? {
        rows[key]?.rate ?? defaultRate
    }

    public func client(of key: String) -> String {
        rows[key]?.client ?? ""
    }

    public mutating func update(_ key: String, _ change: (inout RowBilling) -> Void) {
        var row = rows[key] ?? RowBilling()
        change(&row)
        if row.client?.isEmpty == true {
            row.client = nil
        }
        rows[key] = row == RowBilling() ? nil : row
    }
}

public enum DecimalInput {
    /// Admite coma o punto y hasta dos decimales; así «1.000» no se toma como 1.
    public static func parse(_ text: String) -> Decimal? {
        let cleaned = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        let parts = cleaned.split(separator: ".", omittingEmptySubsequences: false)
        let areDigits = parts.allSatisfy { part in
            !part.isEmpty && part.allSatisfy { $0.isASCII && $0.isNumber }
        }
        guard areDigits, parts.count == 1 || (parts.count == 2 && parts[1].count <= 2) else { return nil }
        return Decimal(string: cleaned, locale: Locale(identifier: "en_US_POSIX"))
    }
}
