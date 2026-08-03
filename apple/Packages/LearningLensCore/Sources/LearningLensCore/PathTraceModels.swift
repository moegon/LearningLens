import Foundation

public struct PathTraceTrial: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    /// Ordered control points defining the path to follow (normalized 0…1).
    public let controlPoints: [NormalizedPoint]

    public init(id: UUID = UUID(), controlPoints: [NormalizedPoint]) {
        self.id = id
        self.controlPoints = controlPoints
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
    /// Fraction of polyline length whose nearest sample was within the hit radius.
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

        let dense = Self.densify(path, stepsPerSegment: 12)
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

    private static func densify(_ points: [NormalizedPoint], stepsPerSegment: Int) -> [NormalizedPoint] {
        guard points.count >= 2 else { return points }
        var densified: [NormalizedPoint] = []
        for index in 0..<(points.count - 1) {
            let start = points[index]
            let end = points[index + 1]
            for step in 0..<stepsPerSegment {
                let t = Double(step) / Double(stepsPerSegment)
                densified.append(
                    NormalizedPoint(
                        x: start.x + (end.x - start.x) * t,
                        y: start.y + (end.y - start.y) * t
                    )
                )
            }
        }
        densified.append(points.last!)
        return densified
    }
}

public struct PathTraceGenerator: Sendable {
    public let seed: UInt64

    public init(seed: UInt64 = 2_026_080_3) {
        self.seed = seed
    }

    /// Three deterministic path shapes with mild seed-driven jitter.
    public func makeTrials(count: Int = 3) -> [PathTraceTrial] {
        var generator = SeededGenerator(seed: seed)
        let templates: [[NormalizedPoint]] = [
            [
                NormalizedPoint(x: 0.15, y: 0.70),
                NormalizedPoint(x: 0.35, y: 0.30),
                NormalizedPoint(x: 0.55, y: 0.65),
                NormalizedPoint(x: 0.85, y: 0.25)
            ],
            [
                NormalizedPoint(x: 0.20, y: 0.20),
                NormalizedPoint(x: 0.25, y: 0.75),
                NormalizedPoint(x: 0.70, y: 0.70),
                NormalizedPoint(x: 0.80, y: 0.25)
            ],
            [
                NormalizedPoint(x: 0.10, y: 0.50),
                NormalizedPoint(x: 0.40, y: 0.20),
                NormalizedPoint(x: 0.60, y: 0.80),
                NormalizedPoint(x: 0.90, y: 0.45)
            ]
        ]

        return (0..<max(1, count)).map { index in
            let base = templates[index % templates.count]
            let jittered = base.map { point in
                let jx = Double(generator.next() % 1000) / 1000.0 * 0.04 - 0.02
                let jy = Double(generator.next() % 1000) / 1000.0 * 0.04 - 0.02
                return NormalizedPoint(x: point.x + jx, y: point.y + jy)
            }
            return PathTraceTrial(controlPoints: jittered)
        }
    }
}
