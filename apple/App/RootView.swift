import LearningLensCore
import SwiftUI

struct RootView: View {
    @State private var phase: AppPhase = .welcome
    @State private var pack: [SessionGameID] = []
    @State private var packIndex = 0
    @State private var scoresSession = false
    @State private var patternResults: [PatternTrialResult] = []
    @State private var pathResults: [PathTraceResult] = []
    @State private var tapResults: [DotTapResult] = []
    @State private var ruleResults: [RuleShiftResult] = []
    @State private var beatResults: [BeatBridgeResult] = []
    @State private var practiceCompletionNotice: String?

    var body: some View {
        NavigationStack {
            Group {
                switch phase {
                case .welcome:
                    WelcomeView {
                        phase = .menu
                    }
                case .menu:
                    MainMenuView(
                        onStartFullSession: {
                            resetSession()
                            scoresSession = true
                            pack = SessionPackBuilder.scoredPack(seed: UInt64(Date().timeIntervalSince1970))
                            packIndex = 0
                            phase = .playing(pack[0])
                        },
                        onStartGame: { game in
                            resetSession()
                            scoresSession = false
                            pack = [game]
                            packIndex = 0
                            phase = .playing(game)
                        },
                        onShowWelcome: {
                            phase = .welcome
                        }
                    )
                case let .playing(gameID):
                    MetalGameHostView(
                        gameID: gameID,
                        onCancel: {
                            resetSession()
                            phase = .menu
                        },
                        onPatternComplete: { results in
                            patternResults = results
                            advancePack()
                        },
                        onPathComplete: { results in
                            pathResults = results
                            advancePack()
                        },
                        onTapComplete: { results in
                            tapResults = results
                            advancePack()
                        },
                        onRuleComplete: { results in
                            ruleResults = results
                            advancePack()
                        },
                        onBeatComplete: { results in
                            beatResults = results
                            advancePack()
                        }
                    )
                    // Force a fresh host+Metal scene per pack slot. Without this,
                    // SwiftUI reuses @State (didFinish / OrbitTap scene) and later games never start.
                    .id("\(packIndex)-\(gameID.rawValue)-\(scoresSession)")
                case let .profile(profile):
                    ProfileView(
                        profile: profile,
                        practiceCompletionNotice: practiceCompletionNotice,
                        onDismissPracticeNotice: { practiceCompletionNotice = nil },
                        onStartPractice: { recipe in
                            practiceCompletionNotice = nil
                            phase = .practice(profile, recipe)
                        },
                        onDiscard: {
                            resetSession()
                            phase = .menu
                        }
                    )
                case let .practice(profile, recipe):
                    practiceView(profile: profile, recipe: recipe)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.gray.opacity(0.06))
        }
    }

    @ViewBuilder
    private func practiceView(profile: LearningProfile, recipe: PracticeRecipe) -> some View {
        let gameID: SessionGameID = switch recipe.activityKind {
        case .pattern: .prismMemory
        case .pathTrace: .ribbonRun
        case .dotTap: .orbitTap
        case .ruleShift: .ruleShiftSort
        case .beatBridge: .beatBridges
        }
        MetalGameHostView(
            gameID: gameID,
            practice: recipe,
            onCancel: { phase = .profile(profile) },
            onPatternComplete: { _ in finishPractice(recipe: recipe, profile: profile) },
            onPathComplete: { _ in finishPractice(recipe: recipe, profile: profile) },
            onTapComplete: { _ in finishPractice(recipe: recipe, profile: profile) },
            onRuleComplete: { _ in finishPractice(recipe: recipe, profile: profile) },
            onBeatComplete: { _ in finishPractice(recipe: recipe, profile: profile) }
        )
        .id("practice-\(recipe.id.uuidString)")
    }

    private func advancePack() {
        if packIndex + 1 < pack.count {
            packIndex += 1
            phase = .playing(pack[packIndex])
            return
        }
        if scoresSession {
            finishSession()
        } else {
            // Single-game try from the menu — no observation profile.
            resetSession()
            phase = .menu
        }
    }

    private func finishSession() {
        if let profile = SessionObservationMerger.mergeSession(
            patternResults: patternResults,
            pathResults: pathResults,
            tapResults: tapResults,
            ruleShiftResults: ruleResults,
            beatBridgeResults: beatResults
        ) {
            practiceCompletionNotice = nil
            phase = .profile(profile)
        } else {
            resetSession()
            phase = .menu
        }
    }

    private func finishPractice(recipe: PracticeRecipe, profile: LearningProfile) {
        practiceCompletionNotice = "Finished “\(recipe.title)” for \(recipe.domain.rawValue)."
        phase = .profile(profile)
    }

    private func resetSession() {
        packIndex = 0
        pack = []
        scoresSession = false
        patternResults = []
        pathResults = []
        tapResults = []
        ruleResults = []
        beatResults = []
        practiceCompletionNotice = nil
    }
}

private enum AppPhase {
    case welcome
    case menu
    case playing(SessionGameID)
    case profile(LearningProfile)
    case practice(LearningProfile, PracticeRecipe)
}
