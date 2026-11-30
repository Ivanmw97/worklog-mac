import Foundation
import Testing
import WorklogCore

@testable import Worklog

@MainActor
struct AppModelTests {
    @Test func manualHoursAreSavedAndShownInTheDraft() throws {
        let sandbox = try Sandbox()
        let model = sandbox.makeModel()
        let project = try #require(model.createProject(named: "Producto"))

        let id = model.save(
            nil,
            project: project,
            start: sampleStart,
            end: sampleStart.addingTimeInterval(3600),
            activity: "Reunión",
            note: "Alcance"
        )

        #expect(id != nil)
        #expect(model.draft.entries.map(\.note) == ["Alcance"])
        #expect(try sandbox.savedEntries().map(\.project) == [project])
    }

    @Test func aTimerStoppedAtOnceIsNotSaved() throws {
        let sandbox = try Sandbox()
        let model = sandbox.makeModel()
        let project = try #require(model.createProject(named: "Producto"))

        model.startTimer(project: project, activity: "", note: "")

        #expect(model.stopTimer() == .tooShort)
        #expect(model.timer == nil)
        #expect(try sandbox.savedEntries().isEmpty)
    }

    @Test func aTimerLeftRunningIsRecoveredAndSaved() throws {
        let sandbox = try Sandbox()
        let running = RunningTimer(project: "/a", start: Date().addingTimeInterval(-300))
        try TimerStore(url: sandbox.files.timer).save(running)
        let model = sandbox.makeModel()

        model.stopTimer()

        #expect(model.timer == nil)
        #expect(try sandbox.savedEntries().map(\.id) == [running.id])
        #expect(try sandbox.savedEntries().first?.isTimed == true)
    }

    @Test func anUnreadableFileBlocksEditingAndIsNotOverwritten() throws {
        let sandbox = try Sandbox()
        let broken = Data("esto no es JSON".utf8)
        try broken.write(to: sandbox.files.entries)
        let model = sandbox.makeModel()

        #expect(!model.canEdit)
        #expect(model.createProject(named: "Producto") == nil)
        #expect(try Data(contentsOf: sandbox.files.entries) == broken)
    }

    @Test func deletingAProjectAlsoStopsItsTimer() throws {
        let sandbox = try Sandbox()
        let model = sandbox.makeModel()
        let project = try #require(model.createProject(named: "Producto"))
        model.startTimer(project: project, activity: "", note: "")

        model.delete(project)

        #expect(model.timer == nil)
        #expect(model.settings.projects.isEmpty)
    }
}
