from __future__ import annotations

from typing import Protocol

from openai import AsyncOpenAI

from app.schemas import (
    EducatorInsightRequest,
    EducatorInsightResponse,
    EducatorObservation,
    ModelInsightPayload,
)

SAFETY_NOTICE = (
    "This describes short activities in one session. It is not a diagnosis or a measure "
    "of ability, and an educator must interpret it in context."
)

SYSTEM_PROMPT = """You write short educator-facing summaries from aggregate task observations.
Use only the supplied evidence. Describe directly observable task behavior and uncertainty.
Never diagnose, screen for, or imply a disability, disorder, emotion, personality, intelligence,
or protected trait. Never recommend grading, placement, discipline, eligibility, or treatment.
Offer one to three low-risk ways to adapt the next classroom activity. Do not request or mention
names, images, video, audio, gaze, facial expressions, or other personal data. Return the exact
structured response requested by the schema."""


class InsightProvider(Protocol):
    async def summarize(self, request: EducatorInsightRequest) -> EducatorInsightResponse: ...


class LocalInsightProvider:
    async def summarize(self, request: EducatorInsightRequest) -> EducatorInsightResponse:
        observations = [
            EducatorObservation(
                domain=item.domain,
                observation=item.summary,
                evidence=item.evidence,
                caveat=item.caveat,
            )
            for item in request.observations
        ]

        next_steps: list[str] = []
        domains = {item.domain for item in request.observations}
        if "Visual working memory" in domains:
            next_steps.append(
                "Try presenting visual information in shorter chunks and allow an unscored repeat."
            )
        if "Sequencing" in domains:
            next_steps.append(
                "Offer one step at a time, then invite the learner to restate the order."
            )
        if "Path following" in domains:
            next_steps.append(
                "Offer an unscored path-practice round with a wider guide line before scored tracing."
            )
        if "Tap-target timing" in domains:
            next_steps.append(
                "Slow the presentation pace and enlarge tap targets; compare hits without timing pressure."
            )
        if "Rule shifting" in domains:
            next_steps.append(
                "Announce the next sorting rule aloud and offer an unscored practice switch before scored rounds."
            )
        if "Rhythm sequencing" in domains:
            next_steps.append(
                "Slow the beat interval and widen the on-beat window for an unscored rhythm practice."
            )
        if not next_steps:
            next_steps.append(
                "Repeat a comparable activity in a different setting and compare "
                "direct observations."
            )

        return EducatorInsightResponse(
            anonymous_session_id=request.anonymous_session_id,
            provider="local",
            headline="Activity observations are ready for educator review.",
            observations=observations,
            next_steps=next_steps[:3],
            safety_notice=SAFETY_NOTICE,
        )


class OpenAIInsightProvider:
    def __init__(self, *, api_key: str, model: str) -> None:
        self._client = AsyncOpenAI(api_key=api_key)
        self._model = model

    async def summarize(self, request: EducatorInsightRequest) -> EducatorInsightResponse:
        response = await self._client.responses.parse(
            model=self._model,
            input=[
                {"role": "developer", "content": SYSTEM_PROMPT},
                {"role": "user", "content": request.model_dump_json()},
            ],
            text_format=ModelInsightPayload,
            store=False,
            safety_identifier=f"learning-lens-{request.anonymous_session_id}",
        )
        parsed = response.output_parsed
        if parsed is None:
            raise RuntimeError("OpenAI returned no validated educator insight payload")

        return EducatorInsightResponse(
            anonymous_session_id=request.anonymous_session_id,
            provider="openai",
            headline=parsed.headline,
            observations=parsed.observations,
            next_steps=parsed.next_steps,
            safety_notice=SAFETY_NOTICE,
        )


class InsightService:
    def __init__(
        self,
        *,
        local: InsightProvider | None = None,
        remote: InsightProvider | None = None,
    ) -> None:
        self._local = local or LocalInsightProvider()
        self._remote = remote

    async def summarize(self, request: EducatorInsightRequest) -> EducatorInsightResponse:
        if self._remote is not None:
            try:
                return await self._remote.summarize(request)
            except Exception:
                # The canonical observations remain local and useful if the optional provider fails.
                pass
        return await self._local.summarize(request)
