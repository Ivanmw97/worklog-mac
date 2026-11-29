import Foundation

public enum GitError: Error, Equatable, LocalizedError {
    case commandFailed(repository: String, message: String)
    case unexpectedOutput(repository: String)

    public var errorDescription: String? {
        switch self {
        case let .commandFailed(repository, message):
            "Git falló en \(repository): \(message)"
        case let .unexpectedOutput(repository):
            "Salida de Git no reconocida en \(repository)"
        }
    }
}
