import Foundation
import Observation

/// La barra de menús no refresca por sí sola el tiempo transcurrido.
@MainActor
@Observable
final class TimerTicker {
    private(set) var now = Date()
    private var task: Task<Void, Never>?

    func restart(isRunning: Bool) {
        task?.cancel()
        now = .now
        guard isRunning else { return }
        task = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                self?.now = .now
            }
        }
    }
}
