import LearningLensCore
import SwiftUI

struct ProfileView: View {
    let profile: LearningProfile
    let onDiscard: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Activity observations")
                        .font(.largeTitle.bold())
                    Text(profile.disclaimer)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }

                ForEach(profile.observations) { observation in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(observation.domain.rawValue)
                            .font(.title2.bold())
                        Text(observation.summary)
                        Label(observation.evidence, systemImage: "list.clipboard")
                            .font(.subheadline)
                        Text(observation.caveat)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(.background, in: RoundedRectangle(cornerRadius: 18))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(.secondary.opacity(0.15))
                    }
                }

                Text("Try next: repeat the activity another day or present shorter chunks, then compare direct observations. Do not use this result for diagnosis, grading, placement, or eligibility.")
                    .padding()
                    .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))

                Button("Discard and finish", role: .destructive, action: onDiscard)
                    .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: 680, alignment: .leading)
            .padding(32)
        }
        .navigationTitle("Educator view")
    }
}
