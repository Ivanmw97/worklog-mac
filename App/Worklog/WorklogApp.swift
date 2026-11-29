import SwiftUI

@main
struct WorklogApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        MenuBarExtra("Worklog", systemImage: "clock") {
            MenuView(model: model)
        }
        .menuBarExtraStyle(.window)

        Window("Borrador de horas", id: DraftView.windowID) {
            DraftView(model: model)
                .frame(minWidth: 900, minHeight: 520)
        }
        .defaultSize(width: 1100, height: 700)
    }
}
