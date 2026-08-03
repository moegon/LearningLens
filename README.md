# Learning Lens

Learning Lens is a privacy-first, game-based learning observation tool for educators. Its first vertical slice runs entirely on-device and turns a short pattern-memory activity into transparent, non-diagnostic observations that an educator can review.

The repository contains:

- a Swift 6 SwiftUI app for iOS and macOS;
- a shared, testable `LearningLensCore` package;
- an optional FastAPI educator-insight service using the standard OpenAI Responses API;
- BMAD v6 project workflows and implementation artifacts;
- child-safety, privacy, validation, and camera-governance documentation.

> Learning Lens does not diagnose learning disabilities, infer emotion, or replace a qualified professional. Outputs are observations and teaching hypotheses that require educator judgment.

## Current MVP

The validated MVP includes one offline activity, Pattern Pathfinder. It records only task interaction data such as correctness, response time, and error recovery. Camera features are excluded, disabled by default, and cannot be enabled by the current app binary because it has no camera permission declaration or capture implementation.

## Quick start

Requirements: Xcode 26+, Swift 6, Python 3.13+, and `uv`.

```sh
make bootstrap
make test
open LearningLens.xcworkspace
```

Run the optional backend locally:

```sh
cp .env.example .env
make backend-run
```

Without `OPENAI_API_KEY`, the backend returns a deterministic, clearly labelled local summary. If a key is provided, it uses the standard OpenAI API; there is no separate public “Educators API.”

## Repository map

| Path | Purpose |
| --- | --- |
| `apple/` | SwiftUI applications and shared Swift package |
| `backend/` | FastAPI educator-insight service |
| `docs/bmad/` | BMAD planning and implementation artifacts |
| `docs/governance/` | Privacy and child-safety controls |
| `docs/adr/` | Architecture decisions, including the camera safety gate |
| `.agents/skills/` and `_bmad/` | BMAD v6.10.0 Codex installation |

See [the implementation handoff](docs/codex/handoff.md) and [camera ADR](docs/adr/0002-camera-sensing-safety-gate.md) before extending the product.

## License

Apache-2.0. See [LICENSE](LICENSE).
