import Foundation
import Testing
@testable import LearningLensCore

@Test func generatorIsDeterministicAndAvoidsImmediateRepeats() {
    let first = PatternSequenceGenerator(seed: 42).makeTrials()
    let second = PatternSequenceGenerator(seed: 42).makeTrials()

    #expect(first.map(\.sequence) == second.map(\.sequence))
    #expect(first.map { $0.sequence.count } == PatternSequenceGenerator.defaultLengths)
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
    #expect(!profile.nextActivityAdaptations.isEmpty)
    #expect(!profile.sessionHeadline.isEmpty)
    #expect(!profile.sessionHeadline.localizedCaseInsensitiveContains("disorder"))
    #expect(!profile.sessionHeadline.localizedCaseInsensitiveContains("diagnos"))
    #expect(profile.observations.allSatisfy { $0.summary.contains("Prism Memory") })
}

@Test func learningDomainMapsToMetalGameNamesAndChildLanguage() {
    #expect(LearningDomain.visualWorkingMemory.metalGameName == "Prism Memory")
    #expect(LearningDomain.sequencing.metalGameName == "Prism Memory")
    #expect(LearningDomain.pathFollowing.metalGameName == "Ribbon Run")
    #expect(LearningDomain.tapTargetTiming.metalGameName == "Orbit Tap")
    #expect(LearningDomain.ruleShifting.metalGameName == "Rule Shift Sort")
    #expect(LearningDomain.rhythmSequencing.metalGameName == "Beat Bridges")

    for domain in LearningDomain.allCases {
        #expect(!domain.childLanguageLabel.isEmpty)
        #expect(!domain.metalGameName.localizedCaseInsensitiveContains("diagnos"))
    }
}

@Test func sessionHeadlineUsesMetalGamesAndStaysNonDiagnostic() {
    let weak = [
        LearningObservation(
            domain: .pathFollowing,
            normalizedTaskScore: 0.4,
            evidenceCount: 3,
            summary: "In Ribbon Run (trace the ribbon path), found staying on the guide paths harder.",
            evidence: "Average path coverage 40%; mean deviation 0.20 on a 0–1 board (3 trials).",
            caveat: "Device size and practice affect path following. This is not a fine-motor diagnosis."
        ),
        LearningObservation(
            domain: .tapTargetTiming,
            normalizedTaskScore: 0.5,
            evidenceCount: 3,
            summary: "In Orbit Tap (tap the floating orbs), contacted some tap targets and missed others.",
            evidence: "Hit 50% of targets across 3 rounds; median response band 0.8–1.6s.",
            caveat: "Response timing can reflect device or instructions—not an attention disorder."
        )
    ]

    let headline = SessionHeadlineBuilder.headline(from: weak)
    #expect(headline.contains("Ribbon Run"))
    #expect(headline.contains("Orbit Tap"))
    #expect(headline.localizedCaseInsensitiveContains("adaptations"))
    #expect(!headline.localizedCaseInsensitiveContains("disorder"))
    #expect(!headline.localizedCaseInsensitiveContains("diagnos"))
}

@Test func adaptationsAreScoreGatedCappedAndPointToPractice() {
    let weakMemory = LearningObservation(
        domain: .visualWorkingMemory,
        normalizedTaskScore: 0.4,
        evidenceCount: 3,
        summary: "In Prism Memory, found longer visual patterns harder to reproduce.",
        evidence: "Matched 40% of symbol positions across 3 trials.",
        caveat: "Setting can affect this result."
    )
    let strongPath = LearningObservation(
        domain: .pathFollowing,
        normalizedTaskScore: 0.9,
        evidenceCount: 3,
        summary: "In Ribbon Run, stayed close to most paths.",
        evidence: "High path coverage across 3 trials.",
        caveat: "Task-local observation."
    )

    let steps = NextActivityAdaptationBuilder.adaptations(from: [weakMemory, strongPath])
    #expect(steps.count == 1)
    #expect(steps[0].domain == .visualWorkingMemory)
    #expect(steps[0].text.localizedCaseInsensitiveContains("prism practice"))

    let strongAll = LearningDomain.allCases.map { domain in
        LearningObservation(
            domain: domain,
            normalizedTaskScore: 0.95,
            evidenceCount: 3,
            summary: "Steady on this activity.",
            evidence: "High task score on this session only.",
            caveat: "Task-specific observation, not a diagnosis."
        )
    }
    let fallback = NextActivityAdaptationBuilder.adaptations(from: strongAll)
    #expect(fallback.count == 1)
    #expect(fallback[0].domain == nil)
    #expect(fallback[0].text.localizedCaseInsensitiveContains("comparable"))
}

