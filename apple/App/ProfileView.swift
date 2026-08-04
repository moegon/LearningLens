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

    /// Domains already offering an inline practice CTA on a card or adaptation row.
    private var domainsWithInlinePractice: Set<LearningDomain> {
        var domains = Set(profile.observations.compactMap { observation in
            PracticeRecipeBuilder.recipe(for: observation.domain, from: profile)?.domain
        })
        for adaptation in profile.nextActivityAdaptations {
            if let domain = adaptation.domain,
               PracticeRecipeBuilder.recipe(for: domain, from: profile) != nil {
                domains.insert(domain)
            }
        }
        return domains
    }

    /// Practice recipes not already surfaced beside a card or adaptation.
    private var consolidatorRecipes: [PracticeRecipe] {
        practiceRecipes.filter { !domainsWithInlinePractice.contains($0.domain) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Educator summary")
                        .font(.largeTitle.bold())
                    Text(profile.sessionHeadline)
                        .font(.title3)
                    Text(profile.disclaimer)
                        .font(.subheadline)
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
                    ForEach(profile.nextActivityAdaptations) { adaptation in
                        adaptationRow(adaptation)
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

                if !consolidatorRecipes.isEmpty {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("More student practice")
                            .font(.title2.bold())
                        Text(
                            "Additional unscored games matched to this session. Practice does not update observation cards."
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                        ForEach(consolidatorRecipes) { recipe in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(recipe.title)
                                    .font(.headline)
                                Text("\(recipe.domain.metalGameName) · \(recipe.domain.rawValue)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(recipe.educatorNote)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                Button("Play \(recipe.title)") {
                                    onStartPractice(recipe)
                                }
                                .buttonStyle(.borderedProminent)
                                .accessibilityHint(
                                    "Starts an unscored practice game for \(recipe.domain.rawValue)"
                                )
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
                }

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
            VStack(alignment: .leading, spacing: 4) {
                Text(observation.domain.metalGameName)
                    .font(.title2.bold())
                Text("\(observation.domain.rawValue) · \(observation.domain.childLanguageLabel)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text(observation.summary)

            VStack(alignment: .leading, spacing: 4) {
                Text("Evidence")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Label(observation.evidence, systemImage: "list.clipboard")
                    .font(.subheadline)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Caveat")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(observation.caveat)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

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

    @ViewBuilder
    private func adaptationRow(_ adaptation: NextActivityAdaptation) -> some View {
        let recipe: PracticeRecipe? = {
            guard let domain = adaptation.domain else { return nil }
            return PracticeRecipeBuilder.recipe(for: domain, from: profile)
        }()

        VStack(alignment: .leading, spacing: 8) {
            Label(adaptation.text, systemImage: "arrow.turn.down.right")
            if let recipe {
                Button {
                    onStartPractice(recipe)
                } label: {
                    Label("Try practice: \(recipe.title)", systemImage: "gamecontroller")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .accessibilityHint("Starts \(recipe.title) as unscored practice")
            }
        }
    }
}
