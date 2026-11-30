import Foundation

public struct ReportStrings: Sendable {
    public let reportTitle: String
    public let proformaTitle: String
    public let disclaimer: String
    public let from: String
    public let client: String
    public let project: String
    public let period: String
    public let issued: String
    public let date: String
    public let description: String
    public let hours: String
    public let amount: String
    public let rate: String
    public let subtotal: String
    public let tax: String
    public let total: String
    public let totalHours: String
    public let work: String
    public let badge: String
    public let to: String
    public let workDone: String
    // En el mismo orden que `ReportLanguage.commonActivities`.
    let activities: [String]
}

/// Idioma del documento. No cambia qué impuestos o requisitos legales se aplican.
public enum ReportLanguage: String, Codable, Sendable, CaseIterable {
    case spanish, english, french, portuguese, italian

    public static let commonActivities = [
        "Desarrollo", "Investigación", "Diseño", "Reunión", "Documentación", "Pruebas",
    ]

    public var localeIdentifier: String {
        switch self {
        case .spanish: "es_ES"
        case .english: "en_GB"
        case .french: "fr_FR"
        case .portuguese: "pt_PT"
        case .italian: "it_IT"
        }
    }

    public var name: String {
        switch self {
        case .spanish: "Español"
        case .english: "English"
        case .french: "Français"
        case .portuguese: "Português"
        case .italian: "Italiano"
        }
    }

    /// Traduce los tipos de trabajo de la lista; los escritos a mano se dejan igual.
    public func activityName(_ activity: String) -> String {
        guard let index = Self.commonActivities.firstIndex(of: activity) else { return activity }
        return strings.activities[index]
    }

    public var strings: ReportStrings {
        switch self {
        case .spanish:
            ReportStrings(
                reportTitle: "Informe de trabajo",
                proformaTitle: "Proforma",
                disclaimer: "Este documento no es una factura.",
                from: "De",
                client: "Cliente",
                project: "Proyecto",
                period: "Periodo",
                issued: "Fecha de emisión",
                date: "Fecha",
                description: "Descripción",
                hours: "Horas",
                amount: "Importe",
                rate: "Tarifa por hora",
                subtotal: "Base",
                tax: "Impuesto",
                total: "Total",
                totalHours: "Total de horas",
                work: "Trabajo",
                badge: "No es una factura",
                to: "Para",
                workDone: "Trabajo realizado",
                activities: ["Desarrollo", "Investigación", "Diseño", "Reunión", "Documentación", "Pruebas"]
            )
        case .english:
            ReportStrings(
                reportTitle: "Work report",
                proformaTitle: "Pro forma",
                disclaimer: "This document is not an invoice.",
                from: "From",
                client: "Client",
                project: "Project",
                period: "Period",
                issued: "Issue date",
                date: "Date",
                description: "Description",
                hours: "Hours",
                amount: "Amount",
                rate: "Hourly rate",
                subtotal: "Subtotal",
                tax: "Tax",
                total: "Total",
                totalHours: "Total hours",
                work: "Work",
                badge: "Not an invoice",
                to: "To",
                workDone: "Work done",
                activities: ["Development", "Research", "Design", "Meeting", "Documentation", "Testing"]
            )
        case .french:
            ReportStrings(
                reportTitle: "Rapport d’activité",
                proformaTitle: "Pro forma",
                disclaimer: "Ce document n’est pas une facture.",
                from: "De",
                client: "Client",
                project: "Projet",
                period: "Période",
                issued: "Date d’émission",
                date: "Date",
                description: "Description",
                hours: "Heures",
                amount: "Montant",
                rate: "Taux horaire",
                subtotal: "Sous-total",
                tax: "Taxe",
                total: "Total",
                totalHours: "Total des heures",
                work: "Travail",
                badge: "Pas une facture",
                to: "À",
                workDone: "Travail réalisé",
                activities: ["Développement", "Recherche", "Design", "Réunion", "Documentation", "Tests"]
            )
        case .portuguese:
            ReportStrings(
                reportTitle: "Relatório de trabalho",
                proformaTitle: "Pró-forma",
                disclaimer: "Este documento não é uma fatura.",
                from: "De",
                client: "Cliente",
                project: "Projeto",
                period: "Período",
                issued: "Data de emissão",
                date: "Data",
                description: "Descrição",
                hours: "Horas",
                amount: "Valor",
                rate: "Preço por hora",
                subtotal: "Subtotal",
                tax: "Imposto",
                total: "Total",
                totalHours: "Total de horas",
                work: "Trabalho",
                badge: "Não é uma fatura",
                to: "Para",
                workDone: "Trabalho realizado",
                activities: ["Desenvolvimento", "Investigação", "Design", "Reunião", "Documentação", "Testes"]
            )
        case .italian:
            ReportStrings(
                reportTitle: "Rapporto di lavoro",
                proformaTitle: "Proforma",
                disclaimer: "Questo documento non è una fattura.",
                from: "Da",
                client: "Cliente",
                project: "Progetto",
                period: "Periodo",
                issued: "Data di emissione",
                date: "Data",
                description: "Descrizione",
                hours: "Ore",
                amount: "Importo",
                rate: "Tariffa oraria",
                subtotal: "Imponibile",
                tax: "Imposta",
                total: "Totale",
                totalHours: "Ore totali",
                work: "Lavoro",
                badge: "Non è una fattura",
                to: "A",
                workDone: "Lavoro svolto",
                activities: ["Sviluppo", "Ricerca", "Design", "Riunione", "Documentazione", "Test"]
            )
        }
    }
}
