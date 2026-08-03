# Learning metrics tools research

**Purpose:** Compare recognized learning-metrics and assessment mechanisms that can inspire child-follow-along tasks and teacher-readable reviews—without treating Learning Lens outputs as diagnosis, screening, or clinical classification.

**Audience:** Product, design, and validation planning for Learning Lens.

**Frame:** Educators make decisions. Tools below are cited as *mechanism lineages*. A Learning Lens observation may share a measurement pattern with a clinical or psychometric instrument; that never authorizes clinical claims.

---

## Safety boundary (read first)

| Allowed in Learning Lens | Not allowed |
| --- | --- |
| Task-tied observations (“on this sequence task, exact-match declined after length 5”) | Disability labels, ADHD inference, IQ, diagnosis |
| Next-activity adaptations | Treatment plans, medical recommendations |
| Caveats + evidence links | Normative clinical cut scores presented as verdicts |
| MTSS-style “is this adaptation helping?” language | Standalone screening for special-education eligibility |

Camera, biometrics, emotion inference, and projective tests remain out of scope (see `docs/adr/0002-camera-sensing-safety-gate.md`, `docs/governance/child-safety.md`).

---

## How to read each tool card

For every tool:

1. **Mechanism** — what the child does and what is recorded.
2. **Why it works** — the measurement idea that makes scores informative.
3. **Recognized process** — the assessment / decision framework it belongs to.
4. **Child follow-along fit** — can any child do a short, instruction-light version?
5. **Teacher review fit** — what a summary can honestly say.
6. **Learning Lens mapping** — closest current or future activity, with caveats.

---

## 1. Curriculum-Based Measurement (CBM) — DIBELS, AIMSweb, easyCBM

| Field | Detail |
| --- | --- |
| **Mechanism** | Brief timed probes (often 1–5 minutes) drawn from year-end curriculum skills: oral reading fluency, nonsense word fluency, math computation, writing production. Alternate forms of equal difficulty; scores graphed over time (correct responses per minute, accuracy). |
| **Why it works** | *General outcome measurement*: a short probe correlates with broader skill growth, so frequent cheap samples can show whether instruction is changing the trajectory. Decisions use trend vs. goal line, not a one-shot snapshot (Deno, 1985; Fuchs & Deno, 1991). |
| **Recognized process** | **RTI / MTSS** universal screening + progress monitoring; **Data-Based Individualization (DBI)** for intensive support. Not a psychiatric diagnosis pathway—an instructional decision framework used in U.S. K–12 systems. |
| **Child follow-along** | Strong for reading/math when tasks are simple and timed consistently. Language load can exclude some learners unless probes are carefully chosen. |
| **Teacher review** | Ideal: “score / week, goal line, decision rule (continue / intensify / change approach).” |
| **Learning Lens mapping** | Process template for **repeated short trials + trend language**, not content. Pattern/Path/Dot should speak like CBM progress notes: evidence + caveat + adaptation check—never like a disability screen. |

**Key sources:** Deno CBM tradition; DIBELS Outcomes-Driven Model; NCII DBI guidance; Reading Rockets CBM parent explainer.

---

## 2. Evidence-Centered Design (ECD) + stealth / game-based assessment

| Field | Detail |
| --- | --- |
| **Mechanism** | Competency model (what claim?), evidence model (which observables update the claim?), task model (what situations elicit those observables). In games, action logs become evidence; Bayesian networks often accumulate belief updates invisibly (“stealth assessment,” Shute). |
| **Why it works** | Validity is designed as an *evidentiary argument*: every teacher-facing sentence can be traced to logged events. That matches privacy-safe, auditable observation cards. |
| **Recognized process** | Educational measurement / psychometric **Evidence-Centered Design** (Mislevy, Steinberg, Almond). Used in serious games and learning analytics; not a medical diagnostic system. |
| **Child follow-along** | Excellent when tasks feel like play and instructions are embodied in the UI. |
| **Teacher review** | Summaries should expose the claim–evidence–task chain (“we observed X because events Y happened under task Z”). |
| **Learning Lens mapping** | **Native fit.** Current Pattern / Path Trace / Dot Tap are ECD-style task models. Optional OpenAI summaries must only rephrase aggregates already justified by local evidence rules. |

**Key sources:** Mislevy ECD; Shute stealth assessment; constructive-alignment + ECD game frameworks.

---

## 3. Visuospatial sequence span — Corsi block-tapping (and symbol-sequence analogs)

