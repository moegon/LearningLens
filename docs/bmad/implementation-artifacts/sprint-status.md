# Sprint status

## Sprint 1: Offline vertical slice

- Safe foundation: complete
- Pattern engine: complete
- Local observation builder: complete
- Native SwiftUI shell: complete
- Optional educator service: complete
- Automated validation: complete locally
- Expert/privacy review: pending external review
- Camera sensing: blocked by ADR-0002

## Sprint 2: Multi-activity motor/cognitive slice (Epic 9)

- Hard refusals documented: complete
- Expanded Pattern Pathfinder: complete
- Path Trace: complete
- Dot Tap: complete
- Observation merger + next-activity adaptations: complete
- Backend domain alignment: complete

## Sprint 1–2 revision log

| Date | Change | Artifacts touched |
| --- | --- | --- |
| 2026-08-03 | BUILD FOR GOOD compliance pass: README sections (what / who / how used / Codex / run), submission draft, demo + TestFlight placeholder docs | `README.md`, `docs/codex/demo.md`, `docs/codex/submission-reply.md`, `docs/codex/handoff.md`, `docs/bmad/planning-artifacts/product-brief.md`, this file |
| 2026-08-03 | TestFlight public invite published | `https://testflight.apple.com/join/e3Q3mtsz` — `docs/codex/demo.md`, root `README.md` |
| 2026-08-03 | Comprehensive README: screenshots, workflow, observation tools, rating metrics, TestFlight | `README.md`, `docs/readme/*.png` |
| 2026-08-03 | Registered iOS bundle `com.moegon.LearningLens` in ASC (`D5W7QA884N`); app created (`6797631334`) | `docs/codex/demo.md`, `docs/codex/task-board.md` |
| 2026-08-03 | Default OpenAI model corrected to `gpt-4.1-mini` for Responses API | `.env.example`, `backend/app/config.py`, backend tests |
| 2026-08-03 | Epic 9 multi-activity expansion: Path Trace + Dot Tap + refusals for projective/psychiatric tools; next-activity adaptations only | PRD, product brief, epics, Core package, SwiftUI, backend, README, this file |
| 2026-08-04 | On-device educator summary polish: Metal task names, session headline, evidence/caveat labels, practice CTAs; FR9 LLM overlay deferred | `LearningProfile.swift`, `ProfileView.swift`, Core tests, `docs/research/learning-metrics-tools.md` |
| 2026-08-04 | Commit Metal 3D pack + educator summary to GitHub; TestFlight build `7` | `LearningLensMetal`, App shell, Core models, `project.yml` |

## Challenge alignment (BUILD FOR GOOD)

| Criterion | Mapped story / artifact | Status |
| --- | --- | --- |
| Positive education / accessibility impact | Product brief + PRD FR1–FR13 | Met |
| Codex throughout development | BMAD skills + `docs/codex/handoff.md` | Met |
| OpenAI API where it adds value | Optional Responses API insight provider | Met (opt-in) |
| Public GitHub repo | https://github.com/moegon/LearningLens | Met |
| Demo link or video | TestFlight open invite | Met — https://testflight.apple.com/join/e3Q3mtsz |
| No secrets in git | `.gitignore` + `.env.example` only | Met |
| Non-diagnostic multi-activity scope | Epic 9; projective/psychiatric tools refused | Met |
