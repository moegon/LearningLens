import SwiftUI

struct WelcomeView: View {
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Learning Lens")
                        .font(.largeTitle.bold())
                    Text(
                        "A short, private Metal 3D session that helps an educator describe how a learner approached memory, path, timing, rule-shift, and rhythm tasks."
                    )
                    .font(.title3)
                    .foregroundStyle(.secondary)
                }

                Label("Runs entirely on this device", systemImage: "iphone.and.arrow.forward")
                Label(
                    "No account, camera, microphone, or cloud connection",
                    systemImage: "hand.raised.fill"
                )
                Label(
                    "Results are observations—not a diagnosis or measure of ability",
                    systemImage: "person.fill.checkmark"
                )
                Label(
                    "Full session plays all five games, or pick one from the menu",
                    systemImage: "cube.transparent"
                )

                Text(
                    "An educator should stay nearby, explain that this is not a test of worth, and stop whenever the learner wants. The session can be discarded at any time. Beat Bridges plays short local tones as timing cues — nothing is recorded."
                )
                .padding()
                .background(.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))

                Button(action: onContinue) {
                    Text("Continue to menu")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityHint("Opens the game menu")
            }
            .frame(maxWidth: 620, alignment: .leading)
            .padding(32)
        }
    }
}
