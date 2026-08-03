import Foundation

public enum LearningDomain: String, Codable, CaseIterable, Identifiable, Sendable {
    case visualWorkingMemory = "Visual working memory"
    case sequencing = "Sequencing"
    case pathFollowing = "Path following"
    case tapTargetTiming = "Tap-target timing"

    public var id: String { rawValue }
}

public struct LearningObservation: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let domain: LearningDomain
    public let normalizedTaskScore: Double
    public let evidenceCount: Int
    public let summary: String
    public let evidence: String
    public let caveat: String

    public init(
        id: UUID = UUID(),
        domain: LearningDomain,
        normalizedTaskScore: Double,
        evidenceCount: Int,
        summary: String,
        evidence: String,
        caveat: String
    ) {
        self.id = id
        self.domain = domain
        self.normalizedTaskScore = min(max(normalizedTaskScore, 0), 1)
        self.evidenceCount = evidenceCount
        self.summary = summary
        self.evidence = evidence
        self.caveat = caveat
    }
}

public struct LearningProfile: Codable, Equatable, Sendable {
    public let sessionID: UUID
    public let observations: [LearningObservation]
    public let nextActivityAdaptations: [String]
    public let disclaimer: String

    public init(
        sessionID: UUID,
        observations: [LearningObservation],
        nextActivityAdaptations: [String] = [],
        disclaimer: String
    ) {
        self.sessionID = sessionID
        self.observations = observations
        self.nextActivityAdaptations = Array(nextActivityAdaptations.prefix(3))
        self.disclaimer = disclaimer
    }
}

public enum LearningProfileBuilder {
    public static let minimumEvidenceCount = 3
    public static let disclaimer =
        "This describes short activities in one session. It is not a diagnosis or a measure of ability."

    public static func build(
        sessionID: UUID = UUID(),
        from results: [PatternTrialResult]
    ) -> LearningProfile? {
        guard let observations = patternObservations(from: results) else { return nil }
        return SessionObservationMerger.merge(
            sessionID: sessionID,
            observations: observations
        )
    }

    public static func patternObservations(
        from results: [PatternTrialResult]
    ) -> [LearningObservation]? {
        guard results.count >= minimumEvidenceCount else { return nil }

        let meanAccuracy = results.map(\.accuracy).reduce(0, +) / Double(results.count)
        let exactMatches = results.filter(\.isExactMatch).count
        let longestExactLength = results
            .filter(\.isExactMatch)
            .map { $0.trial.sequence.count }
            .max() ?? 0

        let memorySummary: String
        if meanAccuracy >= 0.8 {
            memorySummary = "Reproduced most symbols in their original positions during this activity."
        } else if meanAccuracy >= 0.5 {
            memorySummary =
                "Reproduced some symbols in their original positions and may benefit from shorter chunks."
        } else {
            memorySummary = "Found longer visual patterns harder to reproduce in this activity."
        }

        return [
            LearningObservation(
                domain: .visualWorkingMemory,
                normalizedTaskScore: meanAccuracy,
                evidenceCount: results.count,
                summary: memorySummary,
                evidence:
                    "Matched \(Int((meanAccuracy * 100).rounded()))% of symbol positions across \(results.count) trials.",
                caveat: "Timing, motor access, familiarity, fatigue, and the setting can affect this result."
            ),
            LearningObservation(
                domain: .sequencing,
                normalizedTaskScore: Double(exactMatches) / Double(results.count),
                evidenceCount: results.count,
                summary: "Completed \(exactMatches) of \(results.count) sequences in the exact presented order.",
                evidence: "The longest exactly reproduced sequence contained \(longestExactLength) symbols.",
                caveat: "This is task-specific evidence, not a general conclusion about sequencing."
            )
        ]
    }

    public static func pathFollowingObservation(
        from results: [PathTraceResult]
    ) -> LearningObservation? {
        guard results.count >= minimumEvidenceCount else { return nil }

        let meanAccuracy = results.map(\.accuracy).reduce(0, +) / Double(results.count)
        let meanCompletion = results.map(\.completionRatio).reduce(0, +) / Double(results.count)
        let meanDeviation = results.map(\.meanDeviation).reduce(0, +) / Double(results.count)

        let summary: String
        if meanAccuracy >= 0.75 {
            summary = "Stayed close to most of the on-screen paths during the path-following activity."
        } else if meanAccuracy >= 0.45 {
            summary = "Covered parts of the paths with some deviation from the guide line."
        } else {
            summary = "Found staying on the guide paths harder during this activity."
        }

        return LearningObservation(
            domain: .pathFollowing,
            normalizedTaskScore: meanAccuracy,
            evidenceCount: results.count,
            summary: summary,
            evidence:
                "Average path coverage \(Int((meanCompletion * 100).rounded()))% with mean deviation \(String(format: "%.2f", meanDeviation)) on a 0–1 board.",
            caveat:
                "Device size, finger or stylus access, seating, and practice affect path following. This is not a fine-motor diagnosis."
        )
    }

