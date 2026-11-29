import AppKit
import UniformTypeIdentifiers
import WorklogCore

enum Currencies {
    static let common = ["EUR", "USD", "GBP", "SEK", "CHF"]
}

extension AppModel {
    func chooseLogo() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        if panel.runModal() == .OK, let url = panel.url {
            update { $0.updateBilling { $0.logoPath = url.path } }
        }
    }
}
