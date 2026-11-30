import AppKit
import SwiftUI
import WorklogCore

/// Apariencia del PDF. Los cambios se guardan al momento, en el estilo general o en el del proyecto.
struct ReportStyleSection: View {
    private struct Preset: Identifiable {
        let name: String
        let hex: String
        var id: String { hex }
    }

    private static let presets = [
        Preset(name: "Índigo", hex: DocumentStyle.defaultColorHex),
        Preset(name: "Azul", hex: "#1D5FA8"),
        Preset(name: "Verde", hex: "#1F6F50"),
        Preset(name: "Granate", hex: "#8C2F39"),
        Preset(name: "Naranja", hex: "#B4530A"),
        Preset(name: "Grafito", hex: "#33363D"),
    ]

    let model: AppModel
    let project: String
    let template: ReportTemplate
    let isProforma: Bool

    var body: some View {
        Section {
            // La explicación va junto al interruptor: al pie de la sección queda fuera de la vista.
            if !project.isEmpty {
                Toggle(isOn: ownStyle) {
                    Text("Personalizar solo «\(model.name(of: project))»")
                    Text(scope)
                }
            } else {
                Text(scope)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if template == .classic {
                colors
            } else {
                Text("El diseño Sencillo es en blanco y negro. Elige Clásico para usar un color.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            logo
            Toggle("Mostrar fecha de emisión", isOn: binding(\.showsIssueDate))
            if isProforma {
                Toggle("Mostrar tarifa por hora", isOn: binding(\.showsRate))
                Toggle("Mostrar importe de cada línea", isOn: binding(\.showsLineAmounts))
            }
            TextField(
                "Nota final",
                text: binding(\.footnote),
                prompt: Text("Condiciones, agradecimiento…"),
                axis: .vertical
            )
            .lineLimit(2...6)
        } header: {
            Text(hasOwnStyle ? "Estilo de este proyecto" : "Estilo general")
        } footer: {
            Text("No cambia el diseño, el cliente ni la tarifa. El archivo del logo es común a todos.")
                .foregroundStyle(.secondary)
        }
        .disabled(!model.canEdit)
    }

    private var logo: some View {
        LabeledContent("Mostrar logo") {
            HStack(spacing: 10) {
                Button(model.settings.billingOrDefault.logoPath == nil ? "Elegir logo…" : "Cambiar logo…") {
                    model.chooseLogo()
                }
                .buttonStyle(.link)
                Toggle("Mostrar logo", isOn: binding(\.showsLogo))
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
        }
    }

    @ViewBuilder
    private var colors: some View {
        LabeledContent("Color") {
            HStack(spacing: 6) {
                ForEach(Self.presets) { preset in
                    swatch(preset.name, preset.hex)
                }
            }
        }
        ColorPicker("Otro color", selection: customColor, supportsOpacity: false)
    }

    private func swatch(_ name: String, _ hex: String) -> some View {
        let isSelected = style.colorHex == hex

        return Button {
            change { $0.colorHex = hex }
        } label: {
            Circle()
                .fill(DocumentColor(hex: hex).map { Color(nsColor: NSColor($0)) } ?? .clear)
                .frame(width: 18, height: 18)
                .padding(2)
                .overlay(Circle().strokeBorder(Color.primary, lineWidth: isSelected ? 2 : 0))
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var style: DocumentStyle {
        model.settings.billingOrDefault.style(of: project)
    }

    private var hasOwnStyle: Bool {
        model.settings.billingOrDefault.hasOwnStyle(project)
    }

    private var scope: String {
        hasOwnStyle
            ? "Lo de abajo solo afecta a este proyecto. Si lo desactivas, se pierde y vuelve al estilo general."
            : "Ahora lo de abajo, incluida la nota, vale para todos los proyectos sin estilo propio."
    }

    private var ownStyle: Binding<Bool> {
        Binding(
            get: { hasOwnStyle },
            set: { isOwn in model.update { $0.updateBilling { $0.setOwnStyle(isOwn, for: project) } } }
        )
    }

    private var customColor: Binding<Color> {
        Binding(
            get: { Color(nsColor: NSColor(style.color)) },
            set: { color in
                guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return }
                let chosen = DocumentColor(
                    red: rgb.redComponent,
                    green: rgb.greenComponent,
                    blue: rgb.blueComponent
                )
                change { $0.colorHex = chosen.hex }
            }
        )
    }

    private func binding<Value: Sendable>(_ keyPath: WritableKeyPath<DocumentStyle, Value> & Sendable) -> Binding<Value>
    {
        Binding(
            get: { style[keyPath: keyPath] },
            set: { value in change { $0[keyPath: keyPath] = value } }
        )
    }

    private func change(_ apply: (inout DocumentStyle) -> Void) {
        var changed = style
        apply(&changed)
        let key = project
        model.update { $0.updateBilling { $0.saveStyle(changed, for: key) } }
    }
}
