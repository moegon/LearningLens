from __future__ import annotations

from uuid import UUID

from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app
from app.schemas import EducatorInsightRequest
from app.services.insights import InsightService

SESSION_ID = "00000000-0000-0000-0000-000000000042"


def settings() -> Settings:
    return Settings(
        openai_enabled=False,
        openai_api_key=None,
        openai_model="gpt-4.1-mini",
        allowed_origins=("http://localhost:3000",),
    )


def payload() -> dict[str, object]:
    return {
        "anonymous_session_id": SESSION_ID,
        "purpose": "educator_summary",
        "observations": [
            {
                "domain": "Visual working memory",
                "normalized_task_score": 0.75,
                "evidence_count": 4,
                "summary": "Reproduced most symbols in their original positions.",
                "evidence": "Matched 75% of symbol positions across 4 trials.",
                "caveat": "Timing and the setting can affect this result.",
            },
            {
                "domain": "Sequencing",
                "normalized_task_score": 0.5,
                "evidence_count": 4,
                "summary": "Completed 2 of 4 sequences in the exact order.",
                "evidence": "The longest exact sequence contained 3 symbols.",
                "caveat": "This is task-specific evidence.",
            },
        ],
    }


def test_health_reports_provider_disabled() -> None:
    with TestClient(create_app(settings())) as client:
        response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok", "openai_enabled": False}


def test_local_summary_preserves_observations_and_safety_notice() -> None:
    with TestClient(create_app(settings())) as client:
        response = client.post("/v1/educator-insights", json=payload())

    assert response.status_code == 200
    body = response.json()
    assert body["provider"] == "local"
    assert body["anonymous_session_id"] == SESSION_ID
    assert len(body["observations"]) == 2
    assert "not a diagnosis" in body["safety_notice"].lower()


def test_contract_rejects_identifiers_and_raw_media_fields() -> None:
    unsafe = payload()
    unsafe["child_name"] = "Example Child"
    unsafe["raw_video"] = "base64-data"

    with TestClient(create_app(settings())) as client:
        response = client.post("/v1/educator-insights", json=unsafe)

    assert response.status_code == 422


def test_contract_rejects_diagnostic_claims() -> None:
    unsafe = payload()
    observations = unsafe["observations"]
    assert isinstance(observations, list)
    observations[0]["summary"] = "This indicates dyslexia."

    with TestClient(create_app(settings())) as client:
        response = client.post("/v1/educator-insights", json=unsafe)

    assert response.status_code == 422
    assert "diagnostic and emotion claims are prohibited" in response.text


class FailingRemoteProvider:
    async def summarize(self, request: EducatorInsightRequest):  # noqa: ANN201
        raise RuntimeError("simulated provider failure")


def test_remote_failure_falls_back_without_exposing_error() -> None:
    app = create_app(settings())
    app.state.insight_service = InsightService(remote=FailingRemoteProvider())

    with TestClient(app) as client:
        response = client.post("/v1/educator-insights", json=payload())

    assert response.status_code == 200
    assert response.json()["provider"] == "local"
    assert "simulated" not in response.text


def test_request_model_uses_anonymous_uuid() -> None:
    parsed = EducatorInsightRequest.model_validate(payload())
    assert parsed.anonymous_session_id == UUID(SESSION_ID)


def test_path_and_tap_domains_are_accepted() -> None:
    body = payload()
    observations = body["observations"]
    assert isinstance(observations, list)
    observations.extend(
        [
            {
                "domain": "Path following",
                "normalized_task_score": 0.6,
                "evidence_count": 3,
                "summary": "Covered parts of the paths with some deviation from the guide line.",
                "evidence": "Average path coverage 55% across 3 trials.",
                "caveat": "Device size and motor access can affect this result.",
            },
            {
                "domain": "Tap-target timing",
                "normalized_task_score": 0.7,
                "evidence_count": 3,
                "summary": "Contacted some tap targets and missed others during this activity.",
                "evidence": "Hit 70% of targets across 3 rounds; median response band 0.8–1.6s.",
                "caveat": "Timing on this task is not a measure of ability.",
            },
        ]
    )

    with TestClient(create_app(settings())) as client:
        response = client.post("/v1/educator-insights", json=body)

    assert response.status_code == 200
    steps = response.json()["next_steps"]
    assert any("path-practice" in step.lower() or "guide line" in step.lower() for step in steps)
    assert any("tap targets" in step.lower() for step in steps) or len(steps) == 3

