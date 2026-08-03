# Codex handoff

## Start here

1. Read `AGENTS.md` and every file in `docs/adr/` and `docs/governance/`.
2. Read the PRD, architecture, epics, and readiness review under `docs/bmad/planning-artifacts/`.
3. Run `make bootstrap && make test`.
4. Open `LearningLens.xcworkspace`, never a generated project in isolation.

## Current state

The repository implements an offline multi-activity session (Pattern Pathfinder, Path Trace, Dot Tap), shared iOS/macOS SwiftUI shell, session observation merger with next-activity adaptations, and an optional FastAPI summary service. Projective/psychiatric tools are refused. The camera feature is intentionally absent. The backend defaults to a deterministic provider and requires explicit configuration before calling OpenAI.

The root README is aligned to the BUILD FOR GOOD submission rubric (what / who / how used / Codex / how to run). Demo distribution aims for a TestFlight open invitation; track the live URL in `docs/codex/demo.md` and `docs/codex/submission-reply.md`.

## Next safe story

1. ~~Publish TestFlight open invite~~ — https://testflight.apple.com/join/e3Q3mtsz (documented in README + `docs/codex/demo.md`).
2. Add a practice round and educator-controlled session reset, then run VoiceOver and keyboard-accessibility checks. Do not broaden the scoring claims or add persistence.

## BMAD

BMAD v6.10.0 is installed in `_bmad/` with Codex skills in `.agents/skills/`. Planning artifacts live in `docs/bmad/planning-artifacts`; implementation artifacts belong in `docs/bmad/implementation-artifacts`.
