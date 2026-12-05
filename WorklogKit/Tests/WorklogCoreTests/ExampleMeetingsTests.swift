import Foundation
import Testing

@testable import WorklogCore

@Test func exampleMeetingsAreInThePastAndNameTheProjects() {
    let now = Date(timeIntervalSince1970: 1_767_225_600)
    let events = ExampleMeetings.events(naming: ["Tienda"], now: now)

    #expect(events.count == 7)
    #expect(events.allSatisfy { $0.end <= now })
    #expect(events.contains { $0.title == "Revisión semanal Tienda" })
}