@Test func pathCurveSamplesDeterministicCatmullRom() {
    let points = [
        NormalizedPoint(x: 0.1, y: 0.5),
        NormalizedPoint(x: 0.35, y: 0.2),
        NormalizedPoint(x: 0.6, y: 0.8),
        NormalizedPoint(x: 0.9, y: 0.4)
    ]
    let first = PathCurve.sample(controlPoints: points, count: 24)
    let second = PathCurve.sample(controlPoints: points, count: 24)
    #expect(first.count == 24)
    #expect(first == second)
    #expect(first.first?.x ?? 0 >= 0.05)
    #expect(first.last?.x ?? 1 <= 0.95)
    #expect(first.allSatisfy { $0.x >= 0.05 && $0.x <= 0.95 && $0.y >= 0.05 && $0.y <= 0.95 })
}

@Test func pathTraceGeneratorUsesFiveControlPointsAndClamps() {
    let trials = PathTraceGenerator(seed: 42).makeTrials(count: 4)
    #expect(trials.count == 4)
    for trial in trials {
        #expect(trial.controlPoints.count == 5)
        #expect(trial.controlPoints.allSatisfy { $0.x >= 0.05 && $0.x <= 0.95 })
        #expect(trial.sampledPath().count == PathCurve.defaultSampleCount)
    }
    let again = PathTraceGenerator(seed: 42).makeTrials(count: 4)
    #expect(trials.map(\.controlPoints) == again.map(\.controlPoints))
}

@Test func pathTraceScoresCompletionAndDeviation() {
    let trial = PathTraceTrial(
        controlPoints: [
            NormalizedPoint(x: 0.1, y: 0.5),
            NormalizedPoint(x: 0.5, y: 0.5),
            NormalizedPoint(x: 0.9, y: 0.5)
        ]
    )
    let samples = trial.sampledPath(sampleCount: 40)
    let result = PathTraceResult(
        trial: trial,
        attempt: PathTraceAttempt(trialID: trial.id, samples: samples, elapsedSeconds: 3)
    )

    #expect(result.completionRatio > 0.8)
    #expect(result.accuracy > 0.8)
}

@Test func pathTraceObservationRequiresThreeTrials() {
    let trials = PathTraceGenerator(seed: 9).makeTrials(count: 2)
    let results = trials.map { trial in
        PathTraceResult(
            trial: trial,
            attempt: PathTraceAttempt(
                trialID: trial.id,
                samples: trial.sampledPath(),
                elapsedSeconds: 1
            )
        )
    }
    #expect(LearningProfileBuilder.pathFollowingObservation(from: results) == nil)
}

@Test func pathTraceObservationIsNonDiagnostic() throws {
    let trials = PathTraceGenerator(seed: 9).makeTrials(count: 3)
    let results = trials.map { trial in
        PathTraceResult(
            trial: trial,
            attempt: PathTraceAttempt(
                trialID: trial.id,
                samples: trial.sampledPath(),
                elapsedSeconds: 1
            )
        )
    }
    let observation = try #require(LearningProfileBuilder.pathFollowingObservation(from: results))
    #expect(observation.domain == .pathFollowing)
    #expect(observation.caveat.localizedCaseInsensitiveContains("not a fine-motor diagnosis"))
}

@Test func dotTapHitRateAndMedianLatency() {
    let targets = [
        DotTapTarget(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000011")!,
            position: NormalizedPoint(x: 0.3, y: 0.3)
        ),
        DotTapTarget(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000012")!,
            position: NormalizedPoint(x: 0.7, y: 0.7)
        )
    ]
    let trial = DotTapTrial(targets: targets)
    let attempt = DotTapAttempt(
        trialID: trial.id,
        responses: [
            DotTapResponse(targetID: targets[0].id, hit: true, latencySeconds: 0.5),
            DotTapResponse(targetID: targets[1].id, hit: false, latencySeconds: 1.5)
        ]
    )
    let result = DotTapResult(trial: trial, attempt: attempt)
    #expect(abs(result.hitRate - 0.5) < 0.0001)
    #expect(abs(result.medianLatencySeconds - 1.0) < 0.0001)
}

