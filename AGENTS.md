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

## Cursor Cloud specific instructions

The cloud VM is Linux (x86_64). Two of the three components run here; the SwiftUI app does not.

- Backend (`backend/`, FastAPI): fully runnable/testable. Uses `uv` + a uv-managed Python 3.13. Standard commands live in the `Makefile` (`make backend-run`, `make backend-test`) and `README.md`. `make backend-run` serves on port 8000: health at `/health`, Swagger UI at `/docs`, main endpoint `POST /v1/educator-insights`. It runs fully offline: OpenAI is disabled by default and returns a deterministic local summary. To exercise the remote provider, copy `.env.example` to `.env` and set `OPENAI_ENABLED=true` plus `OPENAI_API_KEY`.
- Shared Swift package (`apple/Packages/LearningLensCore`): also runs on Linux. It only imports `Foundation` + `Testing`, so `make swift-test` (and thus `make test`, which chains swift-test + backend-test) passes here using a Swift 6 Linux toolchain installed via `swiftly`. Despite the iOS/macOS platforms in `Package.swift`, SwiftPM ignores those on Linux.
- SwiftUI app (`apple/App`) is macOS/Xcode-only: `make xcodegen`, `xcodebuild`, and running the app itself CANNOT be done on this Linux VM. Verify app-level changes via the `LearningLensCore` tests here and rely on the `macos-15` CI job for the app build.
- Toolchains are on `PATH` in login shells (`uv` via `~/.local/bin`, `swift` via `~/.local/share/swiftly` sourced in `~/.profile`). In non-login/non-interactive shells, prepend `~/.local/bin` to `PATH` and `source ~/.local/share/swiftly/env.sh` before running `swift`. The Swift package has no external dependencies, so nothing needs re-syncing after startup; the startup update script only refreshes backend deps.
