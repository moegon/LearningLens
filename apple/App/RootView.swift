import LearningLensCore
import SwiftUI

struct RootView: View {
    @State private var phase: AppPhase = .welcome

    var body: some View {
        NavigationStack {
            Group {
                switch phase {
                case .welcome:
                    WelcomeView {
                        phase = .activity
                    }
                case .activity:
                    PatternActivityView { profile in
                        phase = .profile(profile)
                    } onCancel: {
                        phase = .welcome
                    }
                case let .profile(profile):
                    ProfileView(profile: profile) {
                        phase = .welcome
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.gray.opacity(0.06))
        }
    }
}

private enum AppPhase {
    case welcome
    case activity
    case profile(LearningProfile)
}
