import Foundation

public enum LearningDomain: String, Codable, CaseIterable, Identifiable, Sendable {
    case visualWorkingMemory = "Visual working memory"
    case sequencing = "Sequencing"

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
    public let disclaimer: String

    public init(sessionID: UUID, observations: [LearningObservation], disclaimer: String) {
        self.sessionID = sessionID
        self.observations = observations
        self.disclaimer = disclaimer
    }
}

public enum LearningProfileBuilder {
    public static let minimumEvidenceCount = 3
    public static let disclaimer = "This describes one short activity. It is not a diagnosis or a measure of ability."

    public static func build(
        sessionID: UUID = UUID(),
        from results: [PatternTrialResult]
    ) -> LearningProfile? {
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
            memorySummary = "Reproduced some symbols in their original positions and may benefit from shorter chunks."
        } else {
            memorySummary = "Found longer visual patterns harder to reproduce in this activity."
        }

        let observations = [
            LearningObservation(
                domain: .visualWorkingMemory,
                normalizedTaskScore: meanAccuracy,
                evidenceCount: results.count,
                summary: memorySummary,
                evidence: "Matched \(Int((meanAccuracy * 100).rounded()))% of symbol positions across \(results.count) trials.",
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

        return LearningProfile(
            sessionID: sessionID,
            observations: observations,
            disclaimer: disclaimer
        )
    }
}
