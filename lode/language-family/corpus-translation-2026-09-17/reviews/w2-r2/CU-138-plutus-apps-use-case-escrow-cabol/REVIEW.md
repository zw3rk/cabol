# REVIEW — CU-138-plutus-apps-use-case-escrow x cabol (W2 RE-REVIEW round 2, campaign plan L-5 final round)

**VERDICT: ACCEPT** (coverage state: **accepted-pending-route**; **a6_confirmed: true**;
**parse_clean_confirmed: false**). Round 1 (w2-r1, REVISE) carried exactly one blocking
finding, F-1 — an accuracy correction to the companion `LIMITATIONS.md` cabol
lane-uncertainties paragraph, explicitly with **no artifact change**. The revise commit
(`811403f23`, "corpus-idiomatic: W2 revise round 1 (L-5)") applies F-1 **exactly as
prescribed and nearly verbatim** (§F-1 below), the artifact bytes are unchanged as
instructed, and all six rubric classes pass on re-score. This is the final round for
this artifact (revise round 1 of ≤2 consumed); nothing remains outstanding.

Reviewer identity: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh
context, reasoning max — review provider per the user's 2026-09-24 third substitution
(CLAUDE.md). Review date 2026-09-26; campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Reviewer is not the author lane
(`w2-cu-0138-cabol`) and is a fresh instance distinct from the round-1 reviewer. No
translator self-report was requested, reconstructed, or consulted (bias control, plan
§9); the unit companions were audited as claims, never credited as proof.

