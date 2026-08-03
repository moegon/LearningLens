# Learning Lens API

This stateless FastAPI service turns de-identified aggregate observations into an educator-friendly summary. It contains no database and does not accept raw events, names, free-form notes, images, video, audio, or face data.

By default, `OPENAI_ENABLED=false` and the service uses a deterministic local summary. To exercise the optional standard OpenAI Responses API provider, set both `OPENAI_ENABLED=true` and `OPENAI_API_KEY` in a local `.env` or process environment. Never commit the key.

The route is `POST /v1/educator-insights`; interactive local documentation is available at `/docs`.
