import Foundation

public struct PathTraceTrial: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    /// Ordered control points defining the path to follow (normalized 0…1).
    public let controlPoints: [NormalizedPoint]

    public init(id: UUID = UUID(), controlPoints: [NormalizedPoint]) {
        self.id = id
        self.controlPoints = controlPoints
    }

    /// Smooth display/score path derived from control points.
    public func sampledPath(sampleCount: Int = PathCurve.defaultSampleCount) -> [NormalizedPoint] {
        PathCurve.sample(controlPoints: controlPoints, count: sampleCount)
    }
}

public struct PathTraceAttempt: Codable, Equatable, Sendable {
    public let trialID: UUID
    public let samples: [NormalizedPoint]
    public let elapsedSeconds: Double

    public init(trialID: UUID, samples: [NormalizedPoint], elapsedSeconds: Double) {
        self.trialID = trialID
        self.samples = samples
        self.elapsedSeconds = max(0, elapsedSeconds)
    }
}

public struct PathTraceResult: Codable, Equatable, Sendable {
    public let trial: PathTraceTrial
    public let attempt: PathTraceAttempt
    /// Fraction of ribbon length whose nearest sample was within the hit radius.
    public let completionRatio: Double
    /// Mean distance from samples to the nearest path point (normalized units).
    public let meanDeviation: Double
    /// Bounded task score from completion and low deviation (0…1).
    public let accuracy: Double

    public init(trial: PathTraceTrial, attempt: PathTraceAttempt, hitRadius: Double = 0.08) {
        self.trial = trial
        self.attempt = attempt

        let path = trial.controlPoints
        guard path.count >= 2 else {
            completionRatio = 0
            meanDeviation = 1
            accuracy = 0
            return
        }

        let samples = attempt.samples
        if samples.isEmpty {
            completionRatio = 0
            meanDeviation = 1
            accuracy = 0
            return
        }

        let dense = trial.sampledPath()
        var covered = 0
        for point in dense where samples.contains(where: { $0.distance(to: point) <= hitRadius }) {
            covered += 1
        }
        let completion = dense.isEmpty ? 0 : Double(covered) / Double(dense.count)

        let deviations = samples.map { sample in
            dense.map { sample.distance(to: $0) }.min() ?? 1
        }
        let mean = deviations.reduce(0, +) / Double(deviations.count)
        let deviationScore = max(0, 1 - (mean / hitRadius))
        let combined = (0.7 * completion) + (0.3 * min(1, deviationScore))

        completionRatio = completion
        meanDeviation = mean
        accuracy = min(max(combined, 0), 1)
    }
}

/// Catmull-Rom sampler shared by display ribbons and path scoring.
public enum PathCurve: Sendable {
    public static let defaultSampleCount = 24

    public static func sample(controlPoints: [NormalizedPoint], count: Int = defaultSampleCount) -> [NormalizedPoint] {
        let sampleCount = max(2, count)
        guard controlPoints.count >= 2 else {
            return controlPoints.map(clamp)
        }

        if controlPoints.count == 2 {
            return (0..<sampleCount).map { index in
                let t = Double(index) / Double(sampleCount - 1)
                let a = controlPoints[0]
                let b = controlPoints[1]
                return clamp(
                    NormalizedPoint(
                        x: a.x + (b.x - a.x) * t,
                        y: a.y + (b.y - a.y) * t
                    )
                )
            }
        }

        let padded = padEndpoints(controlPoints)
        let segmentCount = controlPoints.count - 1
        return (0..<sampleCount).map { index in
            let u = Double(index) / Double(sampleCount - 1) * Double(segmentCount)
            let segment = min(Int(u), segmentCount - 1)
            let localT = u - Double(segment)
            let p0 = padded[segment]
            let p1 = padded[segment + 1]
            let p2 = padded[segment + 2]
            let p3 = padded[segment + 3]
            return clamp(catmullRom(p0: p0, p1: p1, p2: p2, p3: p3, t: localT))
        }
    }

