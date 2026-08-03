# Privacy policy and data map

## Principles

Learning Lens minimizes collection, keeps the core experience offline, and gives the educator control. The first MVP creates no child account and collects no name, email, school identifier, precise location, audio, photo, or video.

## MVP data map

| Data | Location | Retention | External transmission |
| --- | --- | --- | --- |
| Pattern choices and timing | App memory | Current session | Never |
| Aggregate domain observations | App memory | Current session | Optional, only after educator action |
| Anonymous session identifier | App/service memory | Request lifetime | Only when educator requests a server summary |
| Raw camera/audio | Not collected | None | Prohibited |

The FastAPI service is stateless and does not persist request bodies. Production infrastructure must disable body logging and use a short operational-log retention window before any pilot.

## OpenAI boundary

The OpenAI provider is disabled by default. When enabled, it receives only an anonymous session identifier plus enumerated aggregate observations. The request prompt forbids diagnosis and requires uncertainty language. Structured output is validated before return. API-key handling and provider data controls must be reviewed before a live child-data pilot.

## Data subject controls

Because the MVP is session-only, leaving or restarting deletes the record. Any future persistence requires deletion, export, guardian access, retention, tenancy, and audit designs before implementation.
