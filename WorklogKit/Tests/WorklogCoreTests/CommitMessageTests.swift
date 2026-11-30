import Testing

@testable import WorklogCore

@Test func parsesTicketTypeAndScope() {
    let message = CommitMessage(subject: "#200883 feat(trip): add summary")

    #expect(message.ticket == "200883")
    #expect(message.type == "feat")
    #expect(message.scope == "trip")
    #expect(message.summary == "add summary")
}

@Test func ticketAndScopeAreOptional() {
    let message = CommitMessage(subject: "fix!: crash on launch")

    #expect(message.ticket == nil)
    #expect(message.type == "fix")
    #expect(message.scope == nil)
    #expect(message.summary == "crash on launch")
}

@Test func keepsFreeFormSubject() {
    let message = CommitMessage(subject: "cambios varios")

    #expect(message.type == nil)
    #expect(message.summary == "cambios varios")
}