@Test func sessionMergerCombinesUniqueDomainsAndAdaptations() throws {
    let patternTrials = PatternSequenceGenerator(seed: 3).makeTrials(lengths: [2, 3, 4])
    let patternResults = patternTrials.map {
        PatternTrialResult(
            trial: $0,
            attempt: PatternAttempt(trialID: $0.id, response: $0.sequence, elapsedSeconds: 1)
        )
    }
    let pathTrials = PathTraceGenerator(seed: 3).makeTrials(count: 3)
    let pathResults = pathTrials.map {
        PathTraceResult(
            trial: $0,
            attempt: PathTraceAttempt(trialID: $0.id, samples: $0.sampledPath(), elapsedSeconds: 2)
        )
    }
    let tapTrials = DotTapGenerator(seed: 3).makeTrials(targetCounts: [3, 3, 3])
    let tapResults = tapTrials.map { trial in
        let responses = trial.targets.map {
            DotTapResponse(targetID: $0.id, hit: true, latencySeconds: 0.4)
        }
        return DotTapResult(
            trial: trial,
            attempt: DotTapAttempt(trialID: trial.id, responses: responses)
        )
    }

    let profile = try #require(
        SessionObservationMerger.mergeSession(
            patternResults: patternResults,
            pathResults: pathResults,
            tapResults: tapResults
        )
    )

    let domains = profile.observations.map(\.domain)
    #expect(Set(domains).count == domains.count)
    #expect(domains.contains(.visualWorkingMemory))
    #expect(domains.contains(.pathFollowing))
    #expect(domains.contains(.tapTargetTiming))
    #expect(profile.nextActivityAdaptations.count <= 3)
    #expect(profile.nextActivityAdaptations.count >= 1)
    #expect(!profile.sessionHeadline.isEmpty)
    #expect(profile.sessionHeadline.contains("Prism Memory"))
    #expect(
        !profile.observations.contains {
            $0.summary.localizedCaseInsensitiveContains("disorder")
                || $0.summary.localizedCaseInsensitiveContains("diagnos")
        }
    )
    #expect(profile.observations.contains { $0.summary.contains("Ribbon Run") })
    #expect(profile.observations.contains { $0.summary.contains("Orbit Tap") })
}

@Test func cameraAssessmentRemainsOutsideValidatedMVP() {
    #expect(!CameraAssessmentPolicy.isIncludedInValidatedMVP)
    #expect(CameraAssessmentPolicy.defaultState == .disabled)
    #expect(CameraAssessmentPolicy.rawMediaHandling == .forbidden)
    #expect(!CameraAssessmentPolicy.mayInferEmotion)
    #expect(!CameraAssessmentPolicy.mayDiagnose)
    #expect(!CameraAssessmentPolicy.mayUploadRawVideo)
}

