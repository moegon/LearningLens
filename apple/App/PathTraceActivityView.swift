import LearningLensCore
import SwiftUI

struct PathTraceActivityView: View {
    var practice: PracticeRecipe?
    let onComplete: ([PathTraceResult]) -> Void
    let onCancel: () -> Void

    private let trials: [PathTraceTrial]
    private let isPractice: Bool
    private let guideLineWidth: Double
    private let hitRadius: Double

    @State private var currentIndex = 0
    @State private var samples: [NormalizedPoint] = []
    @State private var results: [PathTraceResult] = []
    @State private var startedAt = Date()

    init(
        practice: PracticeRecipe? = nil,
        onComplete: @escaping ([PathTraceResult]) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.practice = practice
        self.onComplete = onComplete
        self.onCancel = onCancel
        self.isPractice = practice != nil
        self.guideLineWidth = practice?.pathGuideLineWidth ?? 10
        self.hitRadius = practice?.pathHitRadius ?? 0.08
        let count = practice?.pathTrialCount ?? 3
        let seed = practice.map { $0.generatorSeed &+ 17 } ?? 2_026_080_3
        self.trials = PathTraceGenerator(seed: seed).makeTrials(count: count)
    }

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Button(isPractice ? "Back to observations" : "Discard session", role: .cancel, action: onCancel)
                Spacer()
                Text("Path \(currentIndex + 1) of \(trials.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            if isPractice {
                Text("Practice only — not saved to the session observations.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            ProgressView(value: Double(currentIndex), total: Double(trials.count))

            Text(
                practice?.studentPrompt
                    ?? "Trace along the guide line with your finger or pointer."
            )
            .font(.title3.bold())
            .frame(maxWidth: .infinity, alignment: .leading)

            PathBoardView(
                controlPoints: currentTrial.controlPoints,
                samples: samples,
                guideLineWidth: guideLineWidth,
                onSample: { point in
                    samples.append(point)
                }
            )
            .frame(maxWidth: .infinity)
            .frame(minHeight: 280)
            .accessibilityLabel("Path to follow. Drag along the guide line.")

            HStack {
                Button("Clear stroke") {
                    samples = []
                    startedAt = Date()
                }
                .disabled(samples.isEmpty)

                Spacer()

                Button("Submit path") {
                    submitCurrent()
                }
                .buttonStyle(.borderedProminent)
                .disabled(samples.count < 4)
            }
        }
        .frame(maxWidth: 680, maxHeight: .infinity)
        .padding(32)
        .onAppear { startedAt = Date() }
        .navigationTitle(practice?.title ?? "Path Trace")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var currentTrial: PathTraceTrial {
        trials[currentIndex]
    }

    private func submitCurrent() {
        let attempt = PathTraceAttempt(
            trialID: currentTrial.id,
            samples: samples,
            elapsedSeconds: Date().timeIntervalSince(startedAt)
        )
        results.append(PathTraceResult(trial: currentTrial, attempt: attempt, hitRadius: hitRadius))
        samples = []

        if currentIndex + 1 < trials.count {
            currentIndex += 1
            startedAt = Date()
        } else {
            onComplete(results)
        }
    }
}

private struct PathBoardView: View {
    let controlPoints: [NormalizedPoint]
    let samples: [NormalizedPoint]
    var guideLineWidth: Double = 10
    let onSample: (NormalizedPoint) -> Void

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.gray.opacity(0.08))
                RoundedRectangle(cornerRadius: 18)
                    .stroke(.secondary.opacity(0.2))

                Path { path in
                    guard let first = controlPoints.first else { return }
                    path.move(to: cg(first, in: size))
                    for point in controlPoints.dropFirst() {
                        path.addLine(to: cg(point, in: size))
                    }
                }
                .stroke(
                    .blue.opacity(0.55),
                    style: StrokeStyle(lineWidth: guideLineWidth, lineCap: .round, lineJoin: .round)
                )

                Path { path in
                    guard let first = samples.first else { return }
                    path.move(to: cg(first, in: size))
                    for point in samples.dropFirst() {
                        path.addLine(to: cg(point, in: size))
                    }
                }
                .stroke(.primary.opacity(0.75), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let point = NormalizedPoint(
                            x: min(max(value.location.x / size.width, 0), 1),
                            y: min(max(value.location.y / size.height, 0), 1)
                        )
                        onSample(point)
                    }
            )
        }
    }

    private func cg(_ point: NormalizedPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: point.x * size.width, y: point.y * size.height)
    }
}
