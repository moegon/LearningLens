import LearningLensCore
import SwiftUI

struct ProfileView: View {
    let profile: LearningProfile
    var practiceCompletionNotice: String?
    let onDismissPracticeNotice: () -> Void
    let onStartPractice: (PracticeRecipe) -> Void
    let onDiscard: () -> Void

    private var practiceRecipes: [PracticeRecipe] {
        PracticeRecipeBuilder.recipes(from: profile)
    }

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

                if let practiceCompletionNotice {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(practiceCompletionNotice)
                                .font(.subheadline)
                            Text("Practice stays off the observation cards and is not a re-score.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Button("Dismiss", action: onDismissPracticeNotice)
                            .font(.footnote)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                    .accessibilityElement(children: .combine)
                }

                ForEach(profile.observations) { observation in
                    observationCard(observation)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Possible next-activity adaptations")
                        .font(.title2.bold())
                    ForEach(Array(profile.nextActivityAdaptations.enumerated()), id: \.offset) { _, step in
                        Label(step, systemImage: "arrow.turn.down.right")
                    }
                    Text(
                        "These are low-risk classroom tweaks from this session only. Do not use these results for diagnosis, grading, placement, or eligibility."
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 16) {
                    Text("Student practice games")
                        .font(.title2.bold())
                    Text(
                        "Short unscored games matched to areas that may benefit from more practice. You can also start them from an observation card."
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                    ForEach(practiceRecipes) { recipe in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(recipe.title)
                                .font(.headline)
                            Text(recipe.domain.rawValue)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(recipe.educatorNote)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Button("Play \(recipe.title)") {
                                onStartPractice(recipe)
                            }
                            .buttonStyle(.borderedProminent)
                            .accessibilityHint("Starts an unscored practice game for \(recipe.domain.rawValue)")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(.background, in: RoundedRectangle(cornerRadius: 14))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(.secondary.opacity(0.15))
                        }
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))

                Button("Discard and finish", role: .destructive, action: onDiscard)
                    .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: 680, alignment: .leading)
            .padding(32)
        }
        .navigationTitle("Educator view")
    }

    @ViewBuilder
    private func observationCard(_ observation: LearningObservation) -> some View {
        let recipe = PracticeRecipeBuilder.recipe(for: observation.domain, from: profile)

        VStack(alignment: .leading, spacing: 12) {
            Text(observation.domain.rawValue)
                .font(.title2.bold())
            Text(observation.summary)
            Label(observation.evidence, systemImage: "list.clipboard")
                .font(.subheadline)
            Text(observation.caveat)
                .font(.footnote)
                .foregroundStyle(.secondary)

            if let recipe {
                Button {
                    onStartPractice(recipe)
                } label: {
                    Label("Play practice: \(recipe.title)", systemImage: "gamecontroller")
                }
                .buttonStyle(.bordered)
                .accessibilityHint("Starts an unscored practice game for this observation area")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(.background, in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(.secondary.opacity(0.15))
        }
    }
}
