# Product requirements document

## Scope

### MVP domains

1. Visual working memory.
2. Attention and task regulation.
3. Sequencing and instruction processing.
4. Visual versus verbal problem-solving (future activity, not scored in slice one).

Leadership behaviours may be researched later as observable collaboration behaviours, never as a fixed type.

### First validated vertical slice

Pattern Pathfinder presents increasingly long symbol sequences, collects a learner's reconstruction, measures correctness and response time, and creates a transparent observation card. The entire slice works offline and does not persist data after the session.

## Functional requirements

- FR1: Explain the activity and non-diagnostic purpose in plain language.
- FR2: Require an educator to start a session; do not create a child account.
- FR3: Present at least three deterministic pattern trials.
- FR4: Record expected sequence, submitted sequence, elapsed time, and error count.
- FR5: Calculate bounded scores using documented local rules.
- FR6: Suppress a domain observation if evidence is insufficient.
- FR7: Show evidence and a caveat for every observation.
- FR8: Let the educator discard the session instantly.
- FR9: Optionally request an educator-friendly summary from the backend using aggregate, de-identified observations only.
- FR10: Keep the camera feature unavailable in the MVP.

## Non-functional requirements

- NFR1: Swift 6 strict-concurrency compilation.
- NFR2: iOS 18+ and macOS 15+ native SwiftUI targets.
- NFR3: Core activity logic has deterministic unit tests.
- NFR4: Backend schemas reject extra fields and direct identifiers.
- NFR5: No raw request-body logging or persistent database in MVP.
- NFR6: Accessibility labels, Dynamic Type, keyboard input, and reduced-motion behavior are supported.
- NFR7: Camera and raw-media invariants are test enforced.

## Out of scope

Diagnosis, disability screening, emotion recognition, gaze-based assessment, camera capture, audio, classroom ranking, automated placement, student accounts, longitudinal records, parent portals, and real-time intervention.

## Acceptance outcome

A clean checkout can run `make bootstrap && make test`, build the native targets with signing disabled, and launch an offline Pattern Pathfinder flow whose profile language is observational and traceable.
