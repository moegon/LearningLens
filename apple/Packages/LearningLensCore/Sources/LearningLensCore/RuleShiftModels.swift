import Foundation

public enum SortDimension: String, Codable, Sendable, CaseIterable {
    case color
    case shape
}

public enum TokenColor: String, Codable, Sendable, CaseIterable {
    case red
    case blue
}

public enum TokenShape: String, Codable, Sendable, CaseIterable {
    case circle
    case square
}

public struct SortToken: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let color: TokenColor
    public let shape: TokenShape

    public init(id: UUID = UUID(), color: TokenColor, shape: TokenShape) {
        self.id = id
        self.color = color
        self.shape = shape
    }
}

public struct RuleShiftTrial: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let preSwitchRule: SortDimension
    public let postSwitchRule: SortDimension
    public let tokens: [SortToken]
    public let preSwitchCount: Int

    public init(
        id: UUID = UUID(),
        preSwitchRule: SortDimension = .color,
        postSwitchRule: SortDimension = .shape,
        tokens: [SortToken],
        preSwitchCount: Int = 4
    ) {
        self.id = id
        self.preSwitchRule = preSwitchRule
        self.postSwitchRule = postSwitchRule
        self.tokens = tokens
        self.preSwitchCount = min(max(preSwitchCount, 1), max(tokens.count - 1, 1))
    }

    public func rule(at index: Int) -> SortDimension {
        index < preSwitchCount ? preSwitchRule : postSwitchRule
    }
}

public struct RuleShiftDecision: Codable, Equatable, Sendable {
    public let tokenID: UUID
    public let choseLeftBin: Bool
    public let correct: Bool
    public let rule: SortDimension

    public init(tokenID: UUID, choseLeftBin: Bool, correct: Bool, rule: SortDimension) {
        self.tokenID = tokenID
        self.choseLeftBin = choseLeftBin
        self.correct = correct
        self.rule = rule
    }
}

public struct RuleShiftResult: Codable, Equatable, Sendable {
    public let trial: RuleShiftTrial
    public let decisions: [RuleShiftDecision]
    public let preSwitchAccuracy: Double
    public let postSwitchAccuracy: Double
    public let accuracy: Double

    public init(trial: RuleShiftTrial, decisions: [RuleShiftDecision]) {
        self.trial = trial
        self.decisions = decisions
        let pre = decisions.filter { $0.rule == trial.preSwitchRule }
        let post = decisions.filter { $0.rule == trial.postSwitchRule }
        let preAcc = pre.isEmpty ? 0 : Double(pre.filter(\.correct).count) / Double(pre.count)
        let postAcc = post.isEmpty ? 0 : Double(post.filter(\.correct).count) / Double(post.count)
        self.preSwitchAccuracy = preAcc
        self.postSwitchAccuracy = postAcc
        // Weight post-switch more — that is the flexibility observation.
        self.accuracy = min(max(0.35 * preAcc + 0.65 * postAcc, 0), 1)
    }
}

public struct RuleShiftGenerator: Sendable {
    public let seed: UInt64

    public init(seed: UInt64 = 2_026_080_3) {
        self.seed = seed
    }

    public func makeTrials(count: Int = 3, tokensPerTrial: Int = 8) -> [RuleShiftTrial] {
        var generator = SeededGenerator(seed: seed)
        return (0..<max(count, 1)).map { _ in
            let tokens = (0..<tokensPerTrial).map { _ in
                SortToken(
                    color: TokenColor.allCases.randomElement(using: &generator) ?? .red,
                    shape: TokenShape.allCases.randomElement(using: &generator) ?? .circle
                )
            }
            return RuleShiftTrial(tokens: tokens, preSwitchCount: tokensPerTrial / 2)
        }
    }
}

public enum RuleShiftScoring {
    /// Left bin matches red (color rule) or circle (shape rule).
    public static func isLeftCorrect(token: SortToken, rule: SortDimension) -> Bool {
        switch rule {
        case .color: token.color == .red
        case .shape: token.shape == .circle
        }
    }
}