| Field | Detail |
| --- | --- |
| **Mechanism** | Child watches a spatial (or symbolic) sequence, then reproduces it. Span length increases until errors; metrics = longest correct span, total correct, occasionally reverse-span. |
| **Why it works** | Capacity load escalates in controlled increments; performance reflects short-term / working-memory limits under that stimulus type (Corsi, 1972; later developmental norms). Forward ≈ temporary retention; backward ≈ more manipulation demand. |
| **Recognized process** | Neuropsychological / developmental **working-memory assessment** lineage; often paired with verbal Digit Span (e.g., WISC contexts). In education research it is also used as a **performance-based WM probe**, separate from diagnosis. |
| **Child follow-along** | Very high: nonverbal, culture-light, short, clear “watch then copy” rule. |
| **Teacher review** | Safe wording: “longest exact sequence reproduced on this activity,” plus trial counts and when accuracy dropped. Unsafe: “working-memory disorder,” “ADHD.” |
| **Learning Lens mapping** | **Pattern Pathfinder** is the product’s sequence-span observational analog. Treat clinical Corsi/WISC uses as scientific cousins—not score equivalence. |

---

## 4. Visual–motor path / form integration — Beery VMI (and path-following analogs)

| Field | Detail |
| --- | --- |
| **Mechanism** | Copy geometric forms of rising complexity (core VMI); optional visual-perception and motor-coordination supplements (including constrained path drawing). ~10–15 minutes; age norms in clinical editions. |
| **Why it works** | Separates (when supplements used) perception vs. motor vs. integrated planning—so “couldn’t copy” is not treated as a single cause. Developmental sequencing mirrors milestone growth of visual–motor skill. |
| **Recognized process** | Standardized **visual-motor integration screening / assessment** used by psychologists, OTs, and education specialists; developmental pediatrics adjacent—not an ADHD or IQ diagnosis. |
| **Child follow-along** | High for “follow / copy this path” games if scoring stays transparent and accessibility caveats are loud. |
| **Teacher review** | “Completed path; deviation amount; speed; retries”—never “fine-motor disorder” or VMI standard score claims without a qualified examiner and licensed instrument. |
| **Learning Lens mapping** | **Path Trace** is an observational path-following cousin. Do not export Beery standard scores or clinical cutoffs from on-device geometry. |

---

## 5. Continuous performance / rapid target response — CPT lineage (e.g., T.O.V.A.)

| Field | Detail |
| --- | --- |
| **Mechanism** | Rapid stream of targets/nontargets; child responds only to targets. Metrics: omissions, commissions, mean response time, response-time variability. Clinical CPTs use long protocols and normative / clinical comparison samples. |
| **Why it works** | Sustained demand reveals consistency under time pressure; error types distinguish miss (omission) vs. false alarm (commission) patterns in that task. |
| **Recognized process** | Clinical **continuous performance testing** as *one component* of attention evaluation (Rosvold et al. CPT tradition; commercial CPTs such as T.O.V.A.). Vendors and manuals state results require qualified professionals and are **not standalone diagnoses**. |
| **Child follow-along** | Short playful tap games yes; full clinical CPTs no (length, medical framing, normative ADHD comparison). |
| **Teacher review** | Only task-local: hit rate, response-time bands, motor-access caveats. Never ACS/ADHD similarity scores or “attention deficit” language. |
| **Learning Lens mapping** | **Dot Tap** may share *response-timing observables* with CPT mechanisms. Product policy must keep Dot Tap strictly observational and non-clinical. |

---

## 6. Dynamic assessment (Vygotsky ZPD / Feuerstein mediation)

| Field | Detail |
| --- | --- |
| **Mechanism** | Test → mediate (hints, models, graduated prompts) → retest. The critical metric is *responsiveness to assistance*, not only independent score. |
| **Why it works** | Independent performance underestimates emerging skill. Change after mediation estimates learning potential and what support actually helped (zone of proximal development). |
| **Recognized process** | **Dynamic assessment / mediated learning** tradition (Vygotsky; Feuerstein LPAD; classroom DA). Educational–psychological; used in special-needs and language contexts, distinct from DSM diagnosis. |
| **Child follow-along** | High if the app itself offers graded scaffolds (“show again,” simplify length, slow pace) and logs which scaffold unlocked success. |
| **Teacher review** | Strong for Learning Lens adaptations: “with shorter sequences / slower pace / visual preview, accuracy improved.” |
| **Learning Lens mapping** | Perfect conceptual home for **next-activity adaptations**. Prefer “what help changed performance” over static trait labels. |

