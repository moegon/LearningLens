# Codex handoff

## Start here

1. Read `AGENTS.md` and every file in `docs/adr/` and `docs/governance/`.
2. Read the PRD, architecture, epics, and readiness review under `docs/bmad/planning-artifacts/`.
3. Run `make bootstrap && make test`.
4. Open `LearningLens.xcworkspace`, never a generated project in isolation.

## Current state

The repository implements the first offline Pattern Pathfinder slice, shared iOS/macOS SwiftUI shell, and an optional FastAPI summary service. The camera feature is intentionally absent. The backend defaults to a deterministic provider and requires explicit configuration before calling OpenAI.

## Next safe story

Add a practice round and educator-controlled session reset, then run VoiceOver and keyboard-accessibility checks. Do not broaden the scoring claims or add persistence.

## BMAD

BMAD v6.10.0 is installed in `_bmad/` with Codex skills in `.agents/skills/`. Planning artifacts live in `docs/bmad/planning-artifacts`; implementation artifacts belong in `docs/bmad/implementation-artifacts`.
