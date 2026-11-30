import SwiftUI

extension View {
    /// Ocultar es reversible; borrar olvida la fila junto con las horas corregidas o añadidas.
    @MainActor
    func removalDialog(of key: Binding<String?>, in model: AppModel) -> some View {
        let title = "¿Quitar «\(key.wrappedValue.map { model.name(of: $0) } ?? "")»?"

        return confirmationDialog(
            title,
            isPresented: Binding(
                get: { key.wrappedValue != nil },
                set: { if !$0 { key.wrappedValue = nil } }
            ),
            titleVisibility: .visible,
            presenting: key.wrappedValue
        ) { removed in
            // De un proyecto ya eliminado solo quedan horas: no hay nada que ocultar.
            let isGone = removed.hasPrefix("project:") && model.settings.project(withKey: removed) == nil
            if !isGone, !model.settings.hiddenKeys.contains(removed) {
                Button("Ocultar") {
                    model.update { $0.setHidden(true, key: removed) }
                }
            }
            Button("Borrar con sus horas", role: .destructive) {
                model.delete(removed)
            }
            Button("Cancelar", role: .cancel) {}
        } message: { _ in
            Text(
                "Ocultar conserva las horas y se puede deshacer desde Ajustes. Borrar quita sus repos de la app y descarta las horas corregidas o añadidas. Tus carpetas y Git no se tocan."
            )
        }
    }
}
