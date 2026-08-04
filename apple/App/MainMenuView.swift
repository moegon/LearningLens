import LearningLensCore
import SwiftUI

struct MainMenuView: View {
    let onStartFullSession: () -> Void
    let onStartGame: (SessionGameID) -> Void
    let onShowWelcome: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Learning Lens")
                        .font(.largeTitle.bold())
                    Text("Choose a full observation session or open one Metal game.")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }

                Button(action: onStartFullSession) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Full shuffled session")
                            .font(.headline)
                        Text("All five games, then educator observations.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityHint("Starts all five Metal games in a shuffled order")

                Text("Play one game")
                    .font(.title3.weight(.semibold))

                ForEach(SessionGameID.allCases, id: \.self) { game in
                    Button {
                        onStartGame(game)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(game.title)
                                    .font(.headline)
                                Text(Self.blurb(for: game))
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Image(systemName: "play.circle.fill")
                                .font(.title2)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.bordered)
                }

                Button("Privacy & purpose", action: onShowWelcome)
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .padding(.top, 8)
            }
            .frame(maxWidth: 620, alignment: .leading)
            .padding(32)
        }
    }

    private static func blurb(for game: SessionGameID) -> String {
        switch game {
        case .prismMemory: "Watch glowing prisms, then tap the sequence."
        case .ribbonRun: "Trace along a glowing 3D ribbon path."
        case .orbitTap: "Tap orbiting targets as they light up."
        case .ruleShiftSort: "Sort tokens by color, then by shape."
        case .beatBridges: "Listen to slow tones and tap stones on the beat."
        }
    }
}