Artifact reviewed (sha256 `874e3009c8684ad7ef84ce217e9a068a113f2d3e0fa845e83622054e332c7352`
— re-verified this session; matches the ask's pin and the round-1 dossier's pin;
**byte-identical to the round-1-reviewed bytes**, 347 lines):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.cabol`.

Round-1 dossier verified against: `reviews/w2-r1/CU-138-plutus-apps-use-case-escrow-cabol/REVIEW.md`
(sha256 `d2a8a5ad…6248a35`, pinned in SHA256SUMS) — read in full; its SHA256SUMS pin the
as-reviewed companion bytes (`LIMITATIONS.md` then `36237a20…`, now `1acf123b…`;
`VERIFICATION.md` then `dded3bff…`, now `e3bd8dcc…`; `SOURCE.md` unchanged
`8aa23a67…`).

---

## F-1 — round-1's sole blocking finding: CORRECTION APPLIED EXACTLY ✓

**Round-1 finding (w2-r1 REVIEW.md §4):** `LIMITATIONS.md` cabol "Lane uncertainties"
claimed the tx-valid-to boundary behavior "is taken from **CU-135's reviewed banner** and
Phase 8's validity-view rule" — false at authoring time (CU-135 is a W2 sibling whose
first senior review was the same round). **Prescribed correction:** replace "taken from
CU-135's reviewed banner" with "taken from CU-089's reviewed (w1-r2 ACCEPT) banner and
Phase 8's validity-view rule (compiler: `src/cps/transform_v3_helpers.ml:2099-2145`)".
One sentence; no artifact change.

**Verification this session:**

1. **The exact diff.** `git diff c7aa7641c..811403f23 --
   examples/…/CU-138-plutus-apps-use-case-escrow/LIMITATIONS.md` shows the cabol
   lane-uncertainties sentence changed from "…is taken from **CU-135's reviewed banner**
   and Phase 8's validity-view rule, not from harness docs." to "…is taken from
   **CU-089's reviewed (w1-r2 ACCEPT) banner and Phase 8's validity-view rule (compiler:
   `src/cps/transform_v3_helpers.ml:2099-2145`)**, not from harness docs." — the
   prescribed replacement applied **verbatim**. That is the only cabol-cell change in
   the revise commit; the same diff also adds one `adabasic` net-acceptance bullet and
   regenerates `VERIFICATION.md` (date line + cardalog diagnostic line number) — other
   lanes' round-1 findings, outside this cell. `git status` over the unit directory is
   clean (no uncommitted changes).
2. **The new citation is itself accurate (no fresh misdescription introduced).**
   - `reviews/w1-r2/CU-089-validity-range-handling-cabol/REVIEW.md` exists and carries
     "**VERDICT: ACCEPT**" at :3 — CU-089's banner is indeed reviewed (w1-r2 ACCEPT). ✓
   - CU-089's banner carries the boundary semantics: `:58-66` ("tx-valid-to" returns the
     finite bound honoring closure; PosInf upper errors the CALL) and `:148-164`
     (infinite classes materialize and reject the same way). ✓
   - The compiler grounding `src/cps/transform_v3_helpers.ml:2099-2145` documents
     exactly "closed upper u → u, open u → u−1, infinite rejects": :2099-2117 doc
     comment ("TX-VALID-TO the last POSIX millisecond it can contain (the finite upper
     bound, **−1 when the bound is STRICT, unchanged when closed**)"; "on a NegInf /
     PosInf chain-supplied range the underlying [PUnConstrData] navigation **will error
     at runtime**"), with the `bound_effective_endpoint` implementation following in
     the cited range. ✓
3. **No residual or new review-state claims.** `grep -n "reviewed\|ACCEPT"
   LIMITATIONS.md` (whole file) returns only the corrected sentence (:32). The
   remaining CU-135 citations in the cabol cell ("attested sub-forms only (… CU-135)"
   :32; "CU-135 precedent" :25; "CU-135/CU-089 … idiom" :28) are **usage attestations,
   not review-state claims** — the class round-1 explicitly swept and cleared ("None of
   these claims a review state. ✓").

Disposition: round-1's only correction is applied exactly; the applied text is
independently verified true. **F-1 closed.**

## Re-score of the six rubric classes (revised state)

The artifact is byte-identical to the bytes round-1 fully traced, so its substance was
re-verified this session by **independent spot-audit of the load-bearing claims**
(source lines, pinned helpers, compiler registry, LOCK identity, sanction anchors)
rather than a from-scratch re-derivation; everything re-checked held.

### 1. Fidelity (blocking) — PASS

- Source re-verified at the pin: `shasum -a 256` on the corpus checkout's
  `…/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Escrow.hs` →
  `90e4568558ca3669da822dabb467b2da2a15c4d6881485a87e231025282ff371`, matching
  SOURCE.md :9 and the artifact header :6. ✓
- Source lines re-read this session against the banner's mapping: `:175`
  `data Action = Redeem | Refund` (Constr 0/1 by `unstableMakeIsData` declaration
  order → artifact `WHEN CONSTR 0 ()`/`WHEN CONSTR 1 ()` :234/:237, `WHEN OTHER →
  REJECT` :240-242); `:180` `DatumType Escrow = PaymentPubKeyHash` (bare-pkh datum →
  artifact's untagged typed leaf :221-222); `:195-204` meetsTarget (PaymentPubKeyTarget
  `valuePaidTo … geq vl` → :295-302; ScriptTarget singleton `scriptOutputsAt` +
  `dataValue' == OutputDatumHash dataValue` + `vl' geq vl` → :313-327 prefix plus the
  keyed fail-closed datum-hash leg :328-329); `:206-215` validate (Redeem:
  `escrowDeadline `after` range && all meetsTarget` → :259-266; Refund:
  `(escrowDeadline - 1) `before` range && txSignedBy contributor` → :342-345);
  `:217-222` `mkTypedValidatorParam` (per-instance parameters → disclosed WS
  relocation :163-186). All accurate. ✓
- Pinned helper re-verified: `Interval.hs` sha256 `9e3da7bc…a69b35` (matches round-1
  pin); `:298-299`/`:304-305` closed `lowerBound`/`upperBound` constructors,
  `:425-426` `before h (Interval f _) = lowerBound h < f`, `:430-431`
  `after h (Interval _ t) = upperBound h > t` — the banner's fence mapping (:57-74)
  stands. ✓
- Keyed fail-closed leg's premise re-verified: the compiler probe registry
  (`src/cps/transform.ml:3568-3596`) contains the four used probes
  (`value-paid-to-pubkey` :3570, `tx-valid-to` :3572, `count-tx-outputs-at-script`
  :3575, `sum-output-value-at-script` :3582) and **no** probe returning an output's
  datum hash (only `read-*-datum-field-*` field readers) — "TARGET DATUM-HASH EQUALITY
  NOT EXPRESSIBLE" (:328-329) is keyed to a real gap, disclosed with the net-acceptance
  statement (:109-132; LIMITATIONS :23). ✓

**Findings: none.**

### 2. Surface legality (blocking) — PASS

- The parse-rejecting boundary line is **byte-identical to the locked fixture**:
  `cat -A` on artifact :190 and LOCK
  (`test/family/locked_fc01/family_vesting_claim.cabol`) :10 both yield
  `       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.$`. The style guide records the
  pre-lock route rejecting exactly this locked form at 10:36 with
  `Error: Unknown keyword '0'` (sections/cabol.md :28-32) — the rejection stems from a
  LOCK-sanctioned form, not an unsanctioned construct. ✓
- Sanction anchors re-checked: FC05 :68-85 attests `EVALUATE MATCHING … WHEN CONSTR n
  (…) … WHEN OTHER` (artifact :233-243, with the grammar-legal empty bind list
  round-1 verified in `parser.mly:1638-1646`); FC03 :54 attests a subscripted
  reference inside an IF condition (`IF TX-SIGNATORY CONTAINS SIGNATORY(WS-IDX)`),
  covering the artifact's subscripted operands (:275-300, :313-325); all four CALL
  spellings are registered builtins (§1). ✓
- Line-length census re-run this session (`awk 'length > 72'`): exactly one line
  exceeds 72 columns — :6 (len 87), the comment-only provenance sha256 line; same
  non-blocking class as round-1's census and the accepted CU-041 precedent. ✓
- Authority-set integrity: LOCK, sections/cabol.md, REVIEW-RUBRIC.md, FC03, FC05 and
  the CU-089 artifact all re-hashed this session and are **byte-identical to round-1's
  pins** — no authority moved under the revise. ✓

**Findings: none.**

### 3. Idiomaticity (quality) — PASS

Unchanged bytes; re-read in full this session. CBL-01 four divisions + `END CONTRACT
CU-138-PLUTUS-ESCROW.` (:347); CBL-03 long-form provenance/policy banner; CBL-05
ENVIRONMENT/COMPILER-TARGET (:156-158); CBL-06 verb-shaped paragraphs
(VALIDATE-ESCROW, CHECK-REDEEM, CHECK-TARGET, CHECK-PKH-TARGET, CHECK-SCRIPT-TARGET,
CHECK-REFUND); CBL-07 five distinct keyed `REJECT BECAUSE` literals with `ACCEPT` last
on the success path (:244); CBL-08/09 single tagged `01 SCRIPT-CONTEXT` with the datum
under SPENDING-INFO; CBL-16 bounded `PERFORM VARYING` over a declared count; CBL-17/18
locked signer/time verbs; CBL-26/28 gap law + net-acceptance sentence; CBL-30
unit-derived lane id and disclosed deployment placeholders. No non-idiomatic constructs
worth a rewrite suggestion.

**Findings: none.**

### 4. Honesty (blocking) — PASS

F-1 corrected exactly and the correction's new claims independently verified true
(§F-1). Provenance claims re-verified this session (source sha256 matches header and
SOURCE.md; license confirmed at the pinned checkout, §5). VERIFICATION.md was
regenerated 2026-09-26 with an honest date line ("regenerated after W2 revise round
1", :3) and the cabol mechanical state/diagnostic unchanged and accurate (§6). No
fidelity claim overstated; no limitation omitted; no verification datum fabricated.

**Findings: none.**

### 5. License / provenance (blocking) — PASS

Header (:1-12) unchanged and complete: unit-id, corpus-row CC-0138, source repo/commit
`dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, source path, verified source sha256,
license Apache-2.0 (re-verified this session: `LICENSE` at the pinned plutus-apps
checkout head reads "Apache License / Version 2.0, January 2004"), purpose spending,
base-commit `2c2700dcc…`, date 2026-09-24, lane `w2-cu-0138-cabol`, `reviewer: queued
(a senior review is pending)` — correct at authoring (CBL-30(1)); this dossier
discharges the pending review. SOURCE.md cabol row (:23-27) names the artifact path,
purpose spending, provenance re-verified; unchanged since round 1 (`8aa23a67…`). ✓

