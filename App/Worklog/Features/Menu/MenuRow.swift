import SwiftUI

/// Fila que ocupa todo el ancho y se resalta al pasar el ratón; rellena, hace de botón centrado.
struct MenuRow<Content: View>: View {
    private let isFilled: Bool
    private let perform: @MainActor () -> Void
    private let label: Content

    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled

    init(
        isFilled: Bool = false,
        perform: @escaping @MainActor () -> Void,
        @ViewBuilder label: () -> Content
    ) {
        self.isFilled = isFilled
        self.perform = perform
        self.label = label()
    }

    var body: some View {
        Button(action: perform) {
            HStack(spacing: 8) { label }
                .padding(.horizontal, 6)
                .padding(.vertical, isFilled ? 8 : 5)
                .frame(maxWidth: .infinity, alignment: isFilled ? .center : .leading)
                .background(
                    Color.primary.opacity(backgroundOpacity),
                    in: RoundedRectangle(cornerRadius: isFilled ? 8 : 6)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.5)
        .onHover { isHovered = $0 }
    }

    private var backgroundOpacity: Double {
        let base = isFilled ? 0.08 : 0
        return isHovered && isEnabled ? base + 0.08 : base
    }
}
