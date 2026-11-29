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
                .frame(minWidth: 680, minHeight: 460)
        }
        .defaultSize(width: 1100, height: 700)

        Window("Ajustes", id: SettingsView.windowID) {
            SettingsView(model: model)
                .frame(minWidth: 560, minHeight: 420)
        }
        .defaultSize(width: 760, height: 560)
    }
}
