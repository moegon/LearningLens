import LearningLensCore
import SwiftUI

struct RootView: View {
    @State private var phase: AppPhase = .welcome
    @State private var patternResults: [PatternTrialResult] = []
    @State private var pathResults: [PathTraceResult] = []
    @State private var practiceCompletionNotice: String?

    var body: some View {
        NavigationStack {
            Group {
                switch phase {
                case .welcome:
                    WelcomeView {
                        resetSession()
                        phase = .pattern
                    }
                case .pattern:
                    PatternActivityView { results in
                        patternResults = results
                        phase = .path
                    } onCancel: {
                        resetSession()
                        phase = .welcome
                    }
                case .path:
                    PathTraceActivityView { results in
                        pathResults = results
                        phase = .tap
                    } onCancel: {
                        resetSession()
                        phase = .welcome
                    }
                case .tap:
                    DotTapActivityView { tapResults in
                        if let profile = SessionObservationMerger.mergeSession(
                            patternResults: patternResults,
                            pathResults: pathResults,
                            tapResults: tapResults
                        ) {
                            practiceCompletionNotice = nil
                            phase = .profile(profile)
                        } else {
                            resetSession()
                            phase = .welcome
                        }
                    } onCancel: {
                        resetSession()
                        phase = .welcome
                    }
                case let .profile(profile):
                    ProfileView(
                        profile: profile,
                        practiceCompletionNotice: practiceCompletionNotice,
                        onDismissPracticeNotice: {
                            practiceCompletionNotice = nil
                        },
                        onStartPractice: { recipe in
                            practiceCompletionNotice = nil
                            phase = .practice(profile, recipe)
                        },
                        onDiscard: {
                            resetSession()
                            phase = .welcome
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
        switch recipe.activityKind {
        case .pattern:
            PatternActivityView(practice: recipe) { _ in
                finishPractice(recipe: recipe, profile: profile)
            } onCancel: {
                phase = .profile(profile)
            }
        case .pathTrace:
            PathTraceActivityView(practice: recipe) { _ in
                finishPractice(recipe: recipe, profile: profile)
            } onCancel: {
                phase = .profile(profile)
            }
        case .dotTap:
            DotTapActivityView(practice: recipe) { _ in
                finishPractice(recipe: recipe, profile: profile)
            } onCancel: {
                phase = .profile(profile)
            }
        }
    }

    private func finishPractice(recipe: PracticeRecipe, profile: LearningProfile) {
        practiceCompletionNotice =
            "Finished “\(recipe.title)” for \(recipe.domain.rawValue)."
        phase = .profile(profile)
    }

    private func resetSession() {
        patternResults = []
        pathResults = []
        practiceCompletionNotice = nil
    }
}

private enum AppPhase {
    case welcome
    case pattern
    case path
    case tap
    case profile(LearningProfile)
    case practice(LearningProfile, PracticeRecipe)
}
