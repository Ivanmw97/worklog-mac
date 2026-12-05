import Foundation

/// Valores supuestos a partir de la simulación (`scripts/simulacion.py`), pendientes de contrastar con horas reales.
public struct FusionSettings: Sendable, Equatable {
    public var observedGap: TimeInterval
    public var padding: TimeInterval
    public var leadTime: TimeInterval
    public var commitGap: TimeInterval

    public init(
        observedGap: TimeInterval = 15 * 60,
        padding: TimeInterval = 5 * 60,
        leadTime: TimeInterval = 30 * 60,
        commitGap: TimeInterval = 90 * 60
    ) {
        self.observedGap = observedGap
        self.padding = padding
        self.leadTime = leadTime
        self.commitGap = commitGap
    }
}

public struct FusionSpan: Sendable, Equatable {
    public let project: String
    public let start: Date
    public let end: Date

    public var duration: TimeInterval { end.timeIntervalSince(start) }
}

/// Estima combinando commits con otras marcas de actividad, sobre una sola línea de tiempo.
public enum FusionEstimator {
    private struct Point {
        let date: Date
        let project: String
        let isSignal: Bool
    }

    public static func spans(
        commits: [Commit],
        signals: [ActivitySignal],
        settings: FusionSettings = FusionSettings(),
        project: (String) -> String
    ) -> [FusionSpan] {
        let points =
            (commits.map { Point(date: $0.authorDate, project: project($0.repository), isSignal: false) }
            + signals.map { Point(date: $0.date, project: project($0.repository), isSignal: true) })
            .sorted { ($0.date, $0.project) < ($1.date, $1.project) }

        var segments: [[Point]] = []
        for point in points {
            if let last = segments.last?.last, point.date.timeIntervalSince(last.date) <= settings.observedGap {
                segments[segments.count - 1].append(point)
            } else {
                segments.append([point])
            }
        }

        var spans: [FusionSpan] = []
        var previousEnd: Date?
        for segment in segments {
            let first = segment[0].date
            var cursor = start(of: segment, after: previousEnd, settings: settings)
            // El tiempo previo a una marca se asigna a su proyecto, como con los commits.
            for point in segment {
                append(FusionSpan(project: point.project, start: cursor, end: max(point.date, first)), to: &spans)
                cursor = max(point.date, cursor)
            }
            let end = cursor.addingTimeInterval(settings.padding)
            append(FusionSpan(project: segment[segment.count - 1].project, start: cursor, end: end), to: &spans)
            previousEnd = end
        }
        return spans
    }

    public static func totals(of spans: [FusionSpan]) -> [String: TimeInterval] {
        spans.reduce(into: [:]) { totals, span in totals[span.project, default: 0] += span.duration }
    }

    private static func start(of segment: [Point], after previousEnd: Date?, settings: FusionSettings) -> Date {
        let first = segment[0].date
        let observed = segment.contains(where: \.isSignal)
        let margin = observed ? settings.padding : settings.leadTime
        let earliest = first.addingTimeInterval(-margin)
        guard let previousEnd else { return earliest }

        let gap = first.timeIntervalSince(previousEnd.addingTimeInterval(-settings.padding))
        if !observed, gap <= settings.commitGap {
            return previousEnd
        }
        return max(earliest, previousEnd)
    }

    private static func append(_ span: FusionSpan, to spans: inout [FusionSpan]) {
        if span.duration > 0 {
            spans.append(span)
        }
    }
}
