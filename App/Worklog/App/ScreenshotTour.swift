import SwiftUI

extension View {
    @ViewBuilder
    func screenshotTour(_ model: AppModel) -> some View {
        #if DEBUG
            modifier(ScreenshotTour(model: model))
        #else
            self
        #endif
    }
}

#if DEBUG
    import AppKit
    import WorklogCore

    /// `make screenshots`: recorre las ventanas y guarda una captura de cada una.
    private struct ScreenshotTour: ViewModifier {
        private struct Failure: LocalizedError {
            let errorDescription: String?
        }

        let model: AppModel

        @Environment(\.openWindow) private var openWindow

        func body(content: Content) -> some View {
            content.task {
                let environment = ProcessInfo.processInfo.environment
                // Sin una carpeta de datos aparte se publicarían los datos reales.
                guard let path = environment["WORKLOG_SCREENSHOTS"], environment[WorklogFiles.directoryVariable] != nil
                else { return }

                do {
                    try await run(into: URL(filePath: path, directoryHint: .isDirectory))
                    NSApp.terminate(nil)
                } catch {
                    FileHandle.standardError.write(Data("Capturas: \(error.localizedDescription)\n".utf8))
                    exit(1)
                }
            }
        }

        private func run(into directory: URL) async throws {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            while model.lastReadAt == nil {
                try await Task.sleep(for: .milliseconds(200))
            }

            // Una entrada con nota, para que el editor no salga vacío.
            let noted = model.draft.entries.filter { !$0.note.isEmpty }
            if let entry = noted.last {
                model.request = .entry(entry.id)
            }
            try await capture(
                window(DraftView.windowID),
                size: CGSize(width: 1400, height: 880),
                to: directory.appending(path: "borrador.png")
            )

            model.request = .meetings
            try await capture(
                window(DraftView.windowID),
                size: CGSize(width: 1400, height: 880),
                to: directory.appending(path: "reuniones.png")
            )

            guard let project = model.settings.projects.first else {
                throw Failure(errorDescription: "La demo no tiene proyectos.")
            }
            let month = noted.last { $0.project == project.key }?.start ?? .now
            model.reportPreset = ReportPreset(project: project.key, month: month)
            openWindow(id: ReportView.windowID)
            try await capture(
                window(ReportView.windowID),
                size: CGSize(width: 1180, height: 860),
                to: directory.appending(path: "informe.png")
            )

            openWindow(id: SettingsView.windowID)
            try await capture(
                window(SettingsView.windowID),
                size: CGSize(width: 760, height: 560),
                to: directory.appending(path: "ajustes.png")
            )

            // El panel de la barra de menús no se puede abrir por código, así que se muestra en una ventana igual.
            let menu = menuWindow()
            try await capture(menu, size: nil, to: directory.appending(path: "menu.png"))
        }

        private func window(_ id: String) async throws -> NSWindow {
            for _ in 0..<50 {
                if let window = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix(id) == true }) {
                    return window
                }
                try await Task.sleep(for: .milliseconds(100))
            }
            throw Failure(errorDescription: "No se encontró la ventana «\(id)».")
        }

        private func menuWindow() -> NSWindow {
            let content = MenuView(model: model)
                .background(Color(nsColor: .windowBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            let window = NSWindow(contentViewController: NSHostingController(rootView: content))
            window.styleMask = [.borderless]
            window.isOpaque = false
            window.backgroundColor = .clear
            window.isReleasedWhenClosed = false
            return window
        }

        private func capture(_ window: NSWindow, size: CGSize?, to file: URL) async throws {
            if let size {
                window.setContentSize(size)
            }
            // La activación cooperativa no basta al abrir desde la terminal y las ventanas saldrían apagadas.
            NSApp.activate(ignoringOtherApps: true)
            window.center()
            window.makeKeyAndOrderFront(nil)
            // La vista previa del PDF y las animaciones tardan un momento en asentarse.
            try await Task.sleep(for: .seconds(2))

            try? FileManager.default.removeItem(at: file)
            let process = Process()
            process.executableURL = URL(filePath: "/usr/sbin/screencapture")
            process.arguments = ["-x", "-o", "-l\(window.windowNumber)", file.path]
            try process.run()
            process.waitUntilExit()

            guard process.terminationStatus == 0, FileManager.default.fileExists(atPath: file.path) else {
                throw Failure(
                    errorDescription:
                        "macOS no dejó capturar. Permite «Grabación de pantalla» a tu terminal y reiníciala."
                )
            }
            print("Guardada \(file.lastPathComponent)")
        }
    }
#endif