    public static func tapTargetObservation(
        from results: [DotTapResult]
    ) -> LearningObservation? {
        guard results.count >= minimumEvidenceCount else { return nil }

        let meanHitRate = results.map(\.hitRate).reduce(0, +) / Double(results.count)
        let latencies = results.map(\.medianLatencySeconds).sorted()
        let medianLatency: Double
        if latencies.isEmpty {
            medianLatency = 0
        } else if latencies.count % 2 == 1 {
            medianLatency = latencies[latencies.count / 2]
        } else {
            medianLatency = (latencies[latencies.count / 2 - 1] + latencies[latencies.count / 2]) / 2
        }

        let band: String
        if medianLatency < 0.8 {
            band = "under 0.8s"
        } else if medianLatency < 1.6 {
            band = "0.8–1.6s"
        } else {
            band = "over 1.6s"
        }

        let summary: String
        if meanHitRate >= 0.8 {
            summary = "Contacted most tap targets during this activity."
        } else if meanHitRate >= 0.5 {
            summary = "Contacted some tap targets and missed others during this activity."
        } else {
            summary = "Missed many tap targets during this activity."
        }

        return LearningObservation(
            domain: .tapTargetTiming,
            normalizedTaskScore: meanHitRate,
            evidenceCount: results.count,
            summary: summary,
            evidence:
                "Hit \(Int((meanHitRate * 100).rounded()))% of targets across \(results.count) rounds; median response band \(band).",
            caveat:
                "Response timing on this task can reflect device, motor access, fatigue, or instructions—not a measure of ability or attention disorder."
        )
    }
}

public enum SessionObservationMerger {
    public static func merge(
        sessionID: UUID = UUID(),
        observations: [LearningObservation]
    ) -> LearningProfile? {
        var unique: [LearningDomain: LearningObservation] = [:]
        for observation in observations {
            unique[observation.domain] = observation
        }
        let ordered = LearningDomain.allCases.compactMap { unique[$0] }
        guard !ordered.isEmpty else { return nil }

        let adaptations = NextActivityAdaptationBuilder.adaptations(from: ordered)
        return LearningProfile(
            sessionID: sessionID,
            observations: ordered,
            nextActivityAdaptations: adaptations,
            disclaimer: LearningProfileBuilder.disclaimer
        )
    }

    public static func mergeSession(
        sessionID: UUID = UUID(),
        patternResults: [PatternTrialResult],
        pathResults: [PathTraceResult],
        tapResults: [DotTapResult]
    ) -> LearningProfile? {
        var observations: [LearningObservation] = []
        if let pattern = LearningProfileBuilder.patternObservations(from: patternResults) {
            observations.append(contentsOf: pattern)
        }
        if let path = LearningProfileBuilder.pathFollowingObservation(from: pathResults) {
            observations.append(path)
        }
        if let tap = LearningProfileBuilder.tapTargetObservation(from: tapResults) {
            observations.append(tap)
        }
        return merge(sessionID: sessionID, observations: observations)
    }
}

public enum NextActivityAdaptationBuilder {
    public static func adaptations(from observations: [LearningObservation]) -> [String] {
        var steps: [String] = []
        let domains = Set(observations.map(\.domain))
        let byDomain = Dictionary(uniqueKeysWithValues: observations.map { ($0.domain, $0) })

        if domains.contains(.visualWorkingMemory) {
            let score = byDomain[.visualWorkingMemory]?.normalizedTaskScore ?? 1
            if score < 0.8 {
                steps.append(
                    "Try presenting visual information in shorter chunks and allow an unscored repeat."
                )
            }
        }
        if domains.contains(.sequencing) {
            let score = byDomain[.sequencing]?.normalizedTaskScore ?? 1
            if score < 0.8 {
                steps.append(
                    "Offer one step at a time, then invite the learner to restate the order."
                )
            }
        }
        if domains.contains(.pathFollowing) {
            let score = byDomain[.pathFollowing]?.normalizedTaskScore ?? 1
            if score < 0.75 {
                steps.append(
                    "Offer an unscored path-practice round with a wider guide line before scored tracing."
                )
            }
        }
        if domains.contains(.tapTargetTiming) {
            let score = byDomain[.tapTargetTiming]?.normalizedTaskScore ?? 1
            if score < 0.8 {
                steps.append(
                    "Slow the presentation pace and enlarge tap targets; compare hits without timing pressure."
                )
            }
        }

        if steps.isEmpty {
            steps.append(
                "Repeat a comparable activity in a different setting and compare direct observations."
            )
        }

        return Array(steps.prefix(3))
    }
}