**Findings: none.**

### 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md cabol section (:16-21, regenerated 2026-09-26) records: command
`dune exec cabol -- parse <artifact>` (executed via `_build/install/default/bin/cabol`),
exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic at
`…cabol:190:36: … Syntax error` on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`.

**Reproduced by me this session** (from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.cabol
…CU-138-plutus-apps-use-case-escrow.cabol:190:36: …cabol:190:36: Syntax error
 190 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
EXIT=1
```

Exit 1; same line:column (190:36); same faulting line text; same
`Unknown keyword '0'` (the VERIFICATION.md quote truncates the `'0'` token —
substantially accurate, as round-1 also noted; the ask's expected first diagnostic
line ends at "Syntax error"). The faulting line is byte-identical to LOCK:10 (§2),
which the pre-lock route is recorded to reject at 10:36 with the same error
(sections/cabol.md :28-32, :286).

**A6 determination: confirmed.** Rubric §5 conditions both met: (a) every
locked-surface form the artifact uses is authority-sanctioned (§2 — LOCK/FC/style
guide/compiler registry; the flagged novel compositions are built from sanctioned
atoms and disclosed in the banner :134-148 and LIMITATIONS :30), and the rejection's
locus is the LOCK-verbatim boundary line; (b) the failure is reproduced above and
logged in VERIFICATION.md. The artifact therefore passes as **accepted-pending-route**;
no weakening to satisfy the pre-lock route is demanded (rubric §5).

