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
        Section("Apariencia") {
            if !project.isEmpty {
                Toggle("Estilo propio para este proyecto", isOn: ownStyle)
            }
            Text(scope)
                .font(.caption)
                .foregroundStyle(.secondary)

            if template == .classic {
                colors
            } else {
                Text("El diseño Sencillo es en blanco y negro. Elige Clásico para usar un color.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Toggle("Mostrar logo", isOn: binding(\.showsLogo))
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
            .lineLimit(2 ... 6)
        }
        .disabled(!model.canEdit)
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

    private var scope: String {
        if model.settings.billingOrDefault.hasOwnStyle(project) {
            return "Estos cambios solo afectan a este proyecto. Si lo desactivas, se pierden y vuelve al estilo general."
        }
        return "Estos cambios son el estilo general: afectan a todos los proyectos sin estilo propio."
    }

    private var ownStyle: Binding<Bool> {
        Binding(
            get: { model.settings.billingOrDefault.hasOwnStyle(project) },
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

    private func binding<Value: Sendable>(_ keyPath: WritableKeyPath<DocumentStyle, Value> & Sendable) -> Binding<Value> {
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
