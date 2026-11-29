import SwiftUI

struct SetupView: View {
    private enum Step: Int, CaseIterable {
        case repositories, emails, projects

        var title: String {
            switch self {
            case .repositories: "Elige tus repos"
            case .emails: "¿Cuáles son tus emails?"
            case .projects: "Revisa tus proyectos"
            }
        }
    }

    let model: AppModel

    @State private var step = Step.repositories

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Paso \(step.rawValue + 1) de \(Step.allCases.count)")
                    .foregroundStyle(.secondary)
                Text(step.title)
                    .font(.title.bold())
            }

            if let error = model.savingError {
                Label(error, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
            }

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack {
                if let previous = Step(rawValue: step.rawValue - 1) {
                    Button("Atrás") { step = previous }
                }
                Spacer()
                if step == .repositories {
                    Text("Repos añadidos: \(model.settings.repositories.count)")
                        .foregroundStyle(.secondary)
                }
                Button(step == .projects ? "Ver mis horas" : "Continuar", action: advance)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canAdvance)
            }
            .controlSize(.large)
        }
        .padding(28)
        .frame(maxWidth: 860)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case .repositories: RepoPicker(model: model)
        case .emails: EmailSettingsView(model: model)
        case .projects: ProjectSettingsView(model: model)
        }
    }

    private var canAdvance: Bool {
        switch step {
        case .repositories: !model.settings.repositories.isEmpty
        case .emails: !model.settings.emails.isEmpty
        case .projects: true
        }
    }

    private func advance() {
        if let next = Step(rawValue: step.rawValue + 1) {
            step = next
        } else {
            model.update { $0.hasCompletedSetup = true }
        }
    }
}