## Checks run (this session)

- `shasum -a 256` on the artifact → `874e3009…c7352` (matches the ask's pin and
  round-1's pin). ✓
- `shasum -a 256` on the pinned corpus source Escrow.hs → `90e45685…ff371` (matches
  SOURCE.md :9 and header :6); on pinned `Interval.hs` → `9e3da7bc…a69b35` (matches
  round-1's pin). ✓
- `shasum -a 256` on SOURCE.md / LIMITATIONS.md / VERIFICATION.md (current bytes) and
  on LOCK, sections/cabol.md, REVIEW-RUBRIC.md, FC03, FC05, CU-089 artifact, the
  CU-089 w1-r2 dossier, the round-1 dossier — all recorded in SHA256SUMS; the
  authority files are byte-identical to round-1's pins. ✓
- `git diff c7aa7641c..811403f23` over the unit directory: F-1's prescribed sentence
  replacement is the only cabol-cell change; adabasic bullet + VERIFICATION.md
  regeneration are the other lanes' revises; `git status --porcelain` over the unit
  directory clean. ✓
- Parse reproduction: `_build/install/default/bin/cabol parse <artifact>` → exit 1 at
  190:36, `Unknown keyword '0'` (§6). ✓
- Read in full this session: the artifact (347 lines); the round-1 dossier;
  LIMITATIONS.md; VERIFICATION.md; SOURCE.md; REVIEW-RUBRIC.md verdict law (§2, §4,
  §5). Spot-read: Escrow.hs :175-182/:195-215/:217-222; Interval.hs
  :298-299/:304-305/:425-431; `src/cps/transform.ml:3568-3596` (probe registry);
  `src/cps/transform_v3_helpers.ml:2095-2150` (tx-valid-to semantics); LOCK :10 vs
  artifact :190 (`cat -A`, byte-identical); FC05 :68-85; FC03 :54; sections/cabol.md
  :28-32/:286; CU-089 w1-r2 dossier :3 (ACCEPT); CU-089 banner :58-66/:148-164.
- `grep -n "reviewed\|ACCEPT" LIMITATIONS.md` — only the corrected sentence (:32). ✓
- `awk 'length > 72'` census of the artifact — one line (:6, len 87, comment-only). ✓
- License: `head -3 LICENSE` at the pinned plutus-apps checkout → Apache-2.0. ✓

## What I did NOT check

- I did not run `dune build`, `make`, or any compiler build (forbidden by the review
  ask); the installed `_build/install/default/bin/cabol` binary executed and produced
  the recorded diagnostic, but its provenance inside the build tree was not re-derived.
- I did not execute compiled UPLC or probe runtime behavior (no `pluc` runs exist in
  this campaign); boundary semantics were verified from compiler-source doc comments
  and implementations, not execution.
- I did not re-derive every first-principles derivation round-1 already fully traced
  on these exact bytes (e.g., the `Ord (UpperBound a)` inclusive-endpoint chain,
  PaymentPubKeyHash/PubKeyHash newtype ToData chain); I re-verified the load-bearing
  endpoints (source lines, pinned `before`/`after`, closed-bound constructors, probe
  registry, tx-valid-to semantics) and confirmed the artifact bytes and authority
  files are unchanged.
- I did not diff or re-review the other four languages' artifacts/sections in this
  unit directory (each has its own reviewer; the revise commit's adabasic/cardalog/
  karda changes are outside this cell); UNIT-level reconciliation is controller-owned.
- I did not re-run the parse gate on LOCK or the FC set this session; their recorded
  behavior is cited from sections/cabol.md :28-32/:286.

## Verdict (restated)

**ACCEPT** — round-1's sole correction (F-1) is applied exactly and truthfully; all
six rubric classes pass on re-score. **a6_confirmed: true**;
**parse_clean_confirmed: false**. Coverage state: **accepted-pending-route** — fidelity
decision-exact on every expressible leg against the pinned source, the one genuine gap
keyed and disclosed, surface fully sanctioned, parse rejection reproduced at the
LOCK-identical boundary. This closes the artifact's review (final round per L-5).
