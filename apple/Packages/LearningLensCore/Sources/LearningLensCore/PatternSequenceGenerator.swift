import Foundation

public struct PatternSequenceGenerator: Sendable {
    public let seed: UInt64

    public static let defaultLengths = [2, 3, 4, 5, 6, 7]

    public init(seed: UInt64 = 2_026_080_3) {
        self.seed = seed
    }

    public func makeTrials(lengths: [Int] = Self.defaultLengths) -> [PatternTrial] {
        var generator = SeededGenerator(seed: seed)

        return lengths.filter { $0 > 0 }.map { length in
            var sequence: [PatternSymbol] = []
            sequence.reserveCapacity(length)

            while sequence.count < length {
                let candidate = PatternSymbol.allCases.randomElement(using: &generator) ?? .circle
                if candidate != sequence.last {
                    sequence.append(candidate)
                }
            }

            return PatternTrial(sequence: sequence)
        }
    }
}
