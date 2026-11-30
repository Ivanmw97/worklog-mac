public struct CommitMessage: Sendable, Equatable {
    public let ticket: String?
    public let type: String?
    public let scope: String?
    public let summary: String

    public init(subject: String) {
        let pattern =
            /^(?:#(?<ticket>[A-Za-z0-9\-]+)\s+)?(?<type>[A-Za-z]+)(?:\((?<scope>[^)]*)\))?!?:\s*(?<summary>.+)$/

        guard let match = subject.wholeMatch(of: pattern) else {
            ticket = nil
            type = nil
            scope = nil
            summary = subject
            return
        }

        ticket = match.output.ticket.map(String.init)
        type = String(match.output.type).lowercased()
        scope = match.output.scope.map(String.init)
        summary = String(match.output.summary)
    }
}
