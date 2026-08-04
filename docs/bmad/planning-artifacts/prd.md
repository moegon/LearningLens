# Product requirements document

## Scope

### MVP domains

1. Visual working memory (Prism Memory / Pattern Pathfinder lineage).
2. Sequencing and instruction processing (Prism Memory).
3. Path following (Ribbon Run).
4. Tap-target timing (Orbit Tap).
5. Rule shifting (Rule Shift Sort — DCCS-inspired, non-clinical).
6. Rhythm sequencing (Beat Bridges).

Attention and task regulation, and visual-versus-verbal problem-solving, remain future observational research domains—not psychiatric constructs.

Leadership behaviours may be researched later as observable collaboration behaviours, never as a fixed type.

### Validated multi-activity slice

One educator-started session plays a **3-of-5 Metal 3D pack** (~10–15 minutes):

1. **Prism Memory** — 3D prism sequence recall (working memory + sequencing).
2. **Ribbon Run** — trace a glowing 3D ribbon (path following; never “fine-motor disorder”).
3. **Orbit Tap** — tap 3D orbs (hit rate + latency bands; motor-access caveats).
4. **Rule Shift Sort** — announced color→shape sort switch (rule shifting only).
5. **Beat Bridges** — tap stones near due beats (rhythm sequencing).

`SessionPackBuilder` shuffles all five Metal games per session. Observation cards unlock unscored Metal practice. No data persists after discard.

### Explicit refusals

The product must not ship ink blots or other projective tests, emotion or “reaction” inference, psychiatric criteria, mental-state labels, disability screening, or automated diagnostic learning plans. Educators interpret evidence; software only describes task behavior.

## Functional requirements

- FR1: Explain the activities and non-diagnostic purpose in plain language.
- FR2: Require an educator to start a session; do not create a child account.
- FR3: Present at least six deterministic pattern trials in an expanded Pathfinder.
- FR4: Record expected sequence, submitted sequence, elapsed time, and error count for pattern trials.
- FR5: Calculate bounded scores using documented local rules for each activity.
- FR6: Suppress a domain observation if evidence is insufficient.
- FR7: Show evidence and a caveat for every observation.
- FR8: Let the educator discard the session instantly.
- FR9: Optionally request an educator-friendly summary from the backend using aggregate, de-identified observations only.
- FR10: Keep the camera feature unavailable in the MVP.
- FR11: Offer Path Trace with seeded path geometry and on-device touch-sample scoring.
- FR12: Offer Dot Tap with seeded target positions; no punishing timeout that locks out slower motor responses.
- FR13: Surface one to three next-activity adaptations derived from present domains only.

## Non-functional requirements

- NFR1: Swift 6 strict-concurrency compilation.
- NFR2: iOS 18+ and macOS 15+ native SwiftUI targets.
- NFR3: Core activity logic has deterministic unit tests.
- NFR4: Backend schemas reject extra fields and direct identifiers.
- NFR5: No raw request-body logging or persistent database in MVP.
- NFR6: Accessibility labels, Dynamic Type, keyboard input, and reduced-motion behavior are supported.
- NFR7: Camera and raw-media invariants are test enforced.

## Out of scope

Diagnosis, disability screening, psychiatric scoring, projective ink-blot tools, emotion recognition, gaze-based assessment, camera capture, audio, classroom ranking, automated placement, student accounts, longitudinal records, parent portals, real-time intervention, and automated eligibility or “learning plan” diagnosis.

## Acceptance outcome

A clean checkout can run `make bootstrap && make test`, build the native targets with signing disabled, and launch an offline multi-activity session whose profile language is observational, traceable, and limited to next-activity adaptations.
