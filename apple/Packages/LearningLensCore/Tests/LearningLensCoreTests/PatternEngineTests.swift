import Foundation
import Testing
@testable import LearningLensCore

@Test func generatorIsDeterministicAndAvoidsImmediateRepeats() {
    let first = PatternSequenceGenerator(seed: 42).makeTrials()
    let second = PatternSequenceGenerator(seed: 42).makeTrials()

    #expect(first.map(\.sequence) == second.map(\.sequence))
    #expect(first.map { $0.sequence.count } == [2, 3, 4, 5])
    #expect(first.allSatisfy { trial in
        zip(trial.sequence, trial.sequence.dropFirst()).allSatisfy(!=)
    })
}

@Test func trialResultMeasuresPositionsAndExtraResponses() {
    let trial = PatternTrial(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
        sequence: [.circle, .triangle, .star]
    )
    let attempt = PatternAttempt(
        trialID: trial.id,
        response: [.circle, .square, .star, .triangle],
        elapsedSeconds: 2.4
    )

    let result = PatternTrialResult(trial: trial, attempt: attempt)

    #expect(result.correctPositionCount == 2)
    #expect(result.errorCount == 2)
    #expect(abs(result.accuracy - (2.0 / 3.0)) < 0.0001)
    #expect(!result.isExactMatch)
}

@Test func profileRequiresThreeTrials() {
    let trials = PatternSequenceGenerator(seed: 1).makeTrials(lengths: [2, 3])
    let results = trials.map { trial in
        PatternTrialResult(
            trial: trial,
            attempt: PatternAttempt(
                trialID: trial.id,
                response: trial.sequence,
                elapsedSeconds: 1
            )
        )
    }

    #expect(LearningProfileBuilder.build(from: results) == nil)
}

@Test func profileUsesObservableEvidenceAndCaveats() throws {
    let trials = PatternSequenceGenerator(seed: 7).makeTrials(lengths: [2, 3, 4])
    let results = trials.map { trial in
        PatternTrialResult(
            trial: trial,
            attempt: PatternAttempt(
                trialID: trial.id,
                response: trial.sequence,
                elapsedSeconds: 1
            )
        )
    }

    let profile = try #require(LearningProfileBuilder.build(from: results))

    #expect(profile.observations.count == 2)
    #expect(profile.observations.allSatisfy { $0.evidenceCount == 3 })
    #expect(profile.observations.allSatisfy { !$0.evidence.isEmpty && !$0.caveat.isEmpty })
    #expect(profile.disclaimer.localizedCaseInsensitiveContains("not a diagnosis"))
}

@Test func cameraAssessmentRemainsOutsideValidatedMVP() {
    #expect(!CameraAssessmentPolicy.isIncludedInValidatedMVP)
    #expect(CameraAssessmentPolicy.defaultState == .disabled)
    #expect(CameraAssessmentPolicy.rawMediaHandling == .forbidden)
    #expect(!CameraAssessmentPolicy.mayInferEmotion)
    #expect(!CameraAssessmentPolicy.mayDiagnose)
    #expect(!CameraAssessmentPolicy.mayUploadRawVideo)
}