@Test func practiceRecipesFollowAdaptationScoreGates() {
    let weak = [
        LearningObservation(
            domain: .visualWorkingMemory,
            normalizedTaskScore: 0.4,
            evidenceCount: 3,
            summary: "Found longer visual patterns harder to reproduce in this activity.",
            evidence: "Matched 40% of symbol positions across 3 trials.",
            caveat: "Timing, motor access, familiarity, fatigue, and the setting can affect this result."
        ),
        LearningObservation(
            domain: .sequencing,
            normalizedTaskScore: 0.3,
            evidenceCount: 3,
            summary: "Completed 1 of 3 sequences in the exact presented order.",
            evidence: "The longest exactly reproduced sequence contained 2 symbols.",
            caveat: "This is task-specific evidence, not a general conclusion about sequencing."
        ),
        LearningObservation(
            domain: .pathFollowing,
            normalizedTaskScore: 0.4,
            evidenceCount: 3,
            summary: "Found staying on the guide paths harder during this activity.",
            evidence: "Average path coverage 40% with mean deviation 0.20 on a 0–1 board.",
            caveat: "Device size, finger or stylus access, seating, and practice affect path following."
        ),
        LearningObservation(
            domain: .tapTargetTiming,
            normalizedTaskScore: 0.5,
            evidenceCount: 3,
            summary: "Contacted some tap targets and missed others during this activity.",
            evidence: "Hit 50% of targets across 3 rounds; median response band 0.8–1.6s.",
            caveat: "Response timing on this task can reflect device, motor access, fatigue, or instructions."
        ),
        LearningObservation(
            domain: .ruleShifting,
            normalizedTaskScore: 0.4,
            evidenceCount: 3,
            summary: "Found the announced rule change harder on post-switch trials in this activity.",
            evidence: "Post-switch match 40% across 3 rounds (task-local).",
            caveat: "Task-local sorting observation only."
        ),
        LearningObservation(
            domain: .rhythmSequencing,
            normalizedTaskScore: 0.4,
            evidenceCount: 3,
            summary: "Found staying on the beat sequence harder during this activity.",
            evidence: "On-beat hits 40%; ordered sequence match 40% across 3 rounds.",
            caveat: "Rhythm timing observation only."
        )
    ]

    let recipes = PracticeRecipeBuilder.recipes(from: weak)
    #expect(recipes.count == 6)
    #expect(PracticeRecipeBuilder.recipe(for: .ruleShifting, from: weak)?.activityKind == .ruleShift)
    #expect(PracticeRecipeBuilder.recipe(for: .rhythmSequencing, from: weak)?.activityKind == .beatBridge)
    #expect(recipes.allSatisfy { !$0.educatorNote.localizedCaseInsensitiveContains("diagnos") })
}

@Test func ruleShiftAndBeatBridgeObservationsAreNonDiagnostic() throws {
    let ruleTrials = RuleShiftGenerator(seed: 4).makeTrials(count: 3)
    let ruleResults = ruleTrials.map { trial in
        let decisions = trial.tokens.enumerated().map { index, token in
            let rule = trial.rule(at: index)
            let leftCorrect = RuleShiftScoring.isLeftCorrect(token: token, rule: rule)
            return RuleShiftDecision(
                tokenID: token.id,
                choseLeftBin: leftCorrect,
                correct: true,
                rule: rule
            )
        }
        return RuleShiftResult(trial: trial, decisions: decisions)
    }
    let ruleObs = try #require(LearningProfileBuilder.ruleShiftingObservation(from: ruleResults))
    #expect(ruleObs.domain == .ruleShifting)
    #expect(ruleObs.summary.contains("Rule Shift Sort"))
    #expect(ruleObs.caveat.localizedCaseInsensitiveContains("not executive dysfunction"))

    let beatTrials = BeatBridgeGenerator(seed: 5).makeTrials(count: 3)
    let beatResults = beatTrials.map { trial in
        let hits = trial.steps.map {
            BeatHit(stepID: $0.id, tappedAtSeconds: $0.dueOffsetSeconds, onBeat: true)
        }
        return BeatBridgeResult(trial: trial, hits: hits)
    }
    let beatObs = try #require(LearningProfileBuilder.rhythmSequencingObservation(from: beatResults))
    #expect(beatObs.domain == .rhythmSequencing)
    #expect(beatObs.summary.contains("Beat Bridges"))
    #expect(!beatObs.summary.localizedCaseInsensitiveContains("disorder"))
}

@Test func practiceRecipesOfferComparableFallbackWhenScoresAreStrong() {
    let strong = LearningDomain.allCases.map { domain in
        LearningObservation(
            domain: domain,
            normalizedTaskScore: 0.95,
            evidenceCount: 3,
            summary: "Strong on this activity.",
            evidence: "High task score on this session only.",
            caveat: "Task-specific observation, not a diagnosis."
        )
    }

    let recipes = PracticeRecipeBuilder.recipes(from: strong)
    #expect(recipes.count == 1)
    #expect(recipes[0].activityKind == .pattern)
    #expect(recipes[0].title.localizedCaseInsensitiveContains("comparable"))
}
