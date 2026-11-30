import Foundation

public enum GitError: Error, Equatable, LocalizedError {
    case commandFailed(repository: String, message: String)
    case unexpectedOutput(repository: String)

    public var errorDescription: String? {
        switch self {
        case .commandFailed(let repository, let message):
            "Git falló en \(repository): \(message)"
        case .unexpectedOutput(let repository):
            "Salida de Git no reconocida en \(repository)"
        }
    }
}
