# Learning Lens

Privacy-first, game-based learning observation for educators. A short in-class session runs three offline activities and produces transparent, non-diagnostic observation cards—without diagnosing a child, uploading media, or requiring a network.

> Learning Lens does **not** diagnose learning disabilities, screen for disorders, infer emotion, or replace a qualified professional. Outputs are bounded task observations and low-risk next-activity adaptations that require educator judgment.

**Public repo:** https://github.com/moegon/LearningLens

## Try the iOS beta (TestFlight)

**Public invite:** [Join Learning Lens on TestFlight](https://testflight.apple.com/join/e3Q3mtsz)

If a desktop browser on GitHub shows *“This beta isn’t accepting any new testers right now,”* that usually means Apple’s **external Beta App Review** has not finished yet—not that the invite URL is wrong. Use the steps below once a build is approved for external testing.

1. On an **iPhone or iPad**, install [TestFlight](https://apps.apple.com/app/testflight/id899247664) from the App Store.
2. Open the invite **on that device** (Safari or Notes)—do not rely on a Mac desktop preview of the GitHub README:
   - Web: https://testflight.apple.com/join/e3Q3mtsz
   - Or paste into Safari: `itms-beta://testflight.apple.com/join/e3Q3mtsz`
3. Tap **Accept**, then **Install** for Learning Lens.
4. If the page still says it is not accepting testers, wait for Beta App Review (often within a day) and try again—internal team builds may already work in App Store Connect meanwhile.

Privacy policy for the beta: https://moegon.github.io/LearningLens/privacy/

---

## Screenshots

| Welcome | Pattern Pathfinder | Path Trace |
| :---: | :---: | :---: |
| ![Welcome](docs/readme/01-welcome.png) | ![Pattern Pathfinder](docs/readme/02-pattern-pathfinder.png) | ![Path Trace](docs/readme/04-path-trace.png) |

| Dot Tap | Educator observations |
| :---: | :---: |
| ![Dot Tap](docs/readme/05-dot-tap.png) | ![Observations](docs/readme/03-observations.png) |

---

## What you built

Learning Lens is a native Swift 6 / SwiftUI app (iOS + macOS) plus an optional FastAPI educator-insight service.

- **Three on-device activities:** Pattern Pathfinder → Path Trace → Dot Tap in one educator-started session.
- **Four observation domains:** visual working memory, sequencing, path following, and tap-target timing.
- **Local scoring:** Deterministic, evidence-linked observation cards with caveats; works fully offline.
- **Next-activity adaptations:** Up to three low-risk classroom tweaks derived from present domains only.
- **Optional OpenAI summary:** When explicitly enabled, aggregate de-identified observations go to the OpenAI Responses API. Child names, images, audio, and free-form notes are never sent.
- **Safety defaults:** Camera is out of MVP scope, disabled by default, and absent from the binary.

---

## Who it helps

| Audience | How |
| --- | --- |
| Classroom educators & learning-support staff | Clear language for what they just observed, plus low-risk next-activity adaptations |
| Learners (children / students) | A short game-like session with no student accounts and no lasting child profile |
| Schools / guardians / privacy leads | On-device measurement, no raw media upload, explicit non-diagnostic framing |

---

## Demo

| Channel | Link |
| --- | --- |
| **TestFlight public invite** | [https://testflight.apple.com/join/e3Q3mtsz](https://testflight.apple.com/join/e3Q3mtsz) |
| TestFlight deep link (device) | `itms-beta://testflight.apple.com/join/e3Q3mtsz` |
| Privacy policy | https://moegon.github.io/LearningLens/privacy/ |
| Source & docs | https://github.com/moegon/LearningLens |
| Local run | [How to run](#how-to-run-the-project) — scheme `LearningLensiOS` or `LearningLensMac` |

**Join correctly:** Install TestFlight → open the invite on an iPhone/iPad → Accept → Install. Opening the README link only on a Mac often fails or shows “not accepting testers” until external Beta App Review completes. See [docs/codex/demo.md](docs/codex/demo.md).

After the scored session, educator observation cards can launch **unscored student practice games** matched to areas that may need work (practice results never update the cards).

---

## Session workflow

```mermaid
flowchart TD
  A[Welcome — purpose, privacy, not a diagnosis] --> B[Pattern Pathfinder]
  B --> C[Path Trace]
  C --> D[Dot Tap]
  D --> E[SessionObservationMerger]
  E --> F[Educator view — observation cards + adaptations]
  F --> G{Discard session}
  G -->|Yes| H[Clear in-memory state → Welcome]
  F -. optional educator action .-> I[POST /v1/educator-insights]
  I --> J{OPENAI_ENABLED?}
  J -->|No / failure| K[Deterministic local summary]
  J -->|Yes| L[OpenAI Responses API]
  L -->|failure| K
```

### Step by step

1. **Educator starts** the session — no child login, no account, no cloud required.
2. **Pattern Pathfinder** — learner remembers and rebuilds symbol sequences (default lengths 2–7).
3. **Path Trace** — learner traces three seeded guide paths with finger or pointer.
4. **Dot Tap** — learner taps successive on-screen targets across three rounds (no countdown penalty).
5. **Educator view** — observation cards (domain, summary, evidence, caveat) plus ≤3 next-activity adaptations.
6. **Student practice (optional)** — play short unscored games from observation cards or the practice list; results stay off the profile.
7. **Discard** — clears in-memory session data immediately. MVP does not keep longitudinal student records.

Intended setting: classrooms, learning-support sessions, and accessibility reviews where transparent task evidence matters more than a label. Target duration is roughly 10–15 minutes.

---

## Observation tools (what the session measures)

These are **observation instruments**, not diagnostic screening tools. Each activity records only task interaction data on device.

### 1. Pattern Pathfinder

| | |
| --- | --- |
| **Purpose** | Pattern-memory reconstruction → visual working memory + sequencing observations |
| **Symbols** | Circle ●, Triangle ▲, Square ■, Star ★ |
| **Trials** | Six deterministic lengths: `[2, 3, 4, 5, 6, 7]` (seeded LCG; no immediate symbol repeats) |
| **Presentation** | Pattern shown ~2.0s (2.5s with Reduce Motion), then hidden for reconstruction |
| **Records** | Expected sequence, submitted sequence, positional matches, exact-match flag, error count, elapsed seconds |

### 2. Path Trace

| | |
| --- | --- |
| **Purpose** | Follow a simple on-screen path → path-following observation (never “fine-motor disorder”) |
| **Trials** | Three seeded polyline shapes with mild jitter on a 0–1 normalized board |
| **Input** | Continuous finger/pointer samples along the guide |
| **Records** | Control points, touch samples, elapsed seconds, completion ratio, mean deviation, combined accuracy |

### 3. Dot Tap

| | |
| --- | --- |
| **Purpose** | Tap targets as they appear → tap-target timing observation |
| **Trials** | Three rounds with 4, 5, then 6 seeded targets (minimum spacing) |
| **Rules** | No punishing timeout; slow responses are still valid evidence |
| **Records** | Per-target hit/miss, latency seconds, hit rate, median latency band |

### Explicitly refused tools

Ink blots / projective tests, emotion or “reaction” inference, psychiatric criteria, mental-state labels, disability screening, camera/gaze/biometric sensing, audio capture, classroom ranking, and automated placement or eligibility decisions.

---

## Rating metrics

All scores are **bounded to \[0, 1\]** on-device. Cards show plain-language summaries and evidence—not percentiles, disability labels, or red/green risk. A domain observation is **suppressed** if that activity yields fewer than **3** completed trials.

### Trial-level metrics

| Tool | Metric | Formula |
| --- | --- | --- |
| Pattern Pathfinder | Positional accuracy | `matchingPositions / sequenceLength` |
| Pattern Pathfinder | Exact match | `expectedSequence == submittedSequence` |
| Pattern Pathfinder | Error count | `max(0, max(seqLen, respLen) − matchingPositions)` |
| Pattern Pathfinder | Elapsed time | Seconds from input start → submit |
| Path Trace | Completion ratio | Fraction of densified path points within hit radius `0.08` of any sample |
| Path Trace | Mean deviation | Mean distance from samples to nearest path point (normalized) |
| Path Trace | Accuracy | `0.7 × completion + 0.3 × clamp(1 − meanDeviation/hitRadius)` |
| Dot Tap | Hit rate | `hits / targetCount` |
| Dot Tap | Median latency | Median of response latencies (seconds) |
| Dot Tap | Accuracy | Hit rate (latency informs evidence bands only—not a fail grade) |

### Domain scores (observation cards)

| Domain | Source activity | `normalizedTaskScore` | Evidence language |
| --- | --- | --- | --- |
| **Visual working memory** | Pattern Pathfinder | Mean positional accuracy across trials | `Matched N% of symbol positions across M trials.` |
| **Sequencing** | Pattern Pathfinder | Exact matches ÷ trial count | Longest exactly reproduced sequence length |
| **Path following** | Path Trace | Mean path accuracy across trials | Average path coverage % + mean deviation |
| **Tap-target timing** | Dot Tap | Mean hit rate across rounds | Hit % + median latency band |

### Summary wording thresholds

| Domain | High | Mid | Lower |
| --- | --- | --- | --- |
| Visual working memory | score ≥ 0.80 — “most symbols…” | ≥ 0.50 — “some symbols…” | else — “longer visual patterns harder…” |
| Sequencing | Exact-match count embedded in summary | — | — |
| Path following | score ≥ 0.75 — “stayed close…” | ≥ 0.45 — “parts of the paths…” | else — “staying on guide paths harder…” |
| Tap-target timing | hit rate ≥ 0.80 — “most tap targets…” | ≥ 0.50 — “some…missed others…” | else — “missed many…” |

### Latency bands (Dot Tap evidence only)

| Median latency | Band label |
| --- | --- |
| &lt; 0.8s | under 0.8s |
| 0.8–1.6s | 0.8–1.6s |
| ≥ 1.6s | over 1.6s |

### Next-activity adaptations (≤ 3)

Derived only from domains present in the session:

| Domain present | When | Suggested adaptation |
| --- | --- | --- |
| Visual working memory | score &lt; 0.80 | Shorter visual chunks + unscored repeat |
| Sequencing | score &lt; 0.80 | One step at a time; invite restating the order |
| Path following | score &lt; 0.75 | Unscored practice with a wider guide line |
| Tap-target timing | score &lt; 0.80 | Slow the pace, enlarge targets, compare hits without timing pressure |
| (fallback) | all scores high | Repeat a comparable activity in a different setting and compare observations |

Every card includes a **caveat** (timing, motor access, fatigue, setting, device). The profile disclaimer states the session is not a diagnosis or measure of ability.

---

## How it will be used

1. An educator starts a session (no child login).
2. The learner completes Pattern Pathfinder, Path Trace, and Dot Tap.
3. The app shows observation cards with evidence, caveats, and next-activity adaptations.
4. Optionally, the educator requests a summary from the local backend; with OpenAI enabled it uses structured Responses API output, otherwise a labelled local summary.
5. The educator may discard the session immediately.

---

## How Codex helped

Codex was used end-to-end for this project:

- Installed and ran **BMAD v6** workflows (PRD, architecture, epics, readiness) under `docs/bmad/` and `.agents/skills/`.
- Implemented `LearningLensCore` (activities, scoring, merger, adaptations), SwiftUI shell, and privacy-gated FastAPI insight service.
- Authored child-safety, privacy, and camera ADRs so OpenAI integration stays observational and opt-in.
- Kept a deterministic local summary path so the product still works when `OPENAI_ENABLED=false`.

---

## How to run the project

Requirements: Xcode 26+, Swift 6, Python 3.13+, and [`uv`](https://github.com/astral-sh/uv).

```sh
make bootstrap
make test
open LearningLens.xcworkspace
```

Optional educator-insight backend:

```sh
cp .env.example .env
make backend-run
```

Without `OPENAI_API_KEY` (or with `OPENAI_ENABLED=false`), the backend returns a deterministic, clearly labelled local summary. To use OpenAI, set both `OPENAI_ENABLED=true` and `OPENAI_API_KEY` in `.env`. Never commit `.env` or API keys.

---

## Privacy & safety at a glance

| Control | Behavior |
| --- | --- |
| Camera / mic / biometrics | Not in MVP binary; opt-in research only behind ADR-0002 |
| Raw media | Never uploaded or persisted |
| Identifiers to models | No child name, image, voice, birth date, school ID, or free-form notes |
| Scoring authority | Swift Core owns canonical observations; backend may only rephrase aggregates |
| Language gate | Backend rejects diagnostic and emotion-claim patterns |
| Session data | Discard clears memory; no longitudinal student records in MVP |

See [privacy](docs/governance/privacy.md), [child safety](docs/governance/child-safety.md), and [camera ADR](docs/adr/0002-camera-sensing-safety-gate.md).

---

## BUILD FOR GOOD (submission checklist)

| Requirement | Status |
| --- | --- |
| Helps people / education / accessibility | Yes — educator observation tool for learning support |
| Codex used throughout development | Yes — BMAD + implementation |
| OpenAI API where it adds value | Yes — optional Responses API educator summary |
| Public GitHub repository | https://github.com/moegon/LearningLens |
| Demo link or video | [TestFlight join](https://testflight.apple.com/join/e3Q3mtsz) — open on device; needs Beta App Review |
| README sections (what / who / how used / Codex / run) | This file |
| No API keys or `.env` committed | `.env` gitignored; only `.env.example` shipped |

---

## Repository map

| Path | Purpose |
| --- | --- |
| `apple/` | SwiftUI apps + `LearningLensCore` (activities, scoring, merger) |
| `backend/` | FastAPI educator-insight service |
| `docs/readme/` | Screenshots used in this README |
| `docs/bmad/` | BMAD planning and implementation artifacts |
| `docs/governance/` | Privacy and child-safety controls |
| `docs/adr/` | Architecture decisions, including the camera safety gate |
| `docs/codex/` | Handoff, demo, and task board |
| `.agents/skills/` and `_bmad/` | BMAD v6.10.0 Codex installation |

See [the implementation handoff](docs/codex/handoff.md) before extending the product.

## License

Apache-2.0. See [LICENSE](LICENSE).
