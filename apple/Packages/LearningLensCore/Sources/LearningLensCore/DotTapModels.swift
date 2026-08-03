import Foundation

public struct DotTapTarget: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let position: NormalizedPoint

    public init(id: UUID = UUID(), position: NormalizedPoint) {
        self.id = id
        self.position = position
    }
}

public struct DotTapTrial: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let targets: [DotTapTarget]

    public init(id: UUID = UUID(), targets: [DotTapTarget]) {
        self.id = id
        self.targets = targets
    }
}

public struct DotTapResponse: Codable, Equatable, Sendable {
    public let targetID: UUID
    public let hit: Bool
    public let latencySeconds: Double
    public let tapPosition: NormalizedPoint?

    public init(
        targetID: UUID,
        hit: Bool,
        latencySeconds: Double,
        tapPosition: NormalizedPoint? = nil
    ) {
        self.targetID = targetID
        self.hit = hit
        self.latencySeconds = max(0, latencySeconds)
        self.tapPosition = tapPosition
    }
}

public struct DotTapAttempt: Codable, Equatable, Sendable {
    public let trialID: UUID
    public let responses: [DotTapResponse]

    public init(trialID: UUID, responses: [DotTapResponse]) {
        self.trialID = trialID
        self.responses = responses
    }
}

public struct DotTapResult: Codable, Equatable, Sendable {
    public let trial: DotTapTrial
    public let attempt: DotTapAttempt
    public let hitRate: Double
    public let medianLatencySeconds: Double
    /// Bounded score favoring hits; latency informs bands in observations only.
    public let accuracy: Double

    public init(trial: DotTapTrial, attempt: DotTapAttempt) {
        self.trial = trial
        self.attempt = attempt

        let targetIDs = Set(trial.targets.map(\.id))
        let responses = attempt.responses.filter { targetIDs.contains($0.targetID) }
        let hits = responses.filter(\.hit).count
        let rate = trial.targets.isEmpty
            ? 0
            : Double(hits) / Double(trial.targets.count)

        let latencies = responses.map(\.latencySeconds).sorted()
        let median: Double
        if latencies.isEmpty {
            median = 0
        } else if latencies.count % 2 == 1 {
            median = latencies[latencies.count / 2]
        } else {
            median = (latencies[latencies.count / 2 - 1] + latencies[latencies.count / 2]) / 2
        }

        hitRate = rate
        medianLatencySeconds = median
        // Timing is evidence, not a fail grade: score is primarily hit rate.
        accuracy = min(max(rate, 0), 1)
    }
}

public struct DotTapGenerator: Sendable {
    public let seed: UInt64

    public init(seed: UInt64 = 2_026_080_3) {
        self.seed = seed
    }

    public func makeTrials(targetCounts: [Int] = [4, 5, 6]) -> [DotTapTrial] {
        var generator = SeededGenerator(seed: seed ^ 0xA5A5_A5A5)

        return targetCounts.filter { $0 > 0 }.map { count in
            var targets: [DotTapTarget] = []
            targets.reserveCapacity(count)
            while targets.count < count {
                let x = 0.15 + Double(generator.next() % 700) / 1000.0
                let y = 0.20 + Double(generator.next() % 600) / 1000.0
                let candidate = NormalizedPoint(x: x, y: y)
                let tooClose = targets.contains { $0.position.distance(to: candidate) < 0.14 }
                if !tooClose {
                    targets.append(DotTapTarget(position: candidate))
                }
            }
            return DotTapTrial(targets: targets)
        }
    }
}
