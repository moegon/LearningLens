from __future__ import annotations

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware

from app.config import Settings
from app.schemas import EducatorInsightRequest, EducatorInsightResponse, HealthResponse
from app.services.insights import InsightService, OpenAIInsightProvider


def create_app(settings: Settings | None = None) -> FastAPI:
    resolved = settings or Settings.from_environment()
    remote = None
    if resolved.can_call_openai:
        remote = OpenAIInsightProvider(
            api_key=resolved.openai_api_key or "",
            model=resolved.openai_model,
        )

    app = FastAPI(
        title="Learning Lens API",
        version="0.1.0",
        description=(
            "Creates bounded educator summaries from de-identified aggregate task observations. "
            "This service does not diagnose or accept raw media."
        ),
    )
    app.state.settings = resolved
    app.state.insight_service = InsightService(remote=remote)

    app.add_middleware(
        CORSMiddleware,
        allow_origins=list(resolved.allowed_origins),
        allow_credentials=False,
        allow_methods=["GET", "POST"],
        allow_headers=["Content-Type"],
    )

    @app.get("/health", response_model=HealthResponse)
    async def health() -> HealthResponse:
        return HealthResponse(status="ok", openai_enabled=resolved.can_call_openai)

    @app.post("/v1/educator-insights", response_model=EducatorInsightResponse)
    async def educator_insights(
        payload: EducatorInsightRequest,
        request: Request,
    ) -> EducatorInsightResponse:
        service: InsightService = request.app.state.insight_service
        return await service.summarize(payload)

    return app


app = create_app()