---

## 7. Classroom rating / situational observation tools

Examples: Working Memory Rating Scale (Alloway et al.); STOP Situational Awareness Observation Tool (Jacobsen & Ward); SEFF-style EF questionnaires (observation, not normed IQ).

| Field | Detail |
| --- | --- |
| **Mechanism** | Adult rates observable classroom behaviors across contexts; may be checklist or rubric rather than child task. |
| **Why it works** | Captures situational factors (space, time, objects, people; distraction; initiation) that a 10-minute game cannot. Complements performance probes. |
| **Recognized process** | Behavioral / ecological observation; sometimes RTI problem-solving; sometimes SLP/OT classroom consultation. Usually **not** norm-referenced diagnosis. |
| **Child follow-along** | Indirect—the child is observed during ordinary work, not taking a special test. |
| **Teacher review** | Useful as *human overlay* on game metrics: “also saw late pack-up / missed transitions.” |
| **Learning Lens mapping** | Optional future: teacher checklist *beside* session cards. Keep separate from automated clinical scoring. |

---

## Crosswalk: Learning Lens activities ↔ lineages

| Learning Lens activity | Closest mechanism lineages | Teacher-safe claim shape |
| --- | --- | --- |
| Pattern Pathfinder | Corsi / sequence span + ECD evidence rules | Exact-match and position accuracy by sequence length; when span failed |
| Path Trace | Visual–motor path-following (VMI-adjacent) + ECD | Completion, deviation, timing under seeded path geometry |
| Dot Tap | Rapid target response (CPT-*like* observables only) + ECD | Hit rate and RT bands on this task; motor-access caveats |
| Session structure | CBM progress monitoring habits + DA mediation | Short repeatable probes; adaptation → re-check |
| Educator summary | ECD claim–evidence narrative; MTSS language | Observations, caveats, up to three low-risk adaptations |

---

## What works in a teacher review or summary

A review any educator can follow should, for each domain:

1. **State the task** in child language (“copy the growing pattern”).
2. **Show 1–3 observables** tied to events (accuracy by length, deviation, hit rate).
3. **Attach a caveat** (trial count, motor access, language, fatigue).
4. **Offer an adaptation** framed as a hypothesis to try next (dynamic assessment / DBI).
5. **Refuse clinical closure** (no disability name, no medical certainty, no emotion inference).

This matches CBM’s “is instruction working?” posture and ECD’s “show your evidence,” while rejecting CPT/clinical instrument misuse.

---

## Recommended product stances

1. **Borrow mechanisms, not clinical products.** Implement short child games inspired by span, path, and timing paradigms; do not rebrand T.O.V.A., Beery, or WISC.
2. **Write summaries like MTSS notes**, not psych reports.
3. **Prefer dynamic-assessment adaptation loops** over one-shot ranking against peers unless a future study explicitly validates fair local norms (still non-diagnostic).
4. **Keep ECD auditability** as the backbone so every sentence traces to on-device events.
5. **Validate educator interpretation** (see `docs/research/validation-plan.md`): ≥95% distinguish observation from diagnosis.

---

## Primary references (starting set)

- Deno, S. L. (1985). Curriculum-based measurement. (CBM foundation.)
- Fuchs, L. S., & Deno, S. L. (1991). General outcome measurement.
- DIBELS / University of Oregon Outcomes-Driven Model manuals (RTI literacy progress monitoring).
- Mislevy, R. J., Steinberg, L. S., & Almond, R. G. Evidence-Centered Design.
- Shute, V. Stealth assessment / game-based assessment validity.
- Corsi, P. M. (1972). Block-tapping spatial span.
- Beery VMI technical literature (visual–motor integration).
- Rosvold et al. CPT; T.O.V.A. professional manuals (clinical CPT—**not** product paradigm).
- Vygotsky ZPD; Feuerstein dynamic assessment / mediated learning.
- Alloway et al. Working Memory Rating Scale (classroom observation).

---

## Related in-repo docs

- `docs/bmad/planning-artifacts/product-brief.md`
- `docs/bmad/planning-artifacts/prd.md`
- `docs/research/validation-plan.md`
- `docs/governance/child-safety.md`
- `docs/adr/0002-camera-sensing-safety-gate.md`
