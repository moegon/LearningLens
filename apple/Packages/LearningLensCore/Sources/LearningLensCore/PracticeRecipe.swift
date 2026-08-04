import Foundation

/// Playable student practice tied to an observation domain.
/// Practice results are ephemeral coaching only—they must not update the profile.
public enum PracticeActivityKind: String, Codable, Sendable {
    case pattern
    case pathTrace
    case dotTap
    case ruleShift
    case beatBridge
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
    public let ruleShiftTrialCount: Int
    public let beatStepCounts: [Int]
    public let beatToleranceSeconds: Double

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
        tapTargetDiameter: Double = 64,
        ruleShiftTrialCount: Int = 2,
        beatStepCounts: [Int] = [3, 4],
        beatToleranceSeconds: Double = 0.45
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
        self.ruleShiftTrialCount = max(1, ruleShiftTrialCount)
        self.beatStepCounts = beatStepCounts.filter { $0 > 0 }
        self.beatToleranceSeconds = max(0.15, beatToleranceSeconds)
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
    /// Same score gates as `NextActivityAdaptationBuilder`.
    public static func recipes(from observations: [LearningObservation]) -> [PracticeRecipe] {
        let byDomain = Dictionary(uniqueKeysWithValues: observations.map { ($0.domain, $0) })
        var recipes: [PracticeRecipe] = []

        if let memory = byDomain[.visualWorkingMemory], memory.normalizedTaskScore < 0.8 {
            recipes.append(
                PracticeRecipe(
                    id: stableID(for: .visualWorkingMemory),
                    domain: .visualWorkingMemory,
                    activityKind: .pattern,
                    title: "Short prism practice",
                    studentPrompt: "Remember short prism groups. Practice only.",
                    educatorNote: "Shorter chunks with an unscored Prism Memory repeat.",
                    patternLengths: [2, 2, 3],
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
                    title: "One-step prism practice",
                    studentPrompt: "Watch one prism at a time, then tap the order. Practice only.",
                    educatorNote: "Presents symbols one at a time without score pressure.",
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
                    title: "Wide ribbon practice",
                    studentPrompt: "Trace the wider ribbon. Practice only.",
                    educatorNote: "Unscored Ribbon Run with a wider hit radius.",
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
                    title: "Large orb practice",
                    studentPrompt: "Tap the larger orbs at your own pace. Practice only.",
                    educatorNote: "Enlarged Orbit Tap targets without timing pressure.",
                    tapTargetCounts: [3, 3],
                    tapHitRadius: 0.18,
                    tapTargetDiameter: 72
                )
            )
        }

        if let rule = byDomain[.ruleShifting], rule.normalizedTaskScore < 0.8 {
            recipes.append(
                PracticeRecipe(
                    id: stableID(for: .ruleShifting),
                    domain: .ruleShifting,
                    activityKind: .ruleShift,
                    title: "Rule-shift practice",
                    studentPrompt: "Sort by the announced rule, then switch when told. Practice only.",
                    educatorNote: "Unscored Rule Shift Sort with fewer tokens.",
                    ruleShiftTrialCount: 2
                )
            )
        }

        if let rhythm = byDomain[.rhythmSequencing], rhythm.normalizedTaskScore < 0.8 {
            recipes.append(
                PracticeRecipe(
                    id: stableID(for: .rhythmSequencing),
                    domain: .rhythmSequencing,
                    activityKind: .beatBridge,
                    title: "Slow beat practice",
                    studentPrompt: "Tap stepping stones near each beat. Practice only.",
                    educatorNote: "Slower Beat Bridges with a wider on-beat window.",
                    beatStepCounts: [3, 4],
                    beatToleranceSeconds: 0.55
                )
            )
        }

        if recipes.isEmpty {
            recipes.append(
                PracticeRecipe(
                    id: UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000099")!,
                    domain: .visualWorkingMemory,
                    activityKind: .pattern,
                    title: "Comparable prism practice",
                    studentPrompt: "Try a short Prism Memory round. Practice only.",
                    educatorNote: "Gentle comparable practice when session scores were already strong.",
                    patternLengths: [2, 3, 4]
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
        case .ruleShifting:
            UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000005")!
        case .rhythmSequencing:
            UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000006")!
        }
    }
}

/// Educator-scored session runs all five Metal games (order shuffled by seed).
public enum SessionGameID: String, Codable, CaseIterable, Sendable {
    case prismMemory
    case ribbonRun
    case orbitTap
    case ruleShiftSort
    case beatBridges

    public var title: String {
        switch self {
        case .prismMemory: "Prism Memory"
        case .ribbonRun: "Ribbon Run"
        case .orbitTap: "Orbit Tap"
        case .ruleShiftSort: "Rule Shift Sort"
        case .beatBridges: "Beat Bridges"
        }
    }
}

public enum SessionPackBuilder {
    /// All five Metal games, shuffled from session seed so each round covers the full catalog.
    public static func scoredPack(seed: UInt64 = 2_026_080_3) -> [SessionGameID] {
        var generator = SeededGenerator(seed: seed)
        var pool = SessionGameID.allCases
        var pack: [SessionGameID] = []
        while !pool.isEmpty {
            let index = Int(generator.next() % UInt64(pool.count))
            pack.append(pool.remove(at: index))
        }
        return pack
    }
}
