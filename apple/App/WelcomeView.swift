import SwiftUI

struct WelcomeView: View {
    let onBegin: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Learning Lens")
                        .font(.largeTitle.bold())
                    Text(
                        "A short, private session with three activities that helps an educator describe how a learner approached pattern, path-following, and tap tasks."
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
                    "Pattern Pathfinder, Path Trace, then Dot Tap",
                    systemImage: "list.number"
                )

                Text(
                    "An educator should stay nearby, explain that this is not a test of worth, and stop whenever the learner wants. The session can be discarded at any time."
                )
                .padding()
                .background(.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))

                Button(action: onBegin) {
                    Text("Begin offline session")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityHint(
                    "Starts the three activity sequence without saving personal information"
                )
            }
            .frame(maxWidth: 620, alignment: .leading)
            .padding(32)
        }
    }
}
