# Learning metrics tools research

**Purpose:** Catalog observation-linked game mechanisms for Learning Lens—including the Metal 3D catalog—without treating outputs as diagnosis or clinical screening.

**Frame:** Educators decide. Software provides bounded task observations and low-risk adaptations.

---

## Safety boundary

| Allowed | Not allowed |
| --- | --- |
| Task-tied observations with evidence + caveats | Disability / ADHD / IQ / emotion labels |
| Unscored practice games | Clinical cut scores as verdicts |
| MTSS-style adaptation language | Eligibility / placement recommendations |

---

## Metal 3D game catalog (shipped)

| Game | Mechanic | Domain(s) | Lineage (inspiration only) |
| --- | --- | --- | --- |
| **Prism Memory** | 3D prisms light in order; learner taps recall | Visual working memory, Sequencing | Corsi / sequence span |
| **Ribbon Run** | Trace glowing 3D ribbon on a ground plane | Path following | Path-tracking / VMI-adjacent |
| **Orbit Tap** | Tap spawned 3D orbs | Tap-target timing | CPT-like timing observables only |
| **Rule Shift Sort** | Sort tokens by color, then announced shape switch | Rule shifting | DCCS (explicit rules)—not WCST diagnosis |
| **Beat Bridges** | Tap stepping stones near due beats | Rhythm sequencing | Rhythm / temporal sequencing probes |

**Session pack:** `SessionPackBuilder` shuffles **all 5** Metal games per offline session. All five also remain available as practice from observation cards.

---

## Classic metric lineages (still guide scoring)

1. **CBM / RTI-MTSS** — short repeated probes, trend language for adaptations.
2. **Evidence-Centered Design** — claim ↔ evidence ↔ task; Metal emits `GameEvent`s, Core scores.
3. **Corsi span** — Prism Memory.
4. **Path following** — Ribbon Run.
5. **Continuous performance observables** — Orbit Tap hit/latency only.
6. **Dynamic assessment** — practice recipes mediate difficulty without rescored profiles.
7. **DCCS-style rule shift** — Rule Shift Sort (explicit announced switch).
8. **Rhythm sequencing** — Beat Bridges on-beat + order match.

---

## Teacher summary shape

1. Name the Metal task in child language.
2. One–three observables tied to Core evidence.
3. Caveat (trials, motor, device).
4. Adaptation / practice CTA.
5. Refuse clinical closure.

**Status (on-device):** Implemented in `LearningProfile` + `ProfileView` — Metal game names, child-language labels, deterministic `sessionHeadline`, labeled evidence/caveat, and practice CTAs. Canonical Core observation cards remain authoritative. Optional FR9 LLM narrative overlay (`EducatorNarrativeOverlay`: headline + next steps only) is typed in Core but **not wired** in the Apple client yet.

## Related

- Package: `apple/Packages/LearningLensMetal`
- Core domains: `LearningDomain` in `LearningProfile.swift`
- Practice: `PracticeRecipeBuilder`
