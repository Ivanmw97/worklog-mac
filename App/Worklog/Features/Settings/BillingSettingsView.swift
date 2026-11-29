import AppKit
import SwiftUI
import UniformTypeIdentifiers
import WorklogCore

enum Currencies {
    static let common = ["EUR", "USD", "GBP", "SEK", "CHF"]
}

extension AppModel {
    func chooseLogo() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        if panel.runModal() == .OK, let url = panel.url {
            update { $0.updateBilling { $0.logoPath = url.path } }
        }
    }
}

struct BillingSettingsView: View {
    let model: AppModel

    var body: some View {
        Form {
            Section {
                TextEditor(text: binding(\.issuer))
                    .font(.body)
                    .frame(minHeight: 90)
                    .accessibilityLabel("Tus datos")
                logo
            } header: {
                Text("Tus datos")
            } footer: {
                Text("Salen tal cual en el PDF: nombre, identificación fiscal, dirección, email…")
                    .foregroundStyle(.secondary)
            }

            Section {
                DecimalField("Tarifa general por hora", prompt: "Sin tarifa", value: binding(\.defaultRate))
                Picker("Moneda", selection: binding(\.currency)) {
                    ForEach(Currencies.common, id: \.self) { code in
                        Text(code).tag(code)
                    }
                }
                Picker("Idioma del PDF", selection: binding(\.language)) {
                    ForEach(ReportLanguage.allCases, id: \.self) { language in
                        Text(language.name).tag(language)
                    }
                }
            } header: {
                Text("Tarifa")
            } footer: {
                Text("Cada proyecto puede tener su propia tarifa en «Proyectos».")
                    .foregroundStyle(.secondary)
            }

            Section {
                TextField("Nombre del impuesto", text: binding(\.taxName), prompt: Text("Por ejemplo, IGIC o IVA"))
                DecimalField("Porcentaje", prompt: "Sin impuesto", value: binding(\.taxPercent))
            } header: {
                Text("Impuesto en la proforma (opcional)")
            } footer: {
                Text("La app no sabe qué impuesto te corresponde: solo aplica el porcentaje que escribas.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .disabled(!model.canEdit)
    }

    @ViewBuilder
    private var logo: some View {
        let path = model.settings.billingOrDefault.logoPath

        LabeledContent("Logo (opcional)") {
            HStack {
                if let path {
                    if let image = NSImage(contentsOfFile: path) {
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 90, maxHeight: 32)
                    } else {
                        Text("No se encuentra el archivo")
                            .foregroundStyle(.red)
                    }
                    Button("Quitar") { setLogo(nil) }
                }
                Button("Elegir…") { model.chooseLogo() }
            }
        }
    }

    private func setLogo(_ path: String?) {
        model.update { $0.updateBilling { $0.logoPath = path } }
    }

    private func binding<Value: Sendable>(_ keyPath: WritableKeyPath<Billing, Value> & Sendable) -> Binding<Value> {
        Binding(
            get: { model.settings.billingOrDefault[keyPath: keyPath] },
            set: { value in model.update { $0.updateBilling { $0[keyPath: keyPath] = value } } }
        )
    }
}
