/// Cambia el aspecto del PDF, no sus horas ni sus importes.
public enum ReportTemplate: String, Sendable, CaseIterable {
    case simple, classic

    public var name: String {
        switch self {
        case .simple: "Sencillo"
        case .classic: "Clásico"
        }
    }
}
