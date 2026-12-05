import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    // Al cerrar la ventana debe seguir en la barra de menús, con el cronómetro en marcha.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}

@main
struct WorklogApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @State private var model = AppModel()

    var body: some Scene {
        // Va la primera para que se abra al arrancar y al pulsar el icono del Dock.
        Window("Borrador de horas", id: DraftView.windowID) {
            DraftView(model: model)
                .frame(minWidth: 680, minHeight: 460)
                .screenshotTour(model)
        }
        .defaultSize(width: 1100, height: 700)

        MenuBarExtra {
            MenuView(model: model)
        } label: {
            MenuBarLabel(model: model)
        }
        .menuBarExtraStyle(.window)

        Window("Informe y proforma", id: ReportView.windowID) {
            ReportView(model: model)
                .frame(minWidth: 940, minHeight: 660)
        }
        .defaultSize(width: 1180, height: 860)

        Window("Ajustes", id: SettingsView.windowID) {
            SettingsView(model: model)
                .frame(minWidth: 560, minHeight: 420)
        }
        .defaultSize(width: 760, height: 560)
    }
}

private struct MenuBarLabel: View {
    let model: AppModel

    var body: some View {
        if let elapsed = model.elapsed {
            Image(systemName: "timer")
            // Con segundos, como en la ventana: solo con minutos parece parado al arrancar.
            Text(clock(elapsed))
                .monospacedDigit()
        } else {
            Image(systemName: "clock")
        }
    }

    private func clock(_ elapsed: TimeInterval) -> String {
        let duration = Duration.seconds(elapsed.rounded(.down))
        return elapsed < 3600
            ? duration.formatted(.time(pattern: .minuteSecond))
            : duration.formatted(.time(pattern: .hourMinuteSecond))
    }
}
