import LearningLensCore
import SwiftUI

struct DotTapActivityView: View {
    var practice: PracticeRecipe?
    let onComplete: ([DotTapResult]) -> Void
    let onCancel: () -> Void

    private let trials: [DotTapTrial]
    private let hitRadius: Double
    private let targetDiameter: Double
    private let isPractice: Bool

    @State private var currentIndex = 0
    @State private var targetIndex = 0
    @State private var responses: [DotTapResponse] = []
    @State private var results: [DotTapResult] = []
    @State private var targetShownAt = Date()
    @State private var lastFeedback: String?

    init(
        practice: PracticeRecipe? = nil,
        onComplete: @escaping ([DotTapResult]) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.practice = practice
        self.onComplete = onComplete
        self.onCancel = onCancel
        self.isPractice = practice != nil
        self.hitRadius = practice?.tapHitRadius ?? 0.10
        self.targetDiameter = practice?.tapTargetDiameter ?? 44
        let counts = practice?.tapTargetCounts ?? [4, 5, 6]
        let seed = practice.map { $0.generatorSeed &+ 31 } ?? 2_026_080_3
        self.trials = DotTapGenerator(seed: seed).makeTrials(targetCounts: counts)
    }

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Button(isPractice ? "Back to observations" : "Discard session", role: .cancel, action: onCancel)
                Spacer()
                Text("Round \(currentIndex + 1) of \(trials.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if isPractice {
                Text("Practice only — not saved to the session observations.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            ProgressView(
                value: Double(currentIndex) + Double(targetIndex) / Double(max(currentTrial.targets.count, 1)),
                total: Double(trials.count)
            )

            Text(
                practice?.studentPrompt
                    ?? "Tap each target when it appears. There is no time limit."
            )
            .font(.title3.bold())
            .frame(maxWidth: .infinity, alignment: .leading)

            if let lastFeedback {
                Text(lastFeedback)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            TapBoardView(
                target: currentTarget,
                targetDiameter: targetDiameter,
                onTap: { point in
                    handleTap(at: point)
                }
            )
            .frame(maxWidth: .infinity)
            .frame(minHeight: 300)
            .accessibilityElement(children: .contain)

            Button("Skip this target") {
                record(hit: false, position: nil)
            }
            .accessibilityHint("Records a miss without timing pressure and advances to the next target")
        }
        .frame(maxWidth: 680, maxHeight: .infinity)
        .padding(32)
        .onAppear { targetShownAt = Date() }
        .onChange(of: currentIndex) { _, _ in targetShownAt = Date() }
        .onChange(of: targetIndex) { _, _ in targetShownAt = Date() }
        .navigationTitle(practice?.title ?? "Dot Tap")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var currentTrial: DotTapTrial {
        trials[currentIndex]
    }

    private var currentTarget: DotTapTarget? {
        guard targetIndex < currentTrial.targets.count else { return nil }
        return currentTrial.targets[targetIndex]
    }

    private func handleTap(at point: NormalizedPoint) {
        guard let target = currentTarget else { return }
        let distance = point.distance(to: target.position)
        record(hit: distance <= hitRadius, position: point)
    }

    private func record(hit: Bool, position: NormalizedPoint?) {
        guard let target = currentTarget else { return }
        let latency = Date().timeIntervalSince(targetShownAt)
        responses.append(
            DotTapResponse(
                targetID: target.id,
                hit: hit,
                latencySeconds: latency,
                tapPosition: position
            )
        )
        lastFeedback = hit ? "Target contacted." : "Target missed or skipped."

        if targetIndex + 1 < currentTrial.targets.count {
            targetIndex += 1
        } else {
            finishRound()
        }
    }

    private func finishRound() {
        let attempt = DotTapAttempt(trialID: currentTrial.id, responses: responses)
        results.append(DotTapResult(trial: currentTrial, attempt: attempt))
        responses = []
        targetIndex = 0
        lastFeedback = nil

        if currentIndex + 1 < trials.count {
            currentIndex += 1
        } else {
            onComplete(results)
        }
    }
}

private struct TapBoardView: View {
    let target: DotTapTarget?
    var targetDiameter: Double = 44
    let onTap: (NormalizedPoint) -> Void

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.gray.opacity(0.08))
                RoundedRectangle(cornerRadius: 18)
                    .stroke(.secondary.opacity(0.2))

                if let target {
                    Circle()
                        .fill(.orange.opacity(0.85))
                        .frame(width: targetDiameter, height: targetDiameter)
                        .position(
                            x: target.position.x * size.width,
                            y: target.position.y * size.height
                        )
                        .accessibilityLabel("Tap target")
                        .accessibilityAddTraits(.isButton)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onEnded { value in
                        onTap(
                            NormalizedPoint(
                                x: min(max(value.location.x / size.width, 0), 1),
                                y: min(max(value.location.y / size.height, 0), 1)
                            )
                        )
                    }
            )
        }
    }
}
