# Senior-review rubric — corpus idiomatic translation

Authority: `lode/language-family/CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan`
§9 (this file reproduces its six scored classes verbatim-structured), with the
process laws L-5/L-6 (plan §7) and the evidence hooks of the §8 acceptance
checklist A1–A12.

**Reviewer context (plan §7):** one fresh `senior-reviewer` spawn per artifact.
The reviewer receives the artifact, the source excerpt, the style guide, and
this rubric — **never the translator's reasoning**.

**Verdicts are per artifact.** Every verdict is returned with evidence-backed
notes (L-5); bare verdicts without evidence are invalid.

---

## 1. The six scored classes

**Fidelity and decoding strictness (user decision 2026-11-03).** Apply the family-wide rule in `STYLE-GUIDE.md` ("Family-wide decision: decoding strictness of datums and redeemers"): do not score as a fidelity defect an accepted encoding whose difference from the source lies only in data the translation does not read (disclosed in `LIMITATIONS.md`); do score as blocking any malformed encoding that makes the translation read a different value than the source for a field feeding a signature, amount, recipient or address, token, deadline or state-selection check, with a concrete context.

1. **Fidelity (blocking):** any policy-bearing literal, branch, or operator in
   the source that is missing, altered, or inverted in the translation without
   a limitations entry → `REVISE`/`REJECT`.
2. **Surface legality (blocking):** any construct not sanctioned by the locked
   fixture/authority/style guide → `REVISE`.
3. **Idiomaticity (quality):** does it read like the canonical FC00–FC07
   example for the language? Non-idiomatic but legal → `REVISE` with concrete
   rewrite suggestions.
4. **Honesty (blocking):** overstated fidelity claims, missing limitations,
   fake verification data → `REJECT` outright.
5. **License/provenance (blocking):** missing or wrong header data → `REVISE`.
6. **Parse evidence (blocking):** missing `VERIFICATION.md` data or unlogged
   failures → `REVISE`.

Evidence hooks (plan §8 — checklist items each class enforces):

| Class | Checklist hooks |
|---|---|
| 1 Fidelity | A2 (traceable policy decisions), A9 (purpose preserved) |
| 2 Surface legality | A3 (locked-surface forms only), A7 (no fabrication, no pseudo-imports, no embedded UPLC) |
| 3 Idiomaticity | A4 (naming/layout/idiom per style guide and FC00–FC07) |
| 4 Honesty | A2 (no silent simplification), A10 (`LIMITATIONS.md` exists even when explicitly "none") |
| 5 License/provenance | A1 (complete header block), A8 (license hygiene; no GPL/AGPL source without a recorded user decision) |
| 6 Parse evidence | A5 (parse run + exit code recorded at the baseline pin), A6 (see §5 below) |

## 2. Verdict rules — `ACCEPT | REVISE | REJECT`

- **`REJECT`** — mandatory for any class-4 (honesty) finding, outright and
  without a revise round. Also the outcome for a class-1 (fidelity) break the
  reviewer judges structural or unrepairable (plan §9: fidelity → `REVISE`/`REJECT`).
- **`REVISE`** — for any class-1 (repairable), class-2, class-5, or class-6
  finding; class-3 findings always come with concrete rewrite suggestions.
  `REVISE` notes state exactly what to change and cite the source line or
  sanctioned form they appeal to.
- **`ACCEPT`** — zero findings in all six classes: the artifact stands as-is.
  The controller records the verdict in `review-log.jsonl` (A12) and sets the
  coverage row (A11).

## 3. Bias control (plan §9, verbatim-structured)

The reviewer never sees the translator's self-report before forming the verdict
(bias control); the self-report is checked in step 6 by the controller
afterwards. The reviewer is always a different agent instance than the author
lane — one worker cannot accept its own work (plan I-6, L-5).

## 4. Revise-round law (plan L-5)

- A `REVISE` verdict goes back to a **new** worker lane with the review notes
  attached; the original lane is never resumed.
- Maximum **2 revise rounds** per artifact. A second failed round is terminal:
  `REJECT` **plus escalation to the user** — no third attempt.
- `REJECT` reasons are recorded verbatim in `review-log.jsonl` (L-6).

## 5. Surface-baseline caveat in review (plan A6, §2.2)

When the current route rejects an artifact that uses locked-surface forms, the
artifact may still pass as `accepted-pending-route` **only** when the senior
reviewer confirms (a) the rejected form is sanctioned by the locked fixture /
Phase 8 authority / style guide, and (b) the parse failure is reproduced and
logged in `VERIFICATION.md`. Never credit an artifact whose rejection stems from
an unsanctioned construct; never demand an artifact be weakened to satisfy a
pre-lock route.
