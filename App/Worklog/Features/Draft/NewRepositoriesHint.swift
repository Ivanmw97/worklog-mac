import SwiftUI

/// Pregunta por los repos aparecidos en las carpetas raíz: ninguno se cuenta sin permiso.
struct NewRepositoriesHint: View {
    let model: AppModel

    @State private var isReviewing = false

    var body: some View {
        let found = model.newRepositories
        if !found.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Label("Repos nuevos en tus carpetas: \(found.count)", systemImage: "folder.badge.questionmark")
                Button("Revisar") { isReviewing = true }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(Color.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            .popover(isPresented: $isReviewing) {
                review(found)
            }
        }
    }

    private func review(_ found: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(found, id: \.self) { path in
                        HStack {
                            Text((path as NSString).abbreviatingWithTildeInPath)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .help(path)
                            Spacer()
                            Button("Añadir") { model.update { $0.add(paths: [path]) } }
                            Button("Ignorar") { model.update { $0.dismiss([path]) } }
                        }
                    }
                }
            }
        }
        .padding(14)
        .frame(width: 460, height: 260)
        .disabled(!model.canEdit)
    }
}
