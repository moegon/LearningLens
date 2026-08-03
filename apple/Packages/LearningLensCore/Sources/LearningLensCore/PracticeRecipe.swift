import Foundation

/// Playable student practice tied to an observation domain.
/// Practice results are ephemeral coaching only—they must not update the profile.
public enum PracticeActivityKind: String, Codable, Sendable {
    case pattern
    case pathTrace
    case dotTap
}

public struct PracticeRecipe: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let domain: LearningDomain
    public let activityKind: PracticeActivityKind
    public let title: String
    public let studentPrompt: String
    public let educatorNote: String
    public let patternLengths: [Int]
    public let presentOneAtATime: Bool
    public let patternDisplaySeconds: Double
    public let pathTrialCount: Int
    public let pathGuideLineWidth: Double
    public let pathHitRadius: Double
    public let tapTargetCounts: [Int]
    public let tapHitRadius: Double
    public let tapTargetDiameter: Double

    public init(
        id: UUID = UUID(),
        domain: LearningDomain,
        activityKind: PracticeActivityKind,
        title: String,
        studentPrompt: String,
        educatorNote: String,
        patternLengths: [Int] = [2, 3, 3],
        presentOneAtATime: Bool = false,
        patternDisplaySeconds: Double = 2.5,
        pathTrialCount: Int = 2,
        pathGuideLineWidth: Double = 18,
        pathHitRadius: Double = 0.12,
        tapTargetCounts: [Int] = [3, 3],
        tapHitRadius: Double = 0.16,
        tapTargetDiameter: Double = 64
    ) {
        self.id = id
        self.domain = domain
        self.activityKind = activityKind
        self.title = title
        self.studentPrompt = studentPrompt
        self.educatorNote = educatorNote
        self.patternLengths = patternLengths
        self.presentOneAtATime = presentOneAtATime
        self.patternDisplaySeconds = max(0.5, patternDisplaySeconds)
        self.pathTrialCount = max(1, pathTrialCount)
        self.pathGuideLineWidth = max(4, pathGuideLineWidth)
        self.pathHitRadius = max(0.04, pathHitRadius)
        self.tapTargetCounts = tapTargetCounts.filter { $0 > 0 }
        self.tapHitRadius = max(0.05, tapHitRadius)
        self.tapTargetDiameter = max(24, tapTargetDiameter)
    }
}

extension PracticeRecipe {
    /// Deterministic practice seed from the recipe id bytes.
    public var generatorSeed: UInt64 {
        withUnsafeBytes(of: id.uuid) { buffer in
            var seed: UInt64 = 0
            for byte in buffer.prefix(8) {
                seed = (seed << 8) | UInt64(byte)
            }
            return seed == 0 ? 1 : seed
        }
    }
}

public enum PracticeRecipeBuilder {
    /// Same score gates as `NextActivityAdaptationBuilder`, capped at three recipes.
    public static func recipes(from observations: [LearningObservation]) -> [PracticeRecipe] {
        let byDomain = Dictionary(uniqueKeysWithValues: observations.map { ($0.domain, $0) })
        var recipes: [PracticeRecipe] = []

        if let memory = byDomain[.visualWorkingMemory], memory.normalizedTaskScore < 0.8 {
            recipes.append(
                PracticeRecipe(
                    id: stableID(for: .visualWorkingMemory),
                    domain: .visualWorkingMemory,
                    activityKind: .pattern,
                    title: "Short pattern practice",
                    studentPrompt: "Remember short symbol groups. This round is practice only.",
                    educatorNote:
                        "Shorter chunks with an unscored repeat for visual working memory observations.",
                    patternLengths: [2, 2, 3],
                    presentOneAtATime: false,
                    patternDisplaySeconds: 3.0
                )
            )
        }

        if let sequencing = byDomain[.sequencing], sequencing.normalizedTaskScore < 0.8 {
            recipes.append(
                PracticeRecipe(
                    id: stableID(for: .sequencing),
                    domain: .sequencing,
                    activityKind: .pattern,
                    title: "One-step sequence practice",
                    studentPrompt:
                        "Watch one symbol at a time, then choose the order. This round is practice only.",
                    educatorNote:
                        "Presents symbols one at a time so the learner can restate order without score pressure.",
                    patternLengths: [2, 3, 3],
                    presentOneAtATime: true,
                    patternDisplaySeconds: 1.4
                )
            )
        }

        if let path = byDomain[.pathFollowing], path.normalizedTaskScore < 0.75 {
            recipes.append(
                PracticeRecipe(
                    id: stableID(for: .pathFollowing),
                    domain: .pathFollowing,
                    activityKind: .pathTrace,
                    title: "Wide path practice",
                    studentPrompt: "Trace the wider guide line. This round is practice only.",
                    educatorNote: "Unscored path practice with a wider guide before any future scored tracing.",
                    pathTrialCount: 2,
                    pathGuideLineWidth: 22,
                    pathHitRadius: 0.14
                )
            )
        }

        if let tap = byDomain[.tapTargetTiming], tap.normalizedTaskScore < 0.8 {
            recipes.append(
                PracticeRecipe(
                    id: stableID(for: .tapTargetTiming),
                    domain: .tapTargetTiming,
                    activityKind: .dotTap,
                    title: "Large target practice",
                    studentPrompt:
                        "Tap the larger targets at your own pace. This round is practice only.",
                    educatorNote:
                        "Enlarged targets and no timing pressure for tap-target timing observations.",
                    tapTargetCounts: [3, 3],
                    tapHitRadius: 0.18,
                    tapTargetDiameter: 72
                )
            )
        }

        if recipes.isEmpty {
            recipes.append(
                PracticeRecipe(
                    id: UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000099")!,
                    domain: .visualWorkingMemory,
                    activityKind: .pattern,
                    title: "Comparable pattern practice",
                    studentPrompt:
                        "Try a short pattern round in this setting. This round is practice only.",
                    educatorNote:
                        "Gentle comparable practice when session scores were already strong.",
                    patternLengths: [2, 3, 4],
                    presentOneAtATime: false,
                    patternDisplaySeconds: 2.5
                )
            )
        }

        return recipes
    }

    public static func recipes(from profile: LearningProfile) -> [PracticeRecipe] {
        recipes(from: profile.observations)
    }

    public static func recipe(
        for domain: LearningDomain,
        from observations: [LearningObservation]
    ) -> PracticeRecipe? {
        recipes(from: observations).first { $0.domain == domain }
    }

    public static func recipe(
        for domain: LearningDomain,
        from profile: LearningProfile
    ) -> PracticeRecipe? {
        recipe(for: domain, from: profile.observations)
    }

    private static func stableID(for domain: LearningDomain) -> UUID {
        switch domain {
        case .visualWorkingMemory:
            UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000001")!
        case .sequencing:
            UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000002")!
        case .pathFollowing:
            UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000003")!
        case .tapTargetTiming:
            UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000004")!
        }
    }
}
