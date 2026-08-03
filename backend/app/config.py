from __future__ import annotations

import os
from dataclasses import dataclass


def _parse_bool(value: str | None, *, default: bool = False) -> bool:
    if value is None:
        return default
    return value.strip().lower() in {"1", "true", "yes", "on"}


@dataclass(frozen=True, slots=True)
class Settings:
    openai_enabled: bool
    openai_api_key: str | None
    openai_model: str
    allowed_origins: tuple[str, ...]

    @classmethod
    def from_environment(cls) -> Settings:
        api_key = os.getenv("OPENAI_API_KEY", "").strip() or None
        origins = tuple(
            origin.strip()
            for origin in os.getenv("ALLOWED_ORIGINS", "http://localhost:3000").split(",")
            if origin.strip()
        )
        return cls(
            openai_enabled=_parse_bool(os.getenv("OPENAI_ENABLED")),
            openai_api_key=api_key,
            openai_model=os.getenv("OPENAI_MODEL", "gpt-4.1-mini").strip() or "gpt-4.1-mini",
            allowed_origins=origins,
        )

    @property
    def can_call_openai(self) -> bool:
        return self.openai_enabled and self.openai_api_key is not None
