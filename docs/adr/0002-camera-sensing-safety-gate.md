# ADR-0002: Camera sensing safety gate

- Status: Accepted — implementation prohibited pending gate approval
- Date: 2026-08-03
- Owners: Product, privacy, clinical/educational research, engineering

## Context

Front-camera measurements could potentially add coarse signals such as whether a participant is oriented toward the activity or whether tracking quality was lost. The same technology can easily become emotion recognition, biometric profiling, or covert surveillance, especially when used with children. Such inferences are not validated learning measures.

Apple's ARKit face-tracking configuration uses the front camera, exposes facial position/topology/expression information, and requires runtime capability checks. Apple explicitly treats this as personal facial information. Front TrueDepth can provide depth in face-based experiences. Rear-camera scene depth/LiDAR measures the environment in front of the rear camera, so it is physically and technically unsuitable for a child looking at the screen.

References:

- [ARFaceTrackingConfiguration](https://developer.apple.com/documentation/arkit/arfacetrackingconfiguration/)
- [Verifying device support and permission](https://developer.apple.com/documentation/arkit/verifying-device-support-and-user-permission)
- [ARFrame captured depth data](https://developer.apple.com/documentation/arkit/arframe/captureddepthdata)

## Decision

Camera sensing is excluded from the first validated MVP. The current app must not request camera permission or contain a capture path.

A future research build may evaluate the front RGB camera only, on-device, for coarse and directly observable session-quality signals. It must not identify emotion, attention disorders, diagnosis, identity, personality, deception, or protected traits. Raw frames must remain ephemeral in memory and must never be written, logged, backed up, transmitted, or supplied to an external model.

TrueDepth/ARKit face tracking is documented but not selected. It is hardware-dependent, can expose detailed face geometry and expression coefficients, and is more biometric than the proposed coarse signal requires. If research later demonstrates that RGB is inadequate, adopting TrueDepth requires a new ADR and privacy review. Rear LiDAR is rejected for front-facing eye or gaze measurement.

## Required gate before any camera code

All items require recorded approval:

1. An independent child-development or learning-science expert defines a narrow, testable construct and confirms it is not diagnostic.
2. A privacy impact assessment and threat model cover consent, bystanders, misuse, retention, accessibility, demographic performance, and deletion.
3. Guardian consent and age-appropriate child assent are separate, revocable, and not coerced; refusal does not reduce app functionality.
4. A research protocol specifies representative validation, false-positive analysis, fairness thresholds, and stopping rules.
5. Product copy is reviewed to remove emotion, diagnosis, and certainty claims.
6. Engineering proves on-device-only processing, zero raw-media persistence, zero camera telemetry, and no network path from the camera module.
7. App-store privacy disclosures and camera-purpose copy are approved.
8. The feature remains remotely and locally kill-switchable, off by default, and unavailable in general release until the research review closes.

## Enforced current state

- `CameraAssessmentPolicy.isIncludedInValidatedMVP == false`
- `CameraAssessmentPolicy.defaultState == .disabled`
- `CameraAssessmentPolicy.rawMediaHandling == .forbidden`
- The iOS/macOS application plists omit `NSCameraUsageDescription`.
- CI tests assert these invariants.

## Rejected alternatives

- Emotion recognition: construct is ambiguous, high-risk, and outside product purpose.
- Diagnostic classification from face or gaze: clinically unsupported and prohibited by product scope.
- Uploading video for cloud analysis: violates data minimization and raw-media prohibition.
- Rear LiDAR for eye tracking: rear-facing sensor geometry does not observe the front-facing user.
