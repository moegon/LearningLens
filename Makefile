.PHONY: bootstrap xcodegen swift-test backend-sync backend-test backend-run test

bootstrap: xcodegen backend-sync

xcodegen:
	xcodegen generate --spec project.yml

swift-test:
	swift test --package-path apple/Packages/LearningLensCore
	swift test --package-path apple/Packages/LearningLensMetal

backend-sync:
	cd backend && uv sync --all-groups

backend-test:
	cd backend && uv run pytest

backend-run:
	cd backend && uv run uvicorn app.main:app --reload

test: swift-test backend-test
