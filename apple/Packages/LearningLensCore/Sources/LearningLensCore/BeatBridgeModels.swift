import Foundation

public struct BeatStep: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let dueOffsetSeconds: Double

    public init(id: UUID = UUID(), dueOffsetSeconds: Double) {
        self.id = id
        self.dueOffsetSeconds = max(0, dueOffsetSeconds)
    }
}

public struct BeatBridgeTrial: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let steps: [BeatStep]
    public let toleranceSeconds: Double
    /// Metronome interval used for count-in clicks before the first tap.
    public let intervalSeconds: Double
    /// Quiet lead-in beats sounded before the first tap target is due.
    public let countInBeats: Int

    public init(
        id: UUID = UUID(),
        steps: [BeatStep],
        toleranceSeconds: Double = 0.45,
        intervalSeconds: Double = 1.4,
        countInBeats: Int = 3
    ) {
        self.id = id
        self.steps = steps
        self.toleranceSeconds = max(0.15, toleranceSeconds)
        self.intervalSeconds = max(0.8, intervalSeconds)
        self.countInBeats = max(0, countInBeats)
    }

    /// Absolute cue times for count-in + each tap-target beat.
    public var allCueOffsets: [Double] {
        let firstDue = steps.first?.dueOffsetSeconds ?? intervalSeconds * Double(countInBeats + 1)
        var cues: [Double] = []
        for beat in 1...countInBeats {
            let offset = firstDue - intervalSeconds * Double(countInBeats - beat + 1)
            if offset >= 0.05 {
                cues.append(offset)
            }
        }
        cues.append(contentsOf: steps.map(\.dueOffsetSeconds))
        return cues
    }
}

public struct BeatHit: Codable, Equatable, Sendable {
    public let stepID: UUID
    public let tappedAtSeconds: Double
    public let onBeat: Bool

    public init(stepID: UUID, tappedAtSeconds: Double, onBeat: Bool) {
        self.stepID = stepID
        self.tappedAtSeconds = max(0, tappedAtSeconds)
        self.onBeat = onBeat
    }
}

public struct BeatBridgeResult: Codable, Equatable, Sendable {
    public let trial: BeatBridgeTrial
    public let hits: [BeatHit]
    public let hitRate: Double
    public let sequenceMatchRate: Double

    public init(trial: BeatBridgeTrial, hits: [BeatHit]) {
        self.trial = trial
        self.hits = hits
        let rate = trial.steps.isEmpty ? 0 : Double(hits.filter(\.onBeat).count) / Double(trial.steps.count)
        self.hitRate = min(max(rate, 0), 1)
        // Sequence match: ordered hits that correspond 1:1 with steps being on-beat.
        var matched = 0
        for (index, step) in trial.steps.enumerated() where index < hits.count {
            if hits[index].stepID == step.id && hits[index].onBeat {
                matched += 1
            }
        }
        self.sequenceMatchRate = trial.steps.isEmpty ? 0 : Double(matched) / Double(trial.steps.count)
    }
}

public struct BeatBridgeGenerator: Sendable {
    public let seed: UInt64

    public init(seed: UInt64 = 2_026_080_3) {
        self.seed = seed
    }

    /// Builds trials with a slow metronome (~1.3–1.6s) and a 3-beat audible count-in before taps.
    public func makeTrials(
        count: Int = 3,
        stepsPerTrial: [Int] = [4, 5, 6],
        countInBeats: Int = 3
    ) -> [BeatBridgeTrial] {
        var generator = SeededGenerator(seed: seed)
        let counts = stepsPerTrial.isEmpty ? Array(repeating: 4, count: count) : stepsPerTrial
        return (0..<max(count, 1)).map { index in
            let n = counts[min(index, counts.count - 1)]
            // Slow start: ~72–88 BPM-ish feel (1.35–1.60 seconds between tones).
            let interval = 1.35 + Double(generator.next() % 26) / 100.0
            let lead = Double(max(countInBeats, 0))
            let steps = (0..<n).map { step in
                BeatStep(dueOffsetSeconds: interval * (lead + Double(step + 1)))
            }
            return BeatBridgeTrial(
                steps: steps,
                toleranceSeconds: 0.45,
                intervalSeconds: interval,
                countInBeats: countInBeats
            )
        }
    }
}
