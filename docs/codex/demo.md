# Demo & distribution

## Challenge requirement

BUILD FOR GOOD asks for a **demo link or video** in the submission thread, in addition to the public GitHub repo.

## TestFlight open invitation

| Field | Value |
| --- | --- |
| Bundle ID (iOS) | `com.moegon.LearningLens` |
| App Store Connect app | Learning Lens (`6797631334`) |
| Marketing version | `1.0` |
| Latest uploaded build | `7` target in `project.yml` (Metal pack + on-device educator summary polish). Prior: `6` VALID internal; `2` `IN_BETA_TESTING` externally. |
| Public TestFlight URL | https://testflight.apple.com/join/e3Q3mtsz |
| Device deep link | `itms-beta://testflight.apple.com/join/e3Q3mtsz` |
| Beta group | Open Testers (`publicLinkEnabled=true`, limit 10 000) |
| External join status | Blocked until Apple approves Beta App Review — page may show “not accepting new testers” until then |

### Why the GitHub link may look broken

The invite URL is correct. Apple’s web interstitial often shows **“This beta isn’t accepting any new testers right now”** when:

1. **External Beta App Review** has not approved a build yet (only one build per version train can be in review; an older build waiting for review can block a newer one), or
2. The link is opened on a **desktop** browser from GitHub instead of on a device with TestFlight installed.

**Reliable join path**

1. Install TestFlight on iPhone/iPad: https://apps.apple.com/app/testflight/id899247664  
2. On that device, open https://testflight.apple.com/join/e3Q3mtsz (or the `itms-beta://` deep link).  
3. Tap Accept → Install.

Internal team members can install from App Store Connect without waiting for external review.

### Local release

```sh
# Credentials as env vars (or untracked .env). Never commit keys.
export APP_STORE_CONNECT_KEY_ID=…
export APP_STORE_CONNECT_ISSUER_ID=…
export APP_STORE_CONNECT_API_KEY_PATH="$HOME/.appstoreconnect/private_keys/AuthKey_${APP_STORE_CONNECT_KEY_ID}.p8"
SKIP_TESTS=1 ./scripts/release_testflight.sh
```

Bump `CURRENT_PROJECT_VERSION` under `LearningLensiOS` in `project.yml` before each upload. Archive uses `/tmp` to avoid File Provider xattrs that break codesign.

After upload processing (`VALID`):

1. Assign the build to **Open Testers** if needed.
2. Set **What to Test** (`betaBuildLocalizations.whatsNew`).
3. Submit **Beta App Review** when no other build in the `1.0` train is already waiting for review.
4. Confirm the join page accepts new testers once external state is `IN_BETA_TESTING`.

## Fallback demo

```sh
make bootstrap
make test
open LearningLens.xcworkspace
```

Use scheme `LearningLensiOS` or `LearningLensMac`.

## Privacy note for demos

Do not include learner names, photos, classroom identifiers, or API keys in recordings or shared builds.
