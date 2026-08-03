#!/usr/bin/env bash
# Archive, export, and upload Learning Lens (iOS) to TestFlight.
# Credentials via repo-root .env or environment (never commit .env / .p8).
#
# Required:
#   APP_STORE_CONNECT_KEY_ID
#   APP_STORE_CONNECT_ISSUER_ID
#   APP_STORE_CONNECT_API_KEY_PATH
# Optional:
#   DEVELOPMENT_TEAM (default 8Y5HBG797N)
#   SKIP_TESTS=1
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "error: release_testflight.sh must run on macOS with Xcode." >&2
  exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$ROOT/LearningLens.xcodeproj"
WORKSPACE="$ROOT/LearningLens.xcworkspace"
SCHEME="LearningLensiOS"
BUNDLE_ID="com.moegon.LearningLens"

# Prefer /tmp — Docs/iCloud File Provider xattrs break codesign.
TMP_ROOT="${TMPDIR:-/tmp}/learninglens-tf-$$"
DERIVED="$TMP_ROOT/DerivedData"
ARCHIVE_PATH="$TMP_ROOT/LearningLens.xcarchive"
EXPORT_DIR="$TMP_ROOT/export"
EXPORT_PLIST="$TMP_ROOT/ExportOptions.plist"
LOG_DIR="$TMP_ROOT/logs"
mkdir -p "$EXPORT_DIR" "$LOG_DIR"

export COPYFILE_DISABLE=1
export COPY_EXTENDED_ATTRIBUTES_DISABLE=1

if [[ -f "$ROOT/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "$ROOT/.env"
  set +a
fi

: "${APP_STORE_CONNECT_KEY_ID:?Missing APP_STORE_CONNECT_KEY_ID}"
: "${APP_STORE_CONNECT_ISSUER_ID:?Missing APP_STORE_CONNECT_ISSUER_ID}"
: "${APP_STORE_CONNECT_API_KEY_PATH:?Missing APP_STORE_CONNECT_API_KEY_PATH}"

KEY_PATH="$APP_STORE_CONNECT_API_KEY_PATH"
if [[ "$KEY_PATH" != /* ]]; then
  KEY_PATH="$ROOT/$KEY_PATH"
fi
[[ -f "$KEY_PATH" ]] || { echo "error: API key not found at $KEY_PATH" >&2; exit 1; }

DEVELOPMENT_TEAM="${DEVELOPMENT_TEAM:-${IOS_DEVELOPMENT_TEAM:-8Y5HBG797N}}"

cd "$ROOT"
find apple -name '._*' -delete 2>/dev/null || true
xattr -cr apple/Resources 2>/dev/null || true
make xcodegen

read -r MARKETING_VERSION BUILD_NUMBER < <(python3 - <<'PY'
from pathlib import Path
text = Path("project.yml").read_text().splitlines()
in_ios = False
marketing, build = "1.0", "1"
for line in text:
    if line.strip().startswith("LearningLensiOS:"):
        in_ios = True
        continue
    if in_ios and line.startswith("  LearningLensMac:"):
        break
    if in_ios and "MARKETING_VERSION:" in line:
        marketing = line.split(":", 1)[1].strip().strip('"')
    if in_ios and "CURRENT_PROJECT_VERSION:" in line:
        build = line.split(":", 1)[1].strip().strip('"')
print(marketing, build)
PY
)
echo "==> Releasing Learning Lens ${MARKETING_VERSION} (${BUILD_NUMBER}) to TestFlight"
echo "    work dir: $TMP_ROOT"

if [[ "${SKIP_TESTS:-0}" != "1" ]]; then
  echo "==> Unit tests"
  make test
fi

echo "==> Archive"
if [[ -d "$WORKSPACE" ]]; then
  XCODE_ROOT=(-workspace "$WORKSPACE")
else
  XCODE_ROOT=(-project "$PROJECT")
fi

xcodebuild \
  "${XCODE_ROOT[@]}" \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE_PATH" \
  -derivedDataPath "$DERIVED" \
  -allowProvisioningUpdates \
  -authenticationKeyPath "$KEY_PATH" \
  -authenticationKeyID "$APP_STORE_CONNECT_KEY_ID" \
  -authenticationKeyIssuerID "$APP_STORE_CONNECT_ISSUER_ID" \
  DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" \
  PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
  PRODUCT_NAME=LearningLens \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  MARKETING_VERSION="$MARKETING_VERSION" \
  CODE_SIGN_STYLE=Automatic \
  archive | tee "$LOG_DIR/archive.log"

ARCHIVED_BUILD="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$ARCHIVE_PATH/Products/Applications/LearningLens.app/Info.plist")"
echo "==> Archived CFBundleVersion=$ARCHIVED_BUILD"

cat > "$EXPORT_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>${DEVELOPMENT_TEAM}</string>
  <key>uploadSymbols</key><true/>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
EOF

echo "==> Export + upload IPA"
xcodebuild \
  -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportPath "$EXPORT_DIR" \
  -exportOptionsPlist "$EXPORT_PLIST" \
  -allowProvisioningUpdates \
  -authenticationKeyPath "$KEY_PATH" \
  -authenticationKeyID "$APP_STORE_CONNECT_KEY_ID" \
  -authenticationKeyIssuerID "$APP_STORE_CONNECT_ISSUER_ID" \
  | tee "$LOG_DIR/export.log"

echo "✅ Uploaded Learning Lens ${MARKETING_VERSION} (${BUILD_NUMBER})."
echo "   Public invite: https://testflight.apple.com/join/e3Q3mtsz"
echo "   Check App Store Connect → TestFlight for processing."
