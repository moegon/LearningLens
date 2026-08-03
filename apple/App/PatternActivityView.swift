import LearningLensCore
import SwiftUI

struct PatternActivityView: View {
    let onComplete: (LearningProfile) -> Void
    let onCancel: () -> Void

    private let trials = PatternSequenceGenerator().makeTrials()

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var currentIndex = 0
    @State private var response: [PatternSymbol] = []
    @State private var results: [PatternTrialResult] = []
    @State private var isPresentingPattern = true
    @State private var inputStartedAt = Date()

    var body: some View {
        VStack(spacing: 28) {
            HStack {
                Button("Discard session", role: .cancel, action: onCancel)
                Spacer()
                Text("Pattern \(currentIndex + 1) of \(trials.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: Double(currentIndex), total: Double(trials.count))

            Spacer()

            if isPresentingPattern {
                VStack(spacing: 16) {
                    Text("Remember this order")
                        .font(.title2.bold())
                    SymbolSequenceView(symbols: currentTrial.sequence)
                        .transition(reduceMotion ? .identity : .opacity)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Remember: \(spoken(currentTrial.sequence))")
            } else {
                VStack(spacing: 24) {
                    Text("Choose the symbols in the same order")
                        .font(.title2.bold())

                    SymbolSequenceView(symbols: response, showsPlaceholders: true, total: currentTrial.sequence.count)
                        .accessibilityLabel(response.isEmpty ? "No symbols selected" : "Selected: \(spoken(response))")

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96))], spacing: 16) {
                        ForEach(PatternSymbol.allCases) { symbol in
                            Button {
                                guard response.count < currentTrial.sequence.count else { return }
                                response.append(symbol)
                            } label: {
                                VStack(spacing: 6) {
                                    Text(symbol.glyph)
                                        .font(.system(size: 34))
                                    Text(symbol.displayName)
                                        .font(.caption)
                                }
                                .frame(maxWidth: .infinity, minHeight: 72)
                            }
                            .buttonStyle(.bordered)
                            .accessibilityLabel(symbol.displayName)
                        }
                    }

                    HStack {
                        Button("Undo") {
                            _ = response.popLast()
                        }
                        .disabled(response.isEmpty)

                        Button("Submit") {
                            submitCurrentTrial()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(response.count != currentTrial.sequence.count)
                    }
                }
            }

            Spacer()
        }
        .frame(maxWidth: 680, maxHeight: .infinity)
        .padding(32)
        .task(id: currentIndex) {
            await presentCurrentPattern()
        }
        .navigationTitle("Pattern Pathfinder")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var currentTrial: PatternTrial {
        trials[currentIndex]
    }

    @MainActor
    private func presentCurrentPattern() async {
        response = []
        isPresentingPattern = true
        let displaySeconds = reduceMotion ? 2.5 : 2.0
        try? await Task.sleep(for: .seconds(displaySeconds))
        guard !Task.isCancelled else { return }
        isPresentingPattern = false
        inputStartedAt = Date()
    }

    private func submitCurrentTrial() {
        let attempt = PatternAttempt(
            trialID: currentTrial.id,
            response: response,
            elapsedSeconds: Date().timeIntervalSince(inputStartedAt)
        )
        results.append(PatternTrialResult(trial: currentTrial, attempt: attempt))

        if currentIndex + 1 < trials.count {
            currentIndex += 1
        } else if let profile = LearningProfileBuilder.build(from: results) {
            onComplete(profile)
        }
    }

    private func spoken(_ symbols: [PatternSymbol]) -> String {
        symbols.map(\.displayName).joined(separator: ", ")
    }
}

private struct SymbolSequenceView: View {
    let symbols: [PatternSymbol]
    var showsPlaceholders = false
    var total = 0

    var body: some View {
        HStack(spacing: 14) {
            ForEach(Array(symbols.enumerated()), id: \.offset) { _, symbol in
                Text(symbol.glyph)
                    .font(.system(size: 42, weight: .semibold))
                    .frame(width: 54, height: 58)
                    .background(.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            }

            if showsPlaceholders && symbols.count < total {
                ForEach(symbols.count..<total, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(.secondary.opacity(0.3), style: StrokeStyle(lineWidth: 2, dash: [5]))
                        .frame(width: 54, height: 58)
                        .accessibilityHidden(true)
                }
            }
        }
    }
}
