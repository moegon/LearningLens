# Architecture

```mermaid
flowchart LR
    A["SwiftUI session shell"] --> M["LearningLensMetal MTKView"]
    M --> B["LearningLensCore events + scoring"]
    B --> C["Per-activity builders + merger"]
    C --> D["Educator observations + practice recipes"]
    D -. "optional aggregate only" .-> E["FastAPI validation"]
    E --> F["Deterministic summary"]
    E -. "provider enabled" .-> G["OpenAI Responses API"]
```

## Apple workspace

`LearningLens.xcworkspace` contains an XcodeGen-produced project with separate native iOS and macOS applications. Local packages:

- **LearningLensCore** — generators, scoring, profile language, adaptations, practice recipes, privacy policy constants.
- **LearningLensMetal** — Metal renderer, raycasting, and the five 3D game scenes (Prism, Ribbon, Orbit, Rule Shift, Beat Bridges).

SwiftUI owns HUD chrome and ephemeral navigation; Metal owns real-time 3D presentation.

## Backend

FastAPI validates a narrow Pydantic request. `InsightService` always provides a deterministic implementation. `OpenAIInsightProvider` is constructed only when both `OPENAI_ENABLED=true` and `OPENAI_API_KEY` are present. The provider uses the Responses API and validates structured output against the same response model.

## Trust boundaries

- Device boundary: raw task events stay local.
- Service boundary: only aggregate enumerated observations cross it.
- Model boundary: no identifier or free-form child data; typed output plus post-validation.
- Camera boundary: no implementation or permission in MVP.

## Failure behavior

Network and model errors fall back to the deterministic summary. Invalid data returns a validation error without partial processing. Insufficient evidence produces no score. No model output can alter the canonical local observations.
