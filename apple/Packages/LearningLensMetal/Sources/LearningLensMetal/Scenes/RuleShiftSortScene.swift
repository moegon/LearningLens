import Foundation
import LearningLensCore
import simd

@MainActor
public final class RuleShiftSortScene: MetalGameScene {
    public let title = "Rule Shift Sort"
    public private(set) var instruction = "Sort by color: left = red"
    public private(set) var progress: Double = 0
    public private(set) var isFinished = false
    public private(set) var objects: [RenderObject] = []

    private let trials: [RuleShiftTrial]
    private var trialIndex = 0
    private var tokenIndex = 0
    private var decisions: [RuleShiftDecision] = []
    private var results: [RuleShiftResult] = []
    private var events: [GameEvent] = []

    public var ruleShiftResults: [RuleShiftResult] { results }

    public init(practice: PracticeRecipe? = nil, seed: UInt64 = 2_026_080_3) {
        let count = practice?.ruleShiftTrialCount ?? 3
        self.trials = RuleShiftGenerator(seed: practice?.generatorSeed ?? seed)
            .makeTrials(count: count, tokensPerTrial: practice == nil ? 8 : 6)
        rebuild()
    }

    public func update(deltaTime: Float) {
        _ = deltaTime
        progress = Double(trialIndex) / Double(max(trials.count, 1))
    }

    public func handleTouchBegan(ray: TouchRay) {
        guard !isFinished else { return }
        let bins = objects.filter { $0.id.hasPrefix("bin-") }
        if let hit = TouchRaycaster.closestHit(ray: ray, objects: bins, radiusScale: 1.6) {
            applySort(choseLeft: hit.id == "bin-left")
            return
        }
        // Fallback: project to ground plane and sort by left/right half.
        let planeY: Float = 0.3
        guard abs(ray.direction.y) > 0.001 else { return }
        let t = (planeY - ray.origin.y) / ray.direction.y
        guard t > 0 else { return }
        let p = ray.point(at: t)
        applySort(choseLeft: p.x < 0)
    }

    public func drainEvents() -> [GameEvent] {
        defer { events.removeAll() }
        return events
    }

    private var currentTrial: RuleShiftTrial { trials[trialIndex] }
    private var currentToken: SortToken { currentTrial.tokens[tokenIndex] }
    private var currentRule: SortDimension { currentTrial.rule(at: tokenIndex) }

    private func applySort(choseLeft: Bool) {
        let token = currentToken
        let rule = currentRule
        let leftIsCorrect = RuleShiftScoring.isLeftCorrect(token: token, rule: rule)
        let correct = choseLeft == leftIsCorrect
        decisions.append(
            RuleShiftDecision(tokenID: token.id, choseLeftBin: choseLeft, correct: correct, rule: rule)
        )
        events.append(
            GameEvent(
                kind: .sortDecision,
                payload: ["correct": correct ? "1" : "0", "rule": rule.rawValue]
            )
        )
        if tokenIndex + 1 < currentTrial.tokens.count {
            tokenIndex += 1
            if tokenIndex == currentTrial.preSwitchCount {
                instruction = "Rule change! Sort by shape: left = circle"
            }
            rebuild()
        } else {
            results.append(RuleShiftResult(trial: currentTrial, decisions: decisions))
            decisions = []
            tokenIndex = 0
            if trialIndex + 1 < trials.count {
                trialIndex += 1
                instruction = "Sort by color: left = red"
                rebuild()
            } else {
                isFinished = true
                progress = 1
                instruction = "Rule Shift Sort complete"
                events.append(GameEvent(kind: .sceneFinished))
            }
        }
    }

    private func rebuild() {
        let token = currentToken
        let tokenColor: SIMD3<Float> = token.color == .red ? SIMD3(0.9, 0.25, 0.25) : SIMD3(0.25, 0.45, 0.95)
        let mesh: RenderObject.Mesh = token.shape == .circle ? .sphere : .box
        objects = [
            RenderObject(
                id: "bin-left",
                mesh: .capsule,
                position: SIMD3(-2.2, 0.3, 0),
                scale: SIMD3(1.4, 0.5, 1.4),
                color: SIMD3(0.2, 0.75, 0.4),
                highlighted: true
            ),
            RenderObject(
                id: "bin-right",
                mesh: .capsule,
                position: SIMD3(2.2, 0.3, 0),
                scale: SIMD3(1.4, 0.5, 1.4),
                color: SIMD3(0.75, 0.35, 0.2),
                highlighted: true
            ),
            RenderObject(
                id: "token",
                mesh: mesh,
                position: SIMD3(0, 1.2, 1.5),
                scale: SIMD3(0.9, 0.9, 0.9),
                color: tokenColor,
                highlighted: true
            )
        ]
    }
}
