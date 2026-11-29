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
                .frame(minWidth: 760, minHeight: 480)
        }
        .defaultSize(width: 900, height: 600)
    }
}
