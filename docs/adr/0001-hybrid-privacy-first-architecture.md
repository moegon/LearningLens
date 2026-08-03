# ADR-0001: Hybrid privacy-first architecture

- Status: Accepted
- Date: 2026-08-03

## Context

Learning Lens needs immediate, private interaction measurement and may later use a language model to translate de-identified observations into educator-friendly language. Child data and educational interpretations require tighter boundaries than a general analytics product.

## Decision

The Swift app owns activity delivery, event measurement, scoring, and the canonical observation record. The validated vertical slice works offline. The FastAPI service accepts only an anonymous session identifier and enumerated, aggregate observations. Its OpenAI provider is optional and disabled by default.

The external model may rephrase observations and propose low-risk classroom adaptations. It may not receive raw event streams, personal identifiers, camera data, audio, free-form notes, or make diagnostic claims. The server validates structured output and falls back to a deterministic summary.

## Consequences

- The child experience remains functional with no account, network, or API key.
- Model failures cannot block or change the measured profile.
- Educator summaries are bounded by a typed schema and explicit safety language.
- Longitudinal storage, identity, and multi-school administration are deferred.
