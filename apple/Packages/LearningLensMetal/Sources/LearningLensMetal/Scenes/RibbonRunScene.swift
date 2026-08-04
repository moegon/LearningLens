import Foundation
import LearningLensCore
import simd

@MainActor
public final class RibbonRunScene: MetalGameScene {
    public let title = "Ribbon Run"
    public private(set) var instruction = "Watch the example"
    public private(set) var progress: Double = 0
    public private(set) var isFinished = false
    public private(set) var objects: [RenderObject] = []

    private let trials: [PathTraceTrial]
    private var trialIndex = 0
    private var samples: [NormalizedPoint] = []
    private var results: [PathTraceResult] = []
    private var events: [GameEvent] = []
    private var startedAt = Date()
    private let hitRadius: Double
    private let beadScale: Float
    private var ribbonNodes: [SIMD3<Float>] = []
    private var phase: Phase = .demo
    private var demoElapsed: Float = 0
    private let demoDuration: Float = 1.8

    private enum Phase {
        case demo
        case tracing
    }

    public var pathResults: [PathTraceResult] { results }

    /// Exposed for tests: whether the scene currently accepts path samples.
    public var acceptsInput: Bool { phase == .tracing && !isFinished }

    public init(practice: PracticeRecipe? = nil, seed: UInt64 = 2_026_080_3) {
        let count = practice?.pathTrialCount ?? 3
        self.hitRadius = practice?.pathHitRadius ?? 0.08
        let guideWidth = practice?.pathGuideLineWidth ?? 18
        self.beadScale = Float(guideWidth / 18.0) * 0.28
        self.trials = PathTraceGenerator(seed: practice.map { $0.generatorSeed &+ 17 } ?? seed)
            .makeTrials(count: count)
        beginTrial(resetTimer: true)
    }

    public func update(deltaTime: Float) {
        guard !isFinished else { return }
        switch phase {
        case .demo:
            demoElapsed += deltaTime
            rebuildRibbon(ghostProgress: min(demoElapsed / demoDuration, 1))
            if demoElapsed >= demoDuration {
                beginTracing()
            }
        case .tracing:
            break
        }
        progress = (Double(trialIndex) + Double(samples.count) / 40.0) / Double(max(trials.count, 1))
    }

    public func handleTouchBegan(ray: TouchRay) {
        appendSample(from: ray)
    }

    public func handleTouchMoved(ray: TouchRay) {
        appendSample(from: ray)
    }

    public func handleTouchEnded(ray: TouchRay) {
        appendSample(from: ray)
        if acceptsInput, samples.count >= 8 {
            submit()
        }
    }

    public func drainEvents() -> [GameEvent] {
        defer { events.removeAll() }
        return events
    }

    public func submitCurrentIfReady() {
        if acceptsInput, samples.count >= 8 { submit() }
    }

    private func appendSample(from ray: TouchRay) {
        guard acceptsInput else { return }
        // Project ray onto y=0.2 plane for board sampling.
        let planeY: Float = 0.2
        guard abs(ray.direction.y) > 0.001 else { return }
        let t = (planeY - ray.origin.y) / ray.direction.y
        guard t > 0 else { return }
        let p = ray.point(at: t)
        let nx = Double((p.x + 3) / 6)
        let nz = Double((p.z + 3) / 6)
        let point = NormalizedPoint(x: min(max(nx, 0), 1), y: min(max(nz, 0), 1))
        samples.append(point)
        events.append(GameEvent(kind: .pathSampled))
        // Drop a trail sphere.
        let trailID = "trail-\(samples.count)"
        objects.append(
            RenderObject(
                id: trailID,
                mesh: .sphere,
                position: SIMD3(p.x, 0.35, p.z),
                scale: SIMD3(0.16, 0.16, 0.16),
                color: SIMD3(0.95, 0.9, 0.4)
            )
        )
        let ribbonBudget = ribbonNodes.count + 1
        if objects.count > ribbonBudget + 80 {
            objects.removeLast(objects.count - ribbonBudget - 40)
        }
    }

    private func submit() {
        let trial = trials[trialIndex]
        let attempt = PathTraceAttempt(
            trialID: trial.id,
            samples: samples,
            elapsedSeconds: Date().timeIntervalSince(startedAt)
        )
        results.append(PathTraceResult(trial: trial, attempt: attempt, hitRadius: hitRadius))
        events.append(GameEvent(kind: .trialCompleted, payload: ["trial": "\(trialIndex)"]))
        samples = []
        if trialIndex + 1 < trials.count {
            trialIndex += 1
            beginTrial(resetTimer: true)
            instruction = "Watch the example"
        } else {
            isFinished = true
            progress = 1
            instruction = "Ribbon Run complete"
            events.append(GameEvent(kind: .sceneFinished))
        }
    }

    private func beginTrial(resetTimer: Bool) {
        if resetTimer {
            startedAt = Date()
        }
        phase = .demo
        demoElapsed = 0
        samples = []
        instruction = trialIndex == 0
            ? "Watch the example"
            : "Watch example \(trialIndex + 1) of \(trials.count)"
        loadRibbonNodes()
        rebuildRibbon(ghostProgress: 0)
    }

    private func beginTracing() {
        phase = .tracing
        startedAt = Date()
        instruction = trialIndex == 0
            ? "Drag along the glowing ribbon"
            : "Trace ribbon \(trialIndex + 1) of \(trials.count)"
        rebuildRibbon(ghostProgress: nil)
        events.append(GameEvent(kind: .sequencePresented, payload: ["trial": "\(trialIndex)"]))
    }

    private func loadRibbonNodes() {
        let trial = trials[trialIndex]
        ribbonNodes = trial.sampledPath(sampleCount: 22).map { point in
            let x = Float(point.x) * 6 - 3
            let z = Float(point.y) * 6 - 3
            return SIMD3(x, 0.28, z)
        }
    }

    private func rebuildRibbon(ghostProgress: Float?) {
        var next: [RenderObject] = ribbonNodes.enumerated().map { index, position in
            RenderObject(
                id: "ribbon-\(index)",
                mesh: .sphere,
                position: position,
                scale: SIMD3(repeating: beadScale),
                color: SIMD3(0.28, 0.58, 1.0),
                highlighted: true
            )
        }

        if let ghostProgress, !ribbonNodes.isEmpty {
            let maxIndex = Float(ribbonNodes.count - 1)
            let position = interpolateRibbon(at: ghostProgress * maxIndex)
            next.append(
                RenderObject(
                    id: "ghost",
                    mesh: .sphere,
                    position: position + SIMD3(0, 0.12, 0),
                    scale: SIMD3(repeating: beadScale * 1.45),
                    color: SIMD3(0.75, 0.92, 1.0),
                    highlighted: true
                )
            )
        }

        // Keep any trail spheres while tracing.
        if phase == .tracing {
            let trails = objects.filter { $0.id.hasPrefix("trail-") }
            next.append(contentsOf: trails)
        }
        objects = next
    }

    private func interpolateRibbon(at floatIndex: Float) -> SIMD3<Float> {
        guard !ribbonNodes.isEmpty else { return .zero }
        if ribbonNodes.count == 1 { return ribbonNodes[0] }
        let clamped = min(max(floatIndex, 0), Float(ribbonNodes.count - 1))
        let lower = Int(clamped)
        let upper = min(lower + 1, ribbonNodes.count - 1)
        let t = clamped - Float(lower)
        return ribbonNodes[lower] * (1 - t) + ribbonNodes[upper] * t
    }
}
