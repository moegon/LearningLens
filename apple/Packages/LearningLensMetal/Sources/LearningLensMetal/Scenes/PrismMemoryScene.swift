import Foundation
import LearningLensCore
import simd

@MainActor
public final class PrismMemoryScene: MetalGameScene {
    public let title = "Prism Memory"
    public private(set) var instruction = "Watch the glowing prisms"
    public private(set) var progress: Double = 0
    public private(set) var isFinished = false
    public private(set) var objects: [RenderObject] = []

    private let trials: [PatternTrial]
    private var trialIndex = 0
    private var phase: Phase = .presenting
    private var presentIndex = 0
    private var presentElapsed: Float = 0
    private var response: [PatternSymbol] = []
    private var results: [PatternTrialResult] = []
    private var events: [GameEvent] = []
    private var inputStarted = Date()
    private let presentOneAtATime: Bool
    private let displaySeconds: Float
    private let blockPositions: [SIMD3<Float>]

    private enum Phase {
        case presenting
        case responding
        case between
    }

    public var patternResults: [PatternTrialResult] { results }

    public init(practice: PracticeRecipe? = nil, seed: UInt64 = 2_026_080_3) {
        let lengths = practice?.patternLengths ?? PatternSequenceGenerator.defaultLengths
        self.presentOneAtATime = practice?.presentOneAtATime ?? false
        self.displaySeconds = Float(practice?.patternDisplaySeconds ?? 2.0)
        self.trials = PatternSequenceGenerator(seed: practice?.generatorSeed ?? seed).makeTrials(lengths: lengths)
        self.blockPositions = PatternSymbol.allCases.indices.map { index in
            let angle = Float(index) * (.pi * 2 / Float(PatternSymbol.allCases.count)) - (.pi / 4)
            return SIMD3(cos(angle) * 2.2, 0.45, sin(angle) * 2.2)
        }
        rebuildBase(highlightSymbol: nil)
    }

    public func update(deltaTime: Float) {
        guard !isFinished else { return }
        switch phase {
        case .presenting:
            presentElapsed += deltaTime
            if presentOneAtATime {
                let symbol = currentTrial.sequence[presentIndex]
                rebuildBase(highlightSymbol: symbol)
                if presentElapsed >= displaySeconds {
                    presentElapsed = 0
                    presentIndex += 1
                    if presentIndex >= currentTrial.sequence.count {
                        beginResponding()
                    }
                }
            } else {
                // Pulse through sequence quickly then hold last.
                let step = displaySeconds / Float(max(currentTrial.sequence.count, 1))
                let idx = min(Int(presentElapsed / max(step, 0.01)), currentTrial.sequence.count - 1)
                rebuildBase(highlightSymbol: currentTrial.sequence[idx])
                if presentElapsed >= displaySeconds {
                    beginResponding()
                }
            }
        case .between:
            presentElapsed += deltaTime
            if presentElapsed > 0.4 {
                advanceOrFinish()
            }
        case .responding:
            break
        }
        progress = Double(trialIndex) / Double(max(trials.count, 1))
    }

    public func handleTouchBegan(ray: TouchRay) {
        guard phase == .responding, !isFinished else { return }
        guard let hit = TouchRaycaster.closestHit(ray: ray, objects: objects, radiusScale: 1.5) else { return }
        guard let symbol = PatternSymbol(rawValue: hit.id) else { return }
        guard response.count < currentTrial.sequence.count else { return }
        response.append(symbol)
        events.append(GameEvent(kind: .responseAppended, payload: ["symbol": symbol.rawValue]))
        rebuildBase(highlightSymbol: symbol)
        if response.count == currentTrial.sequence.count {
            finishTrial()
        }
    }

    public func drainEvents() -> [GameEvent] {
        defer { events.removeAll() }
        return events
    }

    private var currentTrial: PatternTrial { trials[trialIndex] }

    private func beginResponding() {
        phase = .responding
        response = []
        inputStarted = Date()
        instruction = "Tap the prisms in the same order"
        rebuildBase(highlightSymbol: nil)
        events.append(GameEvent(kind: .sequencePresented, payload: ["length": "\(currentTrial.sequence.count)"]))
    }

    private func finishTrial() {
        let attempt = PatternAttempt(
            trialID: currentTrial.id,
            response: response,
            elapsedSeconds: Date().timeIntervalSince(inputStarted)
        )
        results.append(PatternTrialResult(trial: currentTrial, attempt: attempt))
        events.append(GameEvent(kind: .trialCompleted, payload: ["trial": "\(trialIndex)"]))
        phase = .between
        presentElapsed = 0
        instruction = "Next pattern coming up"
    }

    private func advanceOrFinish() {
        if trialIndex + 1 < trials.count {
            trialIndex += 1
            phase = .presenting
            presentIndex = 0
            presentElapsed = 0
            instruction = "Watch the glowing prisms"
            rebuildBase(highlightSymbol: nil)
        } else {
            isFinished = true
            progress = 1
            instruction = "Prism Memory complete"
            events.append(GameEvent(kind: .sceneFinished))
        }
    }

    private func rebuildBase(highlightSymbol: PatternSymbol?) {
        objects = PatternSymbol.allCases.enumerated().map { index, symbol in
            let color: SIMD3<Float> = switch symbol {
            case .circle: SIMD3(0.25, 0.65, 1.0)
            case .triangle: SIMD3(0.95, 0.45, 0.2)
            case .square: SIMD3(0.35, 0.9, 0.45)
            case .star: SIMD3(0.95, 0.85, 0.25)
            }
            return RenderObject(
                id: symbol.rawValue,
                mesh: .box,
                position: blockPositions[index],
                scale: SIMD3(0.75, 0.75, 0.75),
                color: color,
                highlighted: highlightSymbol == symbol,
                rotatableY: Float(index) * 0.15
            )
        }
    }
}
