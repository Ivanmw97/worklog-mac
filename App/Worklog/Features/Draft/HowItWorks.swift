import SwiftUI

struct HowItWorks: View {
    let close: () -> Void

    private static let steps: [(icon: String, title: String, text: String)] = [
        (
            "folder.badge.plus", "Di dónde trabajas",
            "Pulsa «Añadir carpeta o repo» en la barra lateral, o arrastra tu carpeta. Tus commits ya proponen horas."
        ),
        (
            "calendar", "Suma reuniones y más pistas",
            "En «Reuniones», en la barra lateral, conectas tu calendario. Otras fuentes están en Ajustes › Estimación."
        ),
        (
            "checkmark.circle", "Revisa el borrador",
            "Las horas son una propuesta. Ajusta la duración si no encaja o dalas por buenas."
        ),
        (
            "doc.richtext", "Entrega el informe",
            "Con «Informe…» obtienes un PDF o CSV. Las horas sin revisar no entran salvo que lo pidas."
        ),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Cómo funciona Worklog")
                .font(.title2.bold())
            ForEach(Self.steps, id: \.title) { step in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: step.icon)
                        .font(.title2)
                        .frame(width: 30)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(step.title)
                            .font(.headline)
                        Text(step.text)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            Button("Entendido", action: close)
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(24)
        .frame(width: 440)
    }
}
