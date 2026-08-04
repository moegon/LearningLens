import Foundation
import LearningLensCore
import simd

@MainActor
public final class OrbitTapScene: MetalGameScene {
    public let title = "Orbit Tap"
    public private(set) var instruction = "Watch the glowing orb"
    public private(set) var progress: Double = 0
    public private(set) var isFinished = false
    public private(set) var objects: [RenderObject] = []

    private let trials: [DotTapTrial]
    private var trialIndex = 0
    private var targetIndex = 0
    private var responses: [DotTapResponse] = []
    private var results: [DotTapResult] = []
    private var events: [GameEvent] = []
    private var shownAt = Date()
    private let hitRadius: Double
    private let sphereScale: Float
    private var spin: Float = 0
    private var phase: Phase = .demo
    private var demoElapsed: Float = 0
    private let demoDuration: Float = 1.0

    private enum Phase {
        case demo
        case playing
    }

    public var tapResults: [DotTapResult] { results }

    /// Exposed for tests: whether taps are currently scored.
    public var acceptsInput: Bool { phase == .playing && !isFinished }

    public init(practice: PracticeRecipe? = nil, seed: UInt64 = 2_026_080_3) {
        let counts = practice?.tapTargetCounts ?? [4, 5, 6]
        self.hitRadius = practice?.tapHitRadius ?? 0.10
        self.sphereScale = Float((practice?.tapTargetDiameter ?? 44) / 44.0) * 0.55
        self.trials = DotTapGenerator(seed: practice.map { $0.generatorSeed &+ 31 } ?? seed)
            .makeTrials(targetCounts: counts)
        beginTarget(withDemo: true)
    }

    public func update(deltaTime: Float) {
        guard !isFinished else { return }
        spin += deltaTime

        switch phase {
        case .demo:
            demoElapsed += deltaTime
            rebuildCurrentTarget(demoProgress: min(demoElapsed / demoDuration, 1))
            if demoElapsed >= demoDuration {
                beginPlaying()
            }
        case .playing:
            rebuildCurrentTarget(demoProgress: nil)
        }

        let totalTargets = trials.reduce(0) { $0 + $1.targets.count }
        let done = results.reduce(0) { $0 + $1.trial.targets.count } + targetIndex
        progress = Double(done) / Double(max(totalTargets, 1))
    }

    public func handleTouchBegan(ray: TouchRay) {
        guard acceptsInput, let target = currentTarget else { return }
        let world = worldPosition(for: target)
        let probe = RenderObject(
            id: target.id.uuidString,
            mesh: .sphere,
            position: world,
            scale: SIMD3(repeating: sphereScale),
            color: SIMD3(1, 0.55, 0.2)
        )
        let hit = probe.intersects(ray: ray, radiusScale: Float(hitRadius / 0.10)) != nil
        record(hit: hit, position: target.position)
    }

    public func drainEvents() -> [GameEvent] {
        defer { events.removeAll() }
        return events
    }

    private var currentTrial: DotTapTrial { trials[trialIndex] }
    private var currentTarget: DotTapTarget? {
        guard targetIndex < currentTrial.targets.count else { return nil }
        return currentTrial.targets[targetIndex]
    }

    private func record(hit: Bool, position: NormalizedPoint) {
        guard let target = currentTarget else { return }
        responses.append(
            DotTapResponse(
                targetID: target.id,
                hit: hit,
                latencySeconds: Date().timeIntervalSince(shownAt),
                tapPosition: position
            )
        )
        events.append(GameEvent(kind: hit ? .targetHit : .targetMissed))
        if targetIndex + 1 < currentTrial.targets.count {
            targetIndex += 1
            beginTarget(withDemo: false)
        } else {
            finishRound()
        }
    }

    private func finishRound() {
        let attempt = DotTapAttempt(trialID: currentTrial.id, responses: responses)
        results.append(DotTapResult(trial: currentTrial, attempt: attempt))
        responses = []
        targetIndex = 0
        if trialIndex + 1 < trials.count {
            trialIndex += 1
            instruction = "Watch the glowing orb"
            beginTarget(withDemo: true)
        } else {
            isFinished = true
            progress = 1
            instruction = "Orbit Tap complete"
            objects = []
            events.append(GameEvent(kind: .sceneFinished))
        }
    }

    private func beginTarget(withDemo: Bool) {
        shownAt = Date()
        if withDemo {
            phase = .demo
            demoElapsed = 0
            instruction = trialIndex == 0
                ? "Watch the glowing orb"
                : "Round \(trialIndex + 1) of \(trials.count) — watch"
            rebuildCurrentTarget(demoProgress: 0)
        } else {
            phase = .playing
            instruction = trialIndex == 0
                ? "Tap each glowing orb"
                : "Round \(trialIndex + 1) of \(trials.count)"
            rebuildCurrentTarget(demoProgress: nil)
        }
    }

    private func beginPlaying() {
        phase = .playing
        shownAt = Date()
        instruction = trialIndex == 0
            ? "Tap each glowing orb"
            : "Round \(trialIndex + 1) of \(trials.count)"
        rebuildCurrentTarget(demoProgress: nil)
        events.append(GameEvent(kind: .sequencePresented, payload: ["trial": "\(trialIndex)"]))
    }

    private func rebuildCurrentTarget(demoProgress: Float?) {
        guard let target = currentTarget else {
            objects = []
            return
        }
        let world = worldPosition(for: target)
        let bobY = 0.6 + sin(spin * 2) * 0.08
        var position = world
        position.y = bobY

        var pulseScale = sphereScale
        if let demoProgress {
            pulseScale = sphereScale * (1.0 + 0.22 * sin(demoProgress * .pi * 4))
        }

        var next: [RenderObject] = [
            RenderObject(
                id: target.id.uuidString,
                mesh: .sphere,
                position: position,
                scale: SIMD3(repeating: pulseScale),
                color: SIMD3(1.0, 0.55, 0.2),
                highlighted: true,
                rotatableY: spin
            )
        ]

        if let demoProgress {
            // Soft pulse ring as a flattened disc below the orb (avoids concentric depth occlusion).
            let ringScale = sphereScale * (1.8 + 0.35 * sin(demoProgress * .pi * 3))
            next.insert(
                RenderObject(
                    id: "halo",
                    mesh: .sphere,
                    position: SIMD3(position.x, 0.12, position.z),
                    scale: SIMD3(ringScale, 0.06, ringScale),
                    color: SIMD3(1.0, 0.72, 0.35),
                    highlighted: true
                ),
                at: 0
            )
        }

        objects = next
    }

    private func worldPosition(for target: DotTapTarget) -> SIMD3<Float> {
        let x = Float(target.position.x) * 5 - 2.5
        let z = Float(target.position.y) * 5 - 2.5
        return SIMD3(x, 0.7, z)
    }
}
