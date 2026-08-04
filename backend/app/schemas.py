from __future__ import annotations

import re
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

DomainName = Literal[
    "Visual working memory",
    "Attention and task regulation",
    "Sequencing",
    "Visual versus verbal problem-solving",
    "Path following",
    "Tap-target timing",
    "Rule shifting",
    "Rhythm sequencing",
]

_DIAGNOSTIC_CLAIM = re.compile(
    r"\b(?:has|shows|indicates|diagnoses|likely has|at risk for)\s+"
    r"(?:adhd|autism|dyslexia|disability|disorder|condition)\b",
    re.IGNORECASE,
)
_EMOTION_CLAIM = re.compile(
    r"\b(?:is|was|seems|appears)\s+(?:angry|anxious|bored|depressed|sad|happy)\b",
    re.IGNORECASE,
)


def assert_observational_language(value: str) -> str:
    if _DIAGNOSTIC_CLAIM.search(value) or _EMOTION_CLAIM.search(value):
        raise ValueError(
            "Use observable task language; diagnostic and emotion claims are prohibited"
        )
    return value


class StrictModel(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)


class ObservationInput(StrictModel):
    domain: DomainName
    normalized_task_score: float = Field(ge=0, le=1)
    evidence_count: int = Field(ge=1, le=100)
    summary: str = Field(min_length=1, max_length=280)
    evidence: str = Field(min_length=1, max_length=280)
    caveat: str = Field(min_length=1, max_length=280)

    _safe_summary = field_validator("summary", "evidence", "caveat")(
        assert_observational_language
    )


class EducatorInsightRequest(StrictModel):
    anonymous_session_id: UUID
    purpose: Literal["educator_summary"] = "educator_summary"
    observations: list[ObservationInput] = Field(min_length=1, max_length=8)

    @model_validator(mode="after")
    def domains_must_be_unique(self) -> EducatorInsightRequest:
        domains = [observation.domain for observation in self.observations]
        if len(domains) != len(set(domains)):
            raise ValueError("Each learning domain may appear only once")
        return self


class EducatorObservation(StrictModel):
    domain: DomainName
    observation: str = Field(min_length=1, max_length=400)
    evidence: str = Field(min_length=1, max_length=400)
    caveat: str = Field(min_length=1, max_length=400)

    _safe_text = field_validator("observation", "evidence", "caveat")(
        assert_observational_language
    )


class ModelInsightPayload(StrictModel):
    headline: str = Field(min_length=1, max_length=160)
    observations: list[EducatorObservation] = Field(min_length=1, max_length=8)
    next_steps: list[str] = Field(min_length=1, max_length=3)

    _safe_headline = field_validator("headline")(
        assert_observational_language
    )

    @field_validator("next_steps")
    @classmethod
    def next_steps_must_be_safe(cls, value: list[str]) -> list[str]:
        return [assert_observational_language(step) for step in value]


class EducatorInsightResponse(ModelInsightPayload):
    anonymous_session_id: UUID
    provider: Literal["local", "openai"]
    safety_notice: str = Field(min_length=1, max_length=240)


class HealthResponse(StrictModel):
    status: Literal["ok"] = "ok"
    openai_enabled: bool
