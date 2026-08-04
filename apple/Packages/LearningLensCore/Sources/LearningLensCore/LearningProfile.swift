import Foundation

public enum LearningDomain: String, Codable, CaseIterable, Identifiable, Sendable {
    case visualWorkingMemory = "Visual working memory"
    case sequencing = "Sequencing"
    case pathFollowing = "Path following"
    case tapTargetTiming = "Tap-target timing"
    case ruleShifting = "Rule shifting"
    case rhythmSequencing = "Rhythm sequencing"

    public var id: String { rawValue }

    /// Metal game title shown to educators (sequencing shares Prism Memory).
    public var metalGameName: String {
        switch self {
        case .visualWorkingMemory, .sequencing:
            "Prism Memory"
        case .pathFollowing:
            "Ribbon Run"
        case .tapTargetTiming:
            "Orbit Tap"
        case .ruleShifting:
            "Rule Shift Sort"
        case .rhythmSequencing:
            "Beat Bridges"
        }
    }

    /// Short classroom phrasing for the task in child language.
    public var childLanguageLabel: String {
        switch self {
        case .visualWorkingMemory:
            "remember the prism lights"
        case .sequencing:
            "tap the prisms in order"
        case .pathFollowing:
            "trace the ribbon path"
        case .tapTargetTiming:
            "tap the floating orbs"
        case .ruleShifting:
            "sort by the announced rule"
        case .rhythmSequencing:
            "tap stones on the beat"
        }
    }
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

/// Low-risk classroom adaptation tied to a scored domain when applicable.
public struct NextActivityAdaptation: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let domain: LearningDomain?
    public let text: String

    public init(
        id: UUID = UUID(),
        domain: LearningDomain? = nil,
        text: String
    ) {
        self.id = id
        self.domain = domain
        self.text = text
    }
}

/// Optional FR9 narrative seam. Does not replace canonical observation cards.
/// Unused until the Apple client requests a backend educator summary.
public struct EducatorNarrativeOverlay: Codable, Equatable, Sendable {
    public let headline: String
    public let nextSteps: [String]
    public let provider: String

    public init(headline: String, nextSteps: [String], provider: String) {
        self.headline = headline
        self.nextSteps = Array(nextSteps.prefix(3))
        self.provider = provider
    }
}

public struct LearningProfile: Codable, Equatable, Sendable {
    public let sessionID: UUID
    public let observations: [LearningObservation]
    public let nextActivityAdaptations: [NextActivityAdaptation]
    public let sessionHeadline: String
    public let disclaimer: String

    public init(
        sessionID: UUID,
        observations: [LearningObservation],
        nextActivityAdaptations: [NextActivityAdaptation] = [],
        sessionHeadline: String? = nil,
        disclaimer: String
    ) {
        self.sessionID = sessionID
        self.observations = observations
        self.nextActivityAdaptations = Array(nextActivityAdaptations.prefix(3))
        self.sessionHeadline = sessionHeadline
            ?? SessionHeadlineBuilder.headline(from: observations)
        self.disclaimer = disclaimer
    }

    /// Adaptation text only (handy for overlays and tests).
    public var nextActivityAdaptationTexts: [String] {
        nextActivityAdaptations.map(\.text)
    }
}

public enum SessionHeadlineBuilder {
    public static func headline(from observations: [LearningObservation]) -> String {
        guard !observations.isEmpty else {
            return "Activity observations from this session are ready for review."
        }

        let gameNames = orderedUniqueGameNames(from: observations)
        let gameList = joinNatural(gameNames)
        let needsSupport = observations.contains { observation in
            let threshold: Double
            switch observation.domain {
            case .pathFollowing:
                threshold = 0.75
            default:
                threshold = 0.8
            }
            return observation.normalizedTaskScore < threshold
        }

        if needsSupport {
            return
                "This session covered \(gameList). Some task observations suggest low-risk next-activity adaptations."
        }
        return
            "This session covered \(gameList). Task performance on these activities looked steady in this setting."
    }

    private static func orderedUniqueGameNames(from observations: [LearningObservation]) -> [String] {
        var seen = Set<String>()
        var names: [String] = []
        for observation in observations {
            let name = observation.domain.metalGameName
            if seen.insert(name).inserted {
                names.append(name)
            }
        }
        return names
    }

    private static func joinNatural(_ items: [String]) -> String {
        switch items.count {
        case 0:
            return "the session activities"
        case 1:
            return items[0]
        case 2:
            return "\(items[0]) and \(items[1])"
        default:
            let head = items.dropLast().joined(separator: ", ")
            return "\(head), and \(items.last!)"
        }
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
            memorySummary =
                "In Prism Memory (remember the prism lights), reproduced most symbols in their original positions."
        } else if meanAccuracy >= 0.5 {
            memorySummary =
                "In Prism Memory (remember the prism lights), reproduced some symbols and may benefit from shorter chunks."
        } else {
            memorySummary =
                "In Prism Memory (remember the prism lights), found longer visual patterns harder to reproduce."
        }

