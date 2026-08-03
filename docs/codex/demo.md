# Demo & distribution

## Challenge requirement

BUILD FOR GOOD asks for a **demo link or video** in the submission thread, in addition to the public GitHub repo.

## Preferred demo: TestFlight open invitation

| Field | Value |
| --- | --- |
| Bundle ID (iOS) | `com.moegon.LearningLens` |
| ASC Bundle ID resource | `D5W7QA884N` |
| App Store Connect app | Learning Lens (ASC id `6797631334`) |
| Privacy policy | https://moegon.github.io/LearningLens/privacy/ |
| **Public TestFlight URL** | **https://testflight.apple.com/join/e3Q3mtsz** |

Open Testers group enabled (limit 10,000). External installs complete after Beta App Review approval; internal TestFlight is available once the build processes.

Also documented in the root [`README.md`](../../README.md) Demo section.

## Fallback demo (always available)

Reviewers can also run locally:

```sh
make bootstrap
make test
open LearningLens.xcworkspace
```

Use scheme `LearningLensiOS` (simulator) or `LearningLensMac`. Optional backend: `cp .env.example .env && make backend-run`.

## Privacy note for demos

Do not include learner names, photos, classroom identifiers, or API keys in recordings or shared builds. The MVP activities are offline and non-diagnostic; keep demo scripts observational.
