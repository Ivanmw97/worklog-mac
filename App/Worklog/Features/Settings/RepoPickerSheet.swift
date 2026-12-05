import SwiftUI

struct RepoPickerSheet: View {
    let model: AppModel
    var folders: [URL] = []
    let close: @MainActor () -> Void

    var body: some View {
        VStack(spacing: 12) {
            RepoPicker(model: model, initialFolders: folders)
            Button("Listo", action: close)
                .keyboardShortcut(.defaultAction)
        }
        .padding()
        .frame(width: 520, height: 460)
    }
}
