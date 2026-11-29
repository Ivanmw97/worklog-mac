import Foundation

/// Color en sRGB, sin depender de ningún framework de interfaz.
public struct DocumentColor: Sendable, Equatable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = min(max(red, 0), 1)
        self.green = min(max(green, 0), 1)
        self.blue = min(max(blue, 0), 1)
    }

    public init?(hex: String) {
        let digits = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard digits.count == 6, digits.allSatisfy(\.isHexDigit), let value = Int(digits, radix: 16) else {
            return nil
        }
        self.init(
            red: Double(value >> 16 & 0xFF) / 255,
            green: Double(value >> 8 & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    public var hex: String {
        let parts = [red, green, blue].map { Int(($0 * 255).rounded()) }
        return String(format: "#%02X%02X%02X", parts[0], parts[1], parts[2])
    }

    /// Versión muy clara para fondos sobre los que se escribe en oscuro.
    public var tint: DocumentColor {
        func lighten(_ value: Double) -> Double { 1 - (1 - value) * 0.08 }
        return DocumentColor(red: lighten(red), green: lighten(green), blue: lighten(blue))
    }

    /// Contraste con el blanco según WCAG, de 1 a 21.
    public var contrastWithWhite: Double {
        1.05 / (luminance + 0.05)
    }

    public var prefersDarkText: Bool {
        (luminance + 0.05) / 0.05 > contrastWithWhite
    }

    private var luminance: Double {
        func linear(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }
}

/// Qué se ve en el PDF y cómo. No altera horas ni importes.
public struct DocumentStyle: Codable, Sendable, Equatable {
    public static let defaultColorHex = "#3C38A0"

    public var colorHex = DocumentStyle.defaultColorHex
    public var showsLogo = true
    public var showsIssueDate = true
    public var showsRate = true
    public var showsLineAmounts = true
    public var footnote = ""

    public init() {}

    // Lo que falte toma su valor inicial, para que añadir opciones no invalide los ajustes guardados.
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let initial = DocumentStyle()
        colorHex = try values.decodeIfPresent(String.self, forKey: .colorHex) ?? initial.colorHex
        showsLogo = try values.decodeIfPresent(Bool.self, forKey: .showsLogo) ?? initial.showsLogo
        showsIssueDate = try values.decodeIfPresent(Bool.self, forKey: .showsIssueDate) ?? initial.showsIssueDate
        showsRate = try values.decodeIfPresent(Bool.self, forKey: .showsRate) ?? initial.showsRate
        showsLineAmounts = try values.decodeIfPresent(Bool.self, forKey: .showsLineAmounts) ?? initial.showsLineAmounts
        footnote = try values.decodeIfPresent(String.self, forKey: .footnote) ?? initial.footnote
    }

    public var color: DocumentColor {
        DocumentColor(hex: colorHex) ?? DocumentColor(red: 60 / 255, green: 56 / 255, blue: 160 / 255)
    }
}