        return [
            LearningObservation(
                domain: .visualWorkingMemory,
                normalizedTaskScore: meanAccuracy,
                evidenceCount: results.count,
                summary: memorySummary,
                evidence:
                    "Matched \(Int((meanAccuracy * 100).rounded()))% of symbol positions across \(results.count) trials.",
                caveat:
                    "Trial count, timing, motor access, familiarity, fatigue, and the setting can affect this result."
            ),
            LearningObservation(
                domain: .sequencing,
                normalizedTaskScore: Double(exactMatches) / Double(results.count),
                evidenceCount: results.count,
                summary:
                    "In Prism Memory (tap the prisms in order), completed \(exactMatches) of \(results.count) sequences in the exact presented order.",
                evidence:
                    "Longest exactly reproduced sequence: \(longestExactLength) symbols across \(results.count) trials.",
                caveat:
                    "This is task-specific evidence from \(results.count) trials—not a general conclusion about sequencing."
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
            summary =
                "In Ribbon Run (trace the ribbon path), stayed close to most of the on-screen paths."
        } else if meanAccuracy >= 0.45 {
            summary =
                "In Ribbon Run (trace the ribbon path), covered parts of the paths with some deviation from the guide line."
        } else {
            summary =
                "In Ribbon Run (trace the ribbon path), found staying on the guide paths harder."
        }

        return LearningObservation(
            domain: .pathFollowing,
            normalizedTaskScore: meanAccuracy,
            evidenceCount: results.count,
            summary: summary,
            evidence:
                "Average path coverage \(Int((meanCompletion * 100).rounded()))%; mean deviation \(String(format: "%.2f", meanDeviation)) on a 0–1 board (\(results.count) trials).",
            caveat:
                "Device size, finger or stylus access, seating, and practice affect path following across these \(results.count) trials. This is not a fine-motor diagnosis."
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
            summary =
                "In Orbit Tap (tap the floating orbs), contacted most tap targets."
        } else if meanHitRate >= 0.5 {
            summary =
                "In Orbit Tap (tap the floating orbs), contacted some tap targets and missed others."
        } else {
            summary =
                "In Orbit Tap (tap the floating orbs), missed many tap targets."
        }

        return LearningObservation(
            domain: .tapTargetTiming,
            normalizedTaskScore: meanHitRate,
            evidenceCount: results.count,
            summary: summary,
            evidence:
                "Hit \(Int((meanHitRate * 100).rounded()))% of targets across \(results.count) rounds; median response band \(band).",
            caveat:
                "Response timing on these \(results.count) rounds can reflect device, motor access, fatigue, or instructions—not a measure of ability or attention disorder."
        )
    }

    public static func ruleShiftingObservation(
        from results: [RuleShiftResult]
    ) -> LearningObservation? {
        guard results.count >= minimumEvidenceCount else { return nil }
        let mean = results.map(\.accuracy).reduce(0, +) / Double(results.count)
        let meanPost = results.map(\.postSwitchAccuracy).reduce(0, +) / Double(results.count)

        let summary: String
        if meanPost >= 0.75 {
            summary =
                "In Rule Shift Sort (sort by the announced rule), adjusted to the announced rule change on most post-switch trials."
        } else if meanPost >= 0.45 {
            summary =
                "In Rule Shift Sort (sort by the announced rule), adjusted to some post-switch sorts after the announced rule change."
        } else {
            summary =
                "In Rule Shift Sort (sort by the announced rule), found the announced rule change harder on post-switch trials."
        }

        return LearningObservation(
            domain: .ruleShifting,
            normalizedTaskScore: mean,
            evidenceCount: results.count,
            summary: summary,
            evidence:
                "Post-switch match \(Int((meanPost * 100).rounded()))% across \(results.count) rounds (task-local).",
            caveat:
                "This describes sorting with an explicit rule change on this game only across \(results.count) rounds—not executive dysfunction or a clinical set-shifting diagnosis."
        )
    }

