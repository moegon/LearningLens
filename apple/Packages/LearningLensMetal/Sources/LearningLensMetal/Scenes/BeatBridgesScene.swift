import Foundation
import LearningLensCore
import simd

@MainActor
public final class BeatBridgesScene: MetalGameScene {
    public let title = "Beat Bridges"
    public private(set) var instruction = "Listen to the slow count-in…"
    public private(set) var progress: Double = 0
    public private(set) var isFinished = false
    public private(set) var objects: [RenderObject] = []

    private let trials: [BeatBridgeTrial]
    private var trialIndex = 0
    private var stepIndex = 0
    private var hits: [BeatHit] = []
    private var results: [BeatBridgeResult] = []
    private var events: [GameEvent] = []
    private var elapsed: Float = 0
    private var tolerance: Double
    private var registering = false

    private let audio = BeatCuePlayer()
    private var cueOffsets: [Double] = []
    private var nextCueIndex = 0
    private var acceptsTaps = false

    public var beatBridgeResults: [BeatBridgeResult] { results }

    public init(practice: PracticeRecipe? = nil, seed: UInt64 = 2_026_080_3) {
        let steps = practice?.beatStepCounts ?? [4, 5, 6]
        self.tolerance = practice?.beatToleranceSeconds ?? 0.45
        var generated = BeatBridgeGenerator(seed: practice?.generatorSeed ?? seed)
            .makeTrials(count: steps.count, stepsPerTrial: steps, countInBeats: 3)
        if let practice {
            generated = generated.map {
                BeatBridgeTrial(
                    id: $0.id,
                    steps: $0.steps,
                    toleranceSeconds: practice.beatToleranceSeconds,
                    intervalSeconds: $0.intervalSeconds,
                    countInBeats: $0.countInBeats
                )
            }
        }
        self.trials = generated
        prepareTrial()
    }

    public func update(deltaTime: Float) {
        elapsed += deltaTime
        guard !isFinished, !registering else { return }

        playDueCues()

        let trial = trials[trialIndex]
        let firstDue = trial.steps.first?.dueOffsetSeconds ?? 0
        if !acceptsTaps, Double(elapsed) >= firstDue - trial.toleranceSeconds {
            acceptsTaps = true
            instruction = "Tap each glowing stone near the beat"
            rebuildStones()
        }

        if acceptsTaps, stepIndex < trial.steps.count {
            let due = trial.steps[stepIndex].dueOffsetSeconds
            // Auto-miss if far past window.
            if Double(elapsed) > due + tolerance * 1.5 {
                register(onBeat: false)
            }
        }

        // Pulse active stone once taps are live.
        if acceptsTaps, stepIndex < objects.count {
            objects[stepIndex].highlighted = true
            objects[stepIndex].position.y = 0.35 + sin(elapsed * 4) * 0.05
        }
        progress = Double(trialIndex) / Double(max(trials.count, 1))
    }

    public func handleTouchBegan(ray: TouchRay) {
        guard acceptsTaps, !isFinished, !registering, stepIndex < trials[trialIndex].steps.count else { return }
        guard let hit = TouchRaycaster.closestHit(ray: ray, objects: objects, radiusScale: 1.4) else { return }
        guard hit.id.hasPrefix("stone-") else { return }
        let due = trials[trialIndex].steps[stepIndex].dueOffsetSeconds
        let onBeat = abs(Double(elapsed) - due) <= tolerance
        register(onBeat: onBeat)
    }

    public func drainEvents() -> [GameEvent] {
        defer { events.removeAll() }
        return events
    }

    private func playDueCues() {
        let countIn = trials[trialIndex].countInBeats
        while nextCueIndex < cueOffsets.count, Double(elapsed) >= cueOffsets[nextCueIndex] {
            let isCountIn = nextCueIndex < countIn
            audio.playBeat(accent: !isCountIn)
            nextCueIndex += 1
        }
    }

    private func register(onBeat: Bool) {
        guard !registering, !isFinished else { return }
        registering = true
        defer { registering = false }
        let trial = trials[trialIndex]
        guard stepIndex < trial.steps.count else { return }
        let step = trial.steps[stepIndex]
        hits.append(BeatHit(stepID: step.id, tappedAtSeconds: Double(elapsed), onBeat: onBeat))
        events.append(GameEvent(kind: onBeat ? .beatHit : .beatMissed))
        if onBeat {
            audio.playBeat(accent: true)
        }
        stepIndex += 1
        if stepIndex >= trial.steps.count {
            results.append(BeatBridgeResult(trial: trial, hits: hits))
            hits = []
            if trialIndex + 1 < trials.count {
                trialIndex += 1
                prepareTrial()
                instruction = "Bridge \(trialIndex + 1) of \(trials.count) — listen to the count-in…"
            } else {
                isFinished = true
                progress = 1
                instruction = "Beat Bridges complete"
                objects = []
                audio.stop()
                events.append(GameEvent(kind: .sceneFinished))
            }
        } else {
            rebuildStones()
        }
    }

    private func prepareTrial() {
        stepIndex = 0
        elapsed = 0
        acceptsTaps = false
        nextCueIndex = 0
        cueOffsets = trials[trialIndex].allCueOffsets
        instruction = trialIndex == 0
            ? "Listen to the slow count-in…"
            : "Bridge \(trialIndex + 1) of \(trials.count) — listen…"
        rebuildStones()
    }

    private func rebuildStones() {
        let count = trials[trialIndex].steps.count
        objects = (0..<count).map { index in
            let x = Float(index) * 1.2 - Float(count - 1) * 0.6
            let active = acceptsTaps && index == stepIndex
            return RenderObject(
                id: "stone-\(index)",
                mesh: .capsule,
                position: SIMD3(x, 0.35, 0),
                scale: SIMD3(0.7, 0.25, 0.7),
                color: active ? SIMD3(0.95, 0.8, 0.25) : SIMD3(0.35, 0.55, 0.85),
                highlighted: active
            )
        }
    }
}
