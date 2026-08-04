import Foundation
import Testing
@testable import LearningLensMetal
import LearningLensCore
import simd

@Test func touchRaycasterHitsNearbySphere() {
    let object = RenderObject(
        id: "orb",
        mesh: .sphere,
        position: SIMD3(0, 0, 0),
        scale: SIMD3(1, 1, 1),
        color: SIMD3(1, 0, 0)
    )
    let ray = TouchRay(origin: SIMD3(0, 0, 5), direction: SIMD3(0, 0, -1))
    let hit = TouchRaycaster.closestHit(ray: ray, objects: [object])
    #expect(hit?.id == "orb")
}

@Test func sessionPackIncludesAllFiveGamesShuffled() {
    let pack = SessionPackBuilder.scoredPack(seed: 99)
    #expect(pack.count == SessionGameID.allCases.count)
    #expect(Set(pack) == Set(SessionGameID.allCases))
    let other = SessionPackBuilder.scoredPack(seed: 100)
    #expect(other.count == pack.count)
    #expect(Set(other) == Set(SessionGameID.allCases))
}

@Test func beatBridgeTrialsAreSlowWithCountIn() {
    let trials = BeatBridgeGenerator(seed: 7).makeTrials(count: 1, stepsPerTrial: [4], countInBeats: 3)
    let trial = trials[0]
    #expect(trial.intervalSeconds >= 1.35)
    #expect(trial.countInBeats == 3)
    #expect(trial.steps[0].dueOffsetSeconds >= trial.intervalSeconds * 3.9)
    #expect(trial.allCueOffsets.count == 7) // 3 count-in + 4 taps
}

@Test func ruleShiftScoringMatchesColorAndShape() {
    let token = SortToken(color: .red, shape: .square)
    #expect(RuleShiftScoring.isLeftCorrect(token: token, rule: .color))
    #expect(!RuleShiftScoring.isLeftCorrect(token: token, rule: .shape))
}

@Test @MainActor
func ribbonRunIgnoresTouchDuringDemoThenAccepts() {
    let scene = RibbonRunScene(seed: 11)
    #expect(!scene.acceptsInput)
    #expect(scene.instruction.localizedCaseInsensitiveContains("watch"))

    let boardRay = TouchRay(origin: SIMD3(0, 4, 4), direction: SIMD3(0, -1, -0.8))
    scene.handleTouchBegan(ray: boardRay)
    scene.handleTouchMoved(ray: boardRay)
    #expect(scene.pathResults.isEmpty)
    #expect(!scene.objects.contains(where: { $0.id.hasPrefix("trail-") }))

    scene.update(deltaTime: 2.0)
    #expect(scene.acceptsInput)
    #expect(scene.drainEvents().contains(where: { $0.kind == .sequencePresented }))

    scene.handleTouchBegan(ray: boardRay)
    scene.handleTouchMoved(ray: boardRay)
    #expect(scene.objects.contains(where: { $0.id.hasPrefix("trail-") }))
}

@Test @MainActor
func orbitTapIgnoresTouchDuringPulseDemoThenAccepts() {
    let scene = OrbitTapScene(seed: 13)
    #expect(!scene.acceptsInput)
    #expect(scene.instruction.localizedCaseInsensitiveContains("watch"))

    guard let orb = scene.objects.first(where: { $0.id != "halo" }) else {
        Issue.record("Expected a demo orb")
        return
    }
    let ray = TouchRay(
        origin: orb.position + SIMD3(0, 0, 3),
        direction: SIMD3(0, 0, -1)
    )
    scene.handleTouchBegan(ray: ray)
    #expect(scene.tapResults.isEmpty)
    #expect(scene.drainEvents().allSatisfy { $0.kind != .targetHit && $0.kind != .targetMissed })

    scene.update(deltaTime: 1.2)
    #expect(scene.acceptsInput)
    #expect(scene.drainEvents().contains(where: { $0.kind == .sequencePresented }))

    scene.handleTouchBegan(ray: ray)
    let events = scene.drainEvents()
    #expect(events.contains(where: { $0.kind == .targetHit || $0.kind == .targetMissed }))
}
