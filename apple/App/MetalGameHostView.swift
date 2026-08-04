import LearningLensCore
import LearningLensMetal
import SwiftUI

struct MetalGameHostView: View {
    let gameID: SessionGameID
    var practice: PracticeRecipe?
    let onCancel: () -> Void
    let onPatternComplete: ([PatternTrialResult]) -> Void
    let onPathComplete: ([PathTraceResult]) -> Void
    let onTapComplete: ([DotTapResult]) -> Void
    let onRuleComplete: ([RuleShiftResult]) -> Void
    let onBeatComplete: ([BeatBridgeResult]) -> Void

    @State private var sceneBox: SceneBox
    @State private var instruction: String
    @State private var progress: Double = 0
    @State private var title: String
    @State private var didFinish = false

    init(
        gameID: SessionGameID,
        practice: PracticeRecipe? = nil,
        onCancel: @escaping () -> Void,
        onPatternComplete: @escaping ([PatternTrialResult]) -> Void = { _ in },
        onPathComplete: @escaping ([PathTraceResult]) -> Void = { _ in },
        onTapComplete: @escaping ([DotTapResult]) -> Void = { _ in },
        onRuleComplete: @escaping ([RuleShiftResult]) -> Void = { _ in },
        onBeatComplete: @escaping ([BeatBridgeResult]) -> Void = { _ in }
    ) {
        self.gameID = gameID
        self.practice = practice
        self.onCancel = onCancel
        self.onPatternComplete = onPatternComplete
        self.onPathComplete = onPathComplete
        self.onTapComplete = onTapComplete
        self.onRuleComplete = onRuleComplete
        self.onBeatComplete = onBeatComplete
        let built = Self.makeScene(gameID: gameID, practice: practice)
        _sceneBox = State(initialValue: SceneBox(scene: built))
        _instruction = State(initialValue: built.instruction)
        _title = State(initialValue: built.title)
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button(practice == nil ? "Back to menu" : "Back to observations", role: .cancel, action: onCancel)
                Spacer()
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }

            if practice != nil {
                Text("Practice only — Metal 3D round, not saved to observations.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            ProgressView(value: progress)
            Text(instruction)
                .font(.title3.bold())
                .frame(maxWidth: .infinity, alignment: .leading)

            MetalGameCanvas(scene: sceneBox.scene, hitRadiusScale: 1.25) {
                finish()
            }
            .id(ObjectIdentifier(sceneBox))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .stroke(.secondary.opacity(0.2))
            }

            if gameID == .ribbonRun {
                Button("Submit ribbon") {
                    (sceneBox.scene as? RibbonRunScene)?.submitCurrentIfReady()
                    refreshChrome()
                    if sceneBox.scene.isFinished { finish() }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .onReceive(Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()) { _ in
            refreshChrome()
            if sceneBox.scene.isFinished { finish() }
        }
        .navigationTitle(title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private func refreshChrome() {
        instruction = sceneBox.scene.instruction
        progress = sceneBox.scene.progress
        title = sceneBox.scene.title
    }

    private func finish() {
        guard !didFinish else { return }
        didFinish = true
        // Always advance the pack even if a cast somehow fails — otherwise sessions stick.
        switch gameID {
        case .prismMemory:
            onPatternComplete((sceneBox.scene as? PrismMemoryScene)?.patternResults ?? [])
        case .ribbonRun:
            onPathComplete((sceneBox.scene as? RibbonRunScene)?.pathResults ?? [])
        case .orbitTap:
            onTapComplete((sceneBox.scene as? OrbitTapScene)?.tapResults ?? [])
        case .ruleShiftSort:
            onRuleComplete((sceneBox.scene as? RuleShiftSortScene)?.ruleShiftResults ?? [])
        case .beatBridges:
            onBeatComplete((sceneBox.scene as? BeatBridgesScene)?.beatBridgeResults ?? [])
        }
    }

    private static func makeScene(gameID: SessionGameID, practice: PracticeRecipe?) -> any MetalGameScene {
        switch gameID {
        case .prismMemory: PrismMemoryScene(practice: practice)
        case .ribbonRun: RibbonRunScene(practice: practice)
        case .orbitTap: OrbitTapScene(practice: practice)
        case .ruleShiftSort: RuleShiftSortScene(practice: practice)
        case .beatBridges: BeatBridgesScene(practice: practice)
        }
    }
}

@MainActor
private final class SceneBox {
    let scene: any MetalGameScene
    init(scene: any MetalGameScene) { self.scene = scene }
}
