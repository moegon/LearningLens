# Learning Lens implementation contract

## Mission

Build a privacy-first educational observation tool. Never describe Learning Lens as diagnosing, screening for, or detecting a disability. Educators make decisions; software provides bounded observations and possible activity adaptations.

## Required reading

Before changing product behavior, read:

- `docs/bmad/planning-artifacts/prd.md`
- `docs/bmad/planning-artifacts/architecture.md`
- `docs/governance/child-safety.md`
- `docs/governance/privacy.md`
- `docs/adr/0002-camera-sensing-safety-gate.md`

## Hard safety constraints

- Do not infer emotions, diagnoses, protected traits, identity, or mental state.
- Do not upload or persist raw camera, audio, face geometry, or biometric templates.
- Camera work is outside the validated MVP. It is opt-in and disabled by default.
- Do not add `NSCameraUsageDescription`, AVFoundation capture, Vision face landmarks, or ARKit face tracking without the approval checklist in ADR-0002.
- Never send a child name, image, voice, birth date, contact detail, school identifier, or free-form note to an external model.
- Keep the deterministic local summary available when the OpenAI provider is disabled.

## Engineering workflow

- Swift 6 strict concurrency and SwiftUI; put domain logic in `LearningLensCore`.
- Python code is typed and formatted; validate all request/response payloads with Pydantic.
- Add or update tests with every behavior change.
- Run `make test` before committing.
- Regenerate the Xcode project with `make xcodegen` after changing `project.yml`.
- Do not edit installer-managed BMAD files under `_bmad/` by hand.

## Definition of done

A story is done when its acceptance criteria are mapped, tests pass, privacy impact is documented, and all user-visible outputs remain observational and non-diagnostic.
