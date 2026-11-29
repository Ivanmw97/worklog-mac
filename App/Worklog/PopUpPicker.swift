import AppKit
import SwiftUI

/// El `Picker` de menú se ajusta a su texto; este botón nativo ocupa el ancho que se le dé.
struct PopUpPicker: NSViewRepresentable {
    struct Option: Equatable {
        let value: String
        let title: String
    }

    let label: String
    @Binding var selection: String
    let options: [Option]

    @MainActor
    final class Coordinator: NSObject {
        var parent: PopUpPicker
        var shown: [Option] = []

        init(_ parent: PopUpPicker) {
            self.parent = parent
        }

        @objc func choose(_ button: NSPopUpButton) {
            let index = button.indexOfSelectedItem
            guard shown.indices.contains(index) else { return }
            parent.selection = shown[index].value
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSPopUpButton {
        let button = NSPopUpButton(frame: .zero, pullsDown: false)
        button.controlSize = .large
        button.target = context.coordinator
        button.action = #selector(Coordinator.choose(_:))
        button.setAccessibilityLabel(label)
        button.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return button
    }

    func updateNSView(_ button: NSPopUpButton, context: Context) {
        context.coordinator.parent = self
        if context.coordinator.shown != options {
            context.coordinator.shown = options
            button.removeAllItems()
            // Se añaden al menú porque `addItem(withTitle:)` descarta los nombres repetidos.
            for option in options {
                button.menu?.addItem(NSMenuItem(title: option.title, action: nil, keyEquivalent: ""))
            }
        }
        button.selectItem(at: options.firstIndex { $0.value == selection } ?? 0)
        button.isEnabled = context.environment.isEnabled
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSPopUpButton, context: Context) -> CGSize? {
        let natural = nsView.intrinsicContentSize
        let proposed = proposal.width.flatMap { $0.isFinite ? $0 : nil }
        return CGSize(width: proposed ?? natural.width, height: natural.height)
    }
}
