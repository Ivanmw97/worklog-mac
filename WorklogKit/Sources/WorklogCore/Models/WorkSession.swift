import Foundation

public struct EstimationSettings: Sendable, Equatable {
    public var maximumGap: TimeInterval
    public var leadTime: TimeInterval

    public init(maximumGap: TimeInterval = 120 * 60, leadTime: TimeInterval = 30 * 60) {
        self.maximumGap = maximumGap
        self.leadTime = leadTime
    }
}

public struct TimeBlock: Sendable, Equatable {
    public let project: String
    public let start: Date
    public internal(set) var end: Date
    public internal(set) var commits: [Commit]
    public internal(set) var marks: [ActivitySignal] = []
    /// El final puede ir más allá del último commit: lo decide la actividad observada.
    public internal(set) var isFused = false

    public var duration: TimeInterval { end.timeIntervalSince(start) }
}

public struct WorkSession: Sendable, Equatable {
    public let blocks: [TimeBlock]

    public var start: Date { blocks[0].start }
    public var end: Date { blocks[blocks.count - 1].end }
    public var duration: TimeInterval { end.timeIntervalSince(start) }
}
