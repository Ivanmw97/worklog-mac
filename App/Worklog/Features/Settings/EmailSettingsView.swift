import SwiftUI
import WorklogCore

struct EmailSettingsView: View {
    let model: AppModel

    var body: some View {
        Form {
            Section {
                if emails.isEmpty {
                    Text(model.isLoading ? "Leyendo repos…" : "No se han encontrado autores en tus repos.")
                        .foregroundStyle(.secondary)
                }

                ForEach(emails, id: \.self) { email in
                    Toggle(
                        isOn: Binding(
                            get: { model.settings.emails.contains(email) },
                            set: { setSelected(email, $0) }
                        )
                    ) {
                        Text(email)
                        Text("Commits: \(model.authors.first { $0.email == email }?.commitCount ?? 0)")
                    }
                }
            } header: {
                Text("Mis emails de Git")
            } footer: {
                Text("Solo cuentan los commits de los emails marcados.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .disabled(!model.canEdit)
    }

    // Un email marcado sigue en la lista aunque se excluya el repo donde aparecía.
    private var emails: [String] {
        let found = model.authors.map(\.email)
        return found + model.settings.emails.filter { !found.contains($0) }
    }

    private func setSelected(_ email: String, _ selected: Bool) {
        model.update { settings in
            settings.emails.removeAll { $0 == email }
            if selected {
                settings.emails.append(email)
            }
        }
    }
}
