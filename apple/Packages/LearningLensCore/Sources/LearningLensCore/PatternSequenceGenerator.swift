import Foundation

public struct PatternSequenceGenerator: Sendable {
    public let seed: UInt64

    public init(seed: UInt64 = 2_026_080_3) {
        self.seed = seed
    }

    public func makeTrials(lengths: [Int] = [2, 3, 4, 5]) -> [PatternTrial] {
        var generator = LinearCongruentialGenerator(seed: seed)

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

private struct LinearCongruentialGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    mutating func next() -> UInt64 {
        state = 2_862_933_555_777_941_757 &* state &+ 3_037_000_493
        return state
    }
}
