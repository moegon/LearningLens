import Foundation

public enum PatternSymbol: String, CaseIterable, Codable, Identifiable, Sendable {
    case circle
    case triangle
    case square
    case star

    public var id: String { rawValue }

    public var glyph: String {
        switch self {
        case .circle: "●"
        case .triangle: "▲"
        case .square: "■"
        case .star: "★"
        }
    }

    public var displayName: String {
        rawValue.capitalized
    }
}

public struct PatternTrial: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let sequence: [PatternSymbol]

    public init(id: UUID = UUID(), sequence: [PatternSymbol]) {
        self.id = id
        self.sequence = sequence
    }
}

public struct PatternAttempt: Codable, Equatable, Sendable {
    public let trialID: UUID
    public let response: [PatternSymbol]
    public let elapsedSeconds: Double

    public init(trialID: UUID, response: [PatternSymbol], elapsedSeconds: Double) {
        self.trialID = trialID
        self.response = response
        self.elapsedSeconds = max(0, elapsedSeconds)
    }
}

public struct PatternTrialResult: Codable, Equatable, Sendable {
    public let trial: PatternTrial
    public let attempt: PatternAttempt
    public let correctPositionCount: Int
    public let errorCount: Int
    public let accuracy: Double
    public let isExactMatch: Bool

    public init(trial: PatternTrial, attempt: PatternAttempt) {
        self.trial = trial
        self.attempt = attempt

        let matchingPositions = zip(trial.sequence, attempt.response)
            .filter { expected, actual in expected == actual }
            .count
        let comparedLength = max(trial.sequence.count, attempt.response.count)

        correctPositionCount = matchingPositions
        errorCount = max(0, comparedLength - matchingPositions)
        accuracy = trial.sequence.isEmpty
            ? 0
            : Double(matchingPositions) / Double(trial.sequence.count)
        isExactMatch = trial.sequence == attempt.response
    }
}