    private static func padEndpoints(_ points: [NormalizedPoint]) -> [NormalizedPoint] {
        let first = points[0]
        let second = points[1]
        let penultimate = points[points.count - 2]
        let last = points[points.count - 1]
        let prelude = NormalizedPoint(
            x: first.x * 2 - second.x,
            y: first.y * 2 - second.y
        )
        let postlude = NormalizedPoint(
            x: last.x * 2 - penultimate.x,
            y: last.y * 2 - penultimate.y
        )
        return [prelude] + points + [postlude]
    }

    private static func catmullRom(
        p0: NormalizedPoint,
        p1: NormalizedPoint,
        p2: NormalizedPoint,
        p3: NormalizedPoint,
        t: Double
    ) -> NormalizedPoint {
        let t2 = t * t
        let t3 = t2 * t
        let x = 0.5 * (
            (2 * p1.x)
                + (-p0.x + p2.x) * t
                + (2 * p0.x - 5 * p1.x + 4 * p2.x - p3.x) * t2
                + (-p0.x + 3 * p1.x - 3 * p2.x + p3.x) * t3
        )
        let y = 0.5 * (
            (2 * p1.y)
                + (-p0.y + p2.y) * t
                + (2 * p0.y - 5 * p1.y + 4 * p2.y - p3.y) * t2
                + (-p0.y + 3 * p1.y - 3 * p2.y + p3.y) * t3
        )
        return NormalizedPoint(x: x, y: y)
    }

    private static func clamp(_ point: NormalizedPoint) -> NormalizedPoint {
        NormalizedPoint(
            x: min(max(point.x, 0.05), 0.95),
            y: min(max(point.y, 0.05), 0.95)
        )
    }
}

public struct PathTraceGenerator: Sendable {
    public let seed: UInt64

    public init(seed: UInt64 = 2_026_080_3) {
        self.seed = seed
    }

    /// Deterministic path shapes (5 control points) with mild seed-driven jitter.
    public func makeTrials(count: Int = 3) -> [PathTraceTrial] {
        var generator = SeededGenerator(seed: seed)
        let templates: [[NormalizedPoint]] = [
            // S-curve
            [
                NormalizedPoint(x: 0.12, y: 0.72),
                NormalizedPoint(x: 0.30, y: 0.28),
                NormalizedPoint(x: 0.48, y: 0.62),
                NormalizedPoint(x: 0.68, y: 0.28),
                NormalizedPoint(x: 0.88, y: 0.55)
            ],
            // Loop-ish zig
            [
                NormalizedPoint(x: 0.18, y: 0.18),
                NormalizedPoint(x: 0.22, y: 0.72),
                NormalizedPoint(x: 0.50, y: 0.42),
                NormalizedPoint(x: 0.78, y: 0.78),
                NormalizedPoint(x: 0.85, y: 0.22)
            ],
            // Wide arc
            [
                NormalizedPoint(x: 0.10, y: 0.45),
                NormalizedPoint(x: 0.28, y: 0.18),
                NormalizedPoint(x: 0.50, y: 0.12),
                NormalizedPoint(x: 0.72, y: 0.22),
                NormalizedPoint(x: 0.90, y: 0.50)
            ],
            // Soft U
            [
                NormalizedPoint(x: 0.14, y: 0.22),
                NormalizedPoint(x: 0.28, y: 0.68),
                NormalizedPoint(x: 0.50, y: 0.82),
                NormalizedPoint(x: 0.72, y: 0.65),
                NormalizedPoint(x: 0.88, y: 0.20)
            ]
        ]

        return (0..<max(1, count)).map { index in
            let base = templates[index % templates.count]
            let jittered = base.map { point in
                let jx = Double(generator.next() % 1000) / 1000.0 * 0.04 - 0.02
                let jy = Double(generator.next() % 1000) / 1000.0 * 0.04 - 0.02
                return NormalizedPoint(
                    x: min(max(point.x + jx, 0.05), 0.95),
                    y: min(max(point.y + jy, 0.05), 0.95)
                )
            }
            return PathTraceTrial(controlPoints: jittered)
        }
    }
}