    public static func rhythmSequencingObservation(
        from results: [BeatBridgeResult]
    ) -> LearningObservation? {
        guard results.count >= minimumEvidenceCount else { return nil }
        let meanHit = results.map(\.hitRate).reduce(0, +) / Double(results.count)
        let meanSeq = results.map(\.sequenceMatchRate).reduce(0, +) / Double(results.count)

        let summary: String
        if meanSeq >= 0.75 {
            summary =
                "In Beat Bridges (tap stones on the beat), matched most beat steps in order."
        } else if meanSeq >= 0.45 {
            summary =
                "In Beat Bridges (tap stones on the beat), matched some beat steps in order."
        } else {
            summary =
                "In Beat Bridges (tap stones on the beat), found staying on the beat sequence harder."
        }

        return LearningObservation(
            domain: .rhythmSequencing,
            normalizedTaskScore: meanSeq,
            evidenceCount: results.count,
            summary: summary,
            evidence:
                "On-beat hits \(Int((meanHit * 100).rounded()))%; ordered sequence match \(Int((meanSeq * 100).rounded()))% across \(results.count) rounds.",
            caveat:
                "Rhythm timing on these \(results.count) rounds can reflect device latency, motor access, or familiarity—not an attention disorder."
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
            sessionHeadline: SessionHeadlineBuilder.headline(from: ordered),
            disclaimer: LearningProfileBuilder.disclaimer
        )
    }

    public static func mergeSession(
        sessionID: UUID = UUID(),
        patternResults: [PatternTrialResult] = [],
        pathResults: [PathTraceResult] = [],
        tapResults: [DotTapResult] = [],
        ruleShiftResults: [RuleShiftResult] = [],
        beatBridgeResults: [BeatBridgeResult] = []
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
        if let rule = LearningProfileBuilder.ruleShiftingObservation(from: ruleShiftResults) {
            observations.append(rule)
        }
        if let beat = LearningProfileBuilder.rhythmSequencingObservation(from: beatBridgeResults) {
            observations.append(beat)
        }
        return merge(sessionID: sessionID, observations: observations)
    }
}

public enum NextActivityAdaptationBuilder {
    public static func adaptations(from observations: [LearningObservation]) -> [NextActivityAdaptation] {
        var steps: [NextActivityAdaptation] = []
        let domains = Set(observations.map(\.domain))
        let byDomain = Dictionary(uniqueKeysWithValues: observations.map { ($0.domain, $0) })

        if domains.contains(.visualWorkingMemory) {
            let score = byDomain[.visualWorkingMemory]?.normalizedTaskScore ?? 1
            if score < 0.8 {
                steps.append(
                    NextActivityAdaptation(
                        domain: .visualWorkingMemory,
                        text:
                            "Present visual information in shorter chunks and allow an unscored Short prism practice repeat."
                    )
                )
            }
        }
        if domains.contains(.sequencing) {
            let score = byDomain[.sequencing]?.normalizedTaskScore ?? 1
            if score < 0.8 {
                steps.append(
                    NextActivityAdaptation(
                        domain: .sequencing,
                        text:
                            "Offer one step at a time, then invite the learner to restate the order—try One-step prism practice."
                    )
                )
            }
        }
        if domains.contains(.pathFollowing) {
            let score = byDomain[.pathFollowing]?.normalizedTaskScore ?? 1
            if score < 0.75 {
                steps.append(
                    NextActivityAdaptation(
                        domain: .pathFollowing,
                        text:
                            "Offer unscored Wide ribbon practice with a wider guide line before scored tracing."
                    )
                )
            }
        }
        if domains.contains(.tapTargetTiming) {
            let score = byDomain[.tapTargetTiming]?.normalizedTaskScore ?? 1
            if score < 0.8 {
                steps.append(
                    NextActivityAdaptation(
                        domain: .tapTargetTiming,
                        text:
                            "Slow the presentation pace and enlarge targets; try Large orb practice without timing pressure."
                    )
                )
            }
        }
        if domains.contains(.ruleShifting) {
            let score = byDomain[.ruleShifting]?.normalizedTaskScore ?? 1
            if score < 0.8 {
                steps.append(
                    NextActivityAdaptation(
                        domain: .ruleShifting,
                        text:
                            "Announce the next sorting rule aloud and offer unscored Rule-shift practice before scored rounds."
                    )
                )
            }
        }
        if domains.contains(.rhythmSequencing) {
            let score = byDomain[.rhythmSequencing]?.normalizedTaskScore ?? 1
            if score < 0.8 {
                steps.append(
                    NextActivityAdaptation(
                        domain: .rhythmSequencing,
                        text:
                            "Slow the beat interval and widen the on-beat window with Slow beat practice."
                    )
                )
            }
        }

        if steps.isEmpty {
            steps.append(
                NextActivityAdaptation(
                    domain: nil,
                    text:
                        "Repeat a comparable activity in a different setting and compare direct observations—Comparable prism practice is available."
                )
            )
        }

        return Array(steps.prefix(3))
    }
}
