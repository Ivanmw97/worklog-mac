import Foundation

public struct RowBilling: Codable, Sendable, Equatable {
    public var rate: Decimal?
    public var client: String?
    /// `nil` mientras el proyecto use el estilo general.
    public var style: DocumentStyle?

    public init(rate: Decimal? = nil, client: String? = nil, style: DocumentStyle? = nil) {
        self.rate = rate
        self.client = client
        self.style = style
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
    /// Estilo general; opcional para leer los ajustes anteriores.
    public var style: DocumentStyle?
    /// Por clave de fila, para que un repo suelto también pueda tener tarifa.
    public var rows: [String: RowBilling] = [:]

    public init() {}

    public var template: ReportTemplate {
        get { templateID.flatMap { ReportTemplate(rawValue: $0) } ?? .simple }
        set { templateID = newValue.rawValue }
    }

    public func style(of key: String) -> DocumentStyle {
        rows[key]?.style ?? style ?? DocumentStyle()
    }

    public func hasOwnStyle(_ key: String) -> Bool {
        rows[key]?.style != nil
    }

    /// Al activarlo, el proyecto parte del estilo general; al quitarlo, vuelve a él.
    public mutating func setOwnStyle(_ isOwn: Bool, for key: String) {
        let start = isOwn ? style(of: key) : nil
        update(key) { $0.style = start }
    }

    /// Cambia el estilo que esté usando el proyecto: el suyo o el general.
    public mutating func saveStyle(_ newStyle: DocumentStyle, for key: String) {
        if hasOwnStyle(key) {
            update(key) { $0.style = newStyle }
        } else {
            style = newStyle
        }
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
