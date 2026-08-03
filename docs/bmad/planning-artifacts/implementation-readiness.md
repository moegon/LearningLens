# Implementation readiness review

- Status: Ready for the first offline vertical slice
- Review date: 2026-08-03

## Ready

- Product boundary and user are explicit.
- One testable activity is defined.
- Swift package and API boundaries are defined.
- Privacy, child-safety, and camera decisions are recorded.
- Acceptance criteria map to deterministic tests.

## Must remain blocked

- Camera or gaze implementation until ADR-0002 is approved.
- Child pilot until expert, privacy, and consent materials are approved.
- Persistent profiles until identity, retention, access, deletion, and tenancy are designed.
- Consequential educator decisions or diagnostic claims under all circumstances.

## First slice acceptance map

| Requirement | Verification |
| --- | --- |
| Deterministic pattern engine | Swift package tests |
| Evidence-based local observations | Swift profile-builder tests |
| Camera disabled and raw media forbidden | Swift privacy-policy tests and plist inspection |
| De-identified API contract | FastAPI schema and route tests |
| Safe offline fallback | FastAPI service tests |
| Native iOS/macOS workspace | Xcode build for both schemes |
