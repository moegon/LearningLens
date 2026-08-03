from __future__ import annotations

from pathlib import Path

from app.config import Settings
from app.main import create_app


def test_openapi_contract_has_no_raw_media_or_direct_identifier_properties() -> None:
    app = create_app(
        Settings(
            openai_enabled=False,
            openai_api_key=None,
            openai_model="gpt-4.1-mini",
            allowed_origins=(),
        )
    )
    serialized = str(app.openapi()).lower()

    for prohibited in ("child_name", "email", "birth_date", "raw_video", "image_data", "audio"):
        assert prohibited not in serialized


def test_apple_plists_do_not_request_camera_permission() -> None:
    repository_root = Path(__file__).resolve().parents[2]
    plist_text = "\n".join(
        (repository_root / path).read_text()
        for path in ("apple/Resources/iOS-Info.plist", "apple/Resources/macOS-Info.plist")
    )

    assert "NSCameraUsageDescription" not in plist_text
