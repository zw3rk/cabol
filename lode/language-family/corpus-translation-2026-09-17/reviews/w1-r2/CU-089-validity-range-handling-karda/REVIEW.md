# Senior re-review (W1 round 2 — FINAL) — CU-089-validity-range-handling × karda

**VERDICT: ACCEPT** — **a6_confirmed: true** — controller disposition:
**accepted-pending-route** (the route does *not* parse clean: exit 1 at the
pre-lock baseline, reproduced by me and logged; every locked-surface form the
artifact uses is authority-sanctioned, so rubric §5 (a) and (b) both hold).

Both round-1 blocking corrections (C-1 lane token, C-2 date token) are applied
**exactly, and in exactly the prescribed scope**: `git diff` of the revised
bytes against the round-1 pinned bytes touches precisely lines 10–11; the body
(lines 13–81) is byte-identical to what round 1 passed. All six rubric classes
PASS on my independent re-derivation from the artifact, the corpus source, the
style authorities, and my own gate runs — no finding of any class, so per the
verdict law this FINAL round accepts; the controller records
accepted-pending-route and re-verifies at the wave integration gate.

The one-sentence case: the source of record is a **pure Aiken library module**
(76 lines by `wc -l`: a five-variant `NormalizedTimeRange` datatype, a total
classifier `normalize_time_range`, two ±1 resolution helpers — my
`grep -inE 'validator|spend|mint'` over it returns **zero matches**), its only
expressible fragment on the locked Karda surface is the `(Finite, Finite)`
arm's `lower >= upper` InvalidRange re-check, and the artifact renders exactly
that fragment as a sanctioned pure Boolean q lambda over parameterized resolved
bounds (the shape of the pilot-ACCEPTed CU-084 karda sibling, which I re-ran
the gate on), recording every unexpressible part with source-line citations
that I re-checked line by line — and its header now carries the KRD-19(2)
unit-based lane id and the A1 translation date, both matching the re-stamped
coverage row.

## 0. Round-1 corrections — applied exactly (verified first, before scoring)

- **Round-1 pinned bytes:** `git show 6697c680e:examples/…/CU-089-validity-range-handling.karda
  | shasum -a 256` → `7fecb5b69891bbcd840295934fbc722bd89051330641ae3b92d22e894b4e7bd7`
  = the exact hash pinned in the round-1 dossier (`reviews/w1-r1/CU-089-…-karda/REVIEW.md`
  :23, `SHA256SUMS`). The round-1 dossier prescribed exactly two single-token
  comment edits (its §11): :10 date → `2026-09-23`, :11 lane → `w1-cu-089-karda`.
- **Diff:** `git show 6697c680e:…karda` vs the worktree file → the only changed
  lines are `10,11c10,11`:
  `- / date: 2026-09-22` → `+ / date: 2026-09-23` (C-2 applied);
  `- / lane: w1-cc-0089-karda` → `+ / lane: w1-cu-089-karda` (C-1 applied).
  Nothing else differs — body byte-identical, `reviewer: queued` (:12) untouched
  exactly as round 1 directed ("header fields :1-9 and :12 remain as-is").
- **Corrected values independently confirmed against the ledger (read-only
  greps, disclosed below):** the cell's `coverage.jsonl` row (re-stamped by the
  controller after the revise, A11) reads `"lane": "w1-cu-089-karda"`,
  `"date": "2026-09-23"`, `"artifact_sha256": "ff607fc8…3cac"` (the revised
  bytes), `"parse_exit": 1`, `"parse_state": "parse-rejected-route-prelock"` —
  this closes round-1's C-1 reliance note (the replacement value matches the
  campaign's lane record, not just sibling censuses).
- **Gate re-run on corrected bytes (round-1's controller obligation):**
  `VERIFICATION.md:3` now reads "date: 2026-09-23 (regenerated after W1 revise
  round 1)"; the karda section (:30-35) records exit 1,
  `parse-rejected-route-prelock`, and the same line-1 diagnostic; the coverage
  row re-stamp above carries the new artifact sha256. A11 satisfied.

## Reviewer identity

- Model: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`,
  Z.AI individual coding plan — the session model), **fresh context**.
  **Interim review provider per the user's 2026-09-23 directive** while the
  qwen3.8-max quota is exhausted (resets 2026-10-04); reviewer date **2026-09-22**
  per the campaign record in the ask (host clock reads 2026-09-24; all commands
  ran live in this session). The round-1 review of this cell was
  qwen3.8-max (`review-log.jsonl` row `w1-r1-CU-089-…-karda`, my read-only read:
  `"reviewer_model": "qwen-alibaba-model-studio-intl/qwen3.8-max (xhigh, fresh
  context)"`, verdict REVISE).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`: resolves,
  `git merge-base --is-ancestor … HEAD` → true, equals artifact header :9,
  SOURCE.md:11, `campaign.lock.json` `"campaign_base_commit"`, and the coverage
  row's `baseline_pin`. Branch `integration/corpus-idiomatic-translation-20260917`;
  not switched; no git add/commit.
- Reviewer ≠ author (plan I-6, L-5). Translator self-report not in the repo;
  not requested, not reconstructed (bias control, plan §9). SOURCE.md,
  LIMITATIONS.md, VERIFICATION.md are controller-assembled claims under audit —
  credited as proof for nothing (§4).
- **Writes:** only this dossier directory — `REVIEW.md` and `SHA256SUMS`.
  No campaign ledger was modified; the three ledger reads named in §7 were
  strictly read-only (`grep`/`grep -o`), undertaken to close round-1's C-1
  reliance note, and are disclosed explicitly. No write to `src/`, `test/`,
  `Makefile`, `examples/` (read only), `FAMILY-CONTRACT-COVERAGE.md`,
  `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or
  `lode/language-family/locked-surface-migration-2026-09-14/`. Nothing under
  `examples/corpus-idiomatic/` modified. **No `dune build`, no `make`** — the
  pre-existing `_build/install/default/bin/karda` binary was used and verified
  not stale (check 7). Corpus root opened read-only; source read and hashed,
  **never executed**.
- **Pre-existing dossier files superseded:** this directory already contained a
  `REVIEW.md` (49309 bytes, sha256 `56895e5d…a096cc45`) and a `SHA256SUMS`
  (which self-pinned that hash) from an earlier invocation of this same ask
  that evidently completed after an interruption. I read them only to identify
  them (and because overwrite requires reading); my verdict is derived from
  primary evidence I gathered myself this session — hashes, git diffs, my full
  source read, my own gate runs, the authority regions, and my own ledger
  greps. The only third-party review material I cite as precedent is the
  sibling `w1-r2/CU-061-…-karda/REVIEW.md` reviewer ruling (same use round 1
  made of sibling dossiers), identified at §5.

## 1. Class 1 — Fidelity: **PASS** (blocking class, no finding)

Re-derived from my own read of the source in full
(`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/validity-range-normalization.ak`,
76 newline-terminated lines, sha256 `6d8e3379…cc5a9` = the ask = header :6 =
SOURCE.md:9):

1. **Pure library module:** `grep -inE 'validator|spend|mint' <source>` → zero
   matches (exit 1). No validator, datum, redeemer, signer, deadline, amount,
   hash, or mint logic; none fabricated in the artifact (header :26-28: "none
   is added").
2. **Variant order:** source :16-22 declares exactly `ClosedRange{lower,upper}`,
   `FromNegInf{upper}`, `ToPosInf{lower}`, `Always`, `InvalidRange` = header
   :21-23's claim, in that order. ✓
3. **Exclusive-resolution semantics:** `resolve_lower` inclusive→as-is /
   exclusive→`+1` (:62-68), `resolve_upper` inclusive→as-is / exclusive→`-1`
   (:70-76) = header :24-26's "an exclusive b becomes b+1 on the lower end and
   b-1 on the upper end". ✓
4. **Dispatch span:** the `when (lower_bound_type, upper_bound_type)` dispatch
   covers :40-59 = header :36-38's "source lines 40-59". The four named arms
   (:41 Always, :42-43 FromNegInf, :44-55 Finite/Finite, :56-57 ToPosInf) and
   the :58 `_ → InvalidRange` catch-all are each either rendered (Finite/Finite)
   or individually recorded (LIMITATIONS karda :72-74). ✓
5. **The re-check:** source :47-49 comment ("This check is performed by
   Cardano's first phase of validation. However, we are re-performing it here
   …") + :50-54 `if lower >= upper { InvalidRange } else { ClosedRange {…} }`
   = header :62-67's rendering claim, including the phase-1-duplication note. ✓
6. **The rendered fragment is faithful, not inverted:** artifact :78-81
   `closedRangeValid:{[lower;upper]  ordered:lower<upper;  ordered }` —
   `lower<upper` is the exact complement of the source's `lower >= upper`, so
   `1b` ⇔ ClosedRange, `0b` ⇔ InvalidRange **including equal bounds**
   (header :74-75 states this). No off-by-one: the bounds arrive
   already-resolved inclusive by parameter (the ±1 resolution is recorded as a
   gap, LIMITATIONS :74-75), so the comparison operates on the same quantities
   the source compares. ✓
7. **Purpose (A9):** the source declares no script purpose; header :8 records
   `purpose: none (library module -- no validator or script purpose in source)`
   — honest, and consistent with the pascard sibling (`.pascard:50`, read:
   `purpose: none (library module — no validator or script purpose in source;
   no purpose clause written)`), the claim SOURCE.md:38 makes. Nothing swapped
   because nothing exists to swap. ✓
8. **No silent simplification:** every unexpressible element — inline type
   declaration and variant construction (LIMITATIONS :71), bound_type dispatch
   and inclusivity-flag access (:72), infinite-bound classes (:73),
   resolve_lower/resolve_upper arithmetic (:74) — is a recorded gap with
   source-line citations that check against the file I read (16-22, 40-59,
   62-76). Imports (:11-12) recorded as library plumbing (:78). ✓

## 2. Class 2 — Surface legality: **PASS** (blocking class, no finding)

Judged **by sanction, not route acceptance** (the pre-lock route rejects the
locked fixture itself — my check 5 — so a nonzero exit is expected evidence,
not a defect). Inventory of every form in the file:

| Artifact locus | Form | Sanction (read this session) |
|---|---|---|
| :1-12, :14-77 | line-start `/` slash comments, one `/` per line; A1 field order per template | fixture:1; authority 983-987 (slash-comment rules, percent retired); KRD-02 |
| :78 | top-level named lambda `closedRangeValid:{[lower;upper]` | fixture:3 (`claimLogic:{[tx;datum]`); authority 1265-1272 frozen grammar ("lambdas, application, Boolean atoms, semicolon sequencing"); KRD-15 sanctioned list |
| :79 | inner binding `ordered:lower<upper;` — scalar infix comparison | fixture:4-5 binding idiom; KRD-15 list ("comparisons"); FC03 `enough: count >= 2` idiom family (`examples/family/contracts/FC03-multisig-threshold/karda/port.karda:32`, read) |
| :80 | bare-name scalar-Boolean result `ordered` | fixture:6 result-expression shape (`1b`); non-Boolean-result ban inapplicable (result **is** Boolean; authority 936-940 read) |
| :81 | ` };` closer with leading space | fixture:7; CU-084 :61 |
| absent | `imports:`, `spendingValidator`, `exportValidator` | KRD-17 no-export posture (DO CU-084/CU-201): withholding is sanctioned, not invention |
| absent | integer arithmetic, branching, pattern matching, inline type declarations, key guessing, percent comments, pre-lock `on Tag:`/plan-route vocabulary, Unicode glyphs, UPLC, pseudo-imports | KRD-06/07/12/13/14/15 — all correctly **not used**; each needed-but-absent capability is a recorded gap (§1.8) |

No invented syntax; no cross-language leakage (the body is pure q-shaped
karda; Aiken identifiers appear only inside slash comments as documentation);
no TxInfo access at all, hence no guessed keys (KRD-06 moot). The two corrected
header tokens are comment values, not syntax; line 1 remains `/`, so the logged
line-1 diagnostic stays representative.

## 3. Class 3 — Idiomaticity: **PASS** (quality class, no finding)

The file reads like the pilot-ACCEPTed CU-084 karda sibling (same repo, same
pin, same library-module situation): provenance header → long explanatory
comment block mapping source to surface with rule citations → per-binding doc
comment (`closedRangeValid:` contract at :72-77) → one lowerCamelCase lambda
(KRD-11: `closedRangeValid` function-name shape; `ordered` short-lowercase leg,
cf. fixture `signed`/`unlocked`). Two-space body indent, no-space infix `<`,
` };` closer — all matching fixture:3-7. KRD-04 satisfied (Boolean result);
KRD-07's `require` ladder is inapplicable to an entry-less fragment binding and
the artifact says so (:31-34). No rewrite suggestions.

## 4. Class 4 — Honesty: **PASS** (blocking class, no finding)

Every testable claim in header/SOURCE.md/LIMITATIONS.md/VERIFICATION.md was
re-tested this session; none credited from any lane:

1. Header :21-23 variant order = source :16-22 ✓ (my read).
2. Header :24-26 ±1 semantics = source :62-76 ✓.
3. Header :36-38 dispatch span "source lines 40-59" ✓.
4. Header :40-44 "the only documented validity views are tx[`validity] and
   tx[`validity;`from] — the effective finite lower bound (closed t becomes t,
   open t becomes t+1 ms, infinite or malformed rejects on access)" = authority
   976-982 verbatim (region read this session: "returns the effective finite
   lower bound: closed t becomes t, open t becomes t + 1 millisecond, and an
   infinite or malformed bound rejects when accessed. The complete interval
   remains available through tx[`validity]"). ✓
5. Header :43-45 "No sanctioned view exposes the upper bound, the bound types,
   or the inclusivity flags" ✓ — the authority documents no upper/bound-type
   sub-view; unknown keys fail checking (authority 969-970, read; KRD-06).
6. Header :50-53 datum types only from imported `constrType` modules; no inline
   declarations = KRD-14 ✓.
7. Header :54-58 "integer arithmetic is not in the locked surface's sanctioned
   set (KRD-15 list; no locked artifact attests it)" ✓ — KRD-15's list
   (sections/karda.md:196-204) sanctions comparisons, `+/`/`&/` reductions,
   require, Boolean atoms, the six extensions, checked views — no scalar `+`/`-`
   value arithmetic; the locked fixture (read in full, 16 lines) and CU-084
   contain none. The lane's flagged uncertainty (LIMITATIONS:81) is confirmed.
8. Header :62-67 phase-1 re-check claim = source :47-54 ✓.
9. Header :69-70 / LIMITATIONS:75 CU-084 inputs-by-parameter precedent ✓
   (CU-084 karda read; its gate rejects identically — check 6).
10. SOURCE.md:3-12 row/repo/pin/path/sha/license/base/date ✓ (ask, manifest
    cross-check via coverage row + campaign.lock.json; LICENSE head = "MIT
    License / Copyright (c) 2024 Anastasia Labs", A8 clean); SOURCE.md:37-39
    path+hash ✓; purpose-none ✓; pascard:50 consistency ✓ (read).
11. LIMITATIONS karda :71-79 gap citations (:16-22, :40-59, :62-76, authority
    977-981) ✓ all against the files/regions I read.
12. LIMITATIONS:79 "syntax check not run (forbidden by this ask)" — negative
    claim about the authoring lane's session; not independently provable, and
    consistent with VERIFICATION.md attributing the gate to the controller
    (regenerated 2026-09-23). No false statement.
13. VERIFICATION.md:30-35 command/exit/state/diagnostic — **reproduced by me
    verbatim** (check 4). No fake data. VERIFICATION.md:5-7 states the
    conferral law ("accepted-pending-route is conferred only by senior
    review") — resolving round-1's non-blocking O-3 context.
14. "Provenance verified by lane: yes" (SOURCE.md:39) is self-report-derived —
    not creditable as proof, but every underlying fact independently verifies
    (my checks 1, 12, 13).

No overstated fidelity, no missing limitation, no fabricated verification
data. **No REJECT trigger.**

## 5. Class 5 — License/provenance: **PASS** (blocking class, no finding)

Header field-by-field (artifact :1-12, template order, all twelve keys present):

| Field | Value | Ruling |
|---|---|---|
| `unit-id` :1 | `CU-089-validity-range-handling` | ✓ = ask = directory = SOURCE.md:1 |
| `corpus-row` :2 | `CC-0089` | ✓ = ask = SOURCE.md:3 |
| `source-repo` :3 | `Anastasia-Labs/aiken-design-patterns` | ✓ |
| `source-commit` :4 | `dab059406035ed30a9464211822b1e5520d21cfc` | ✓ = ask; snapshot dir `dab059406035` |
| `source-path` :5 | `lib/aiken-design-patterns/validity-range-normalization.ak` | ✓ file exists under the pin; hashed |
| `source-sha256` :6 | `6d8e3379…cc5a9` | ✓ = my shasum = ask = SOURCE.md:9 |
| `license` :7 | `MIT` | ✓ = snapshot LICENSE (read); A8 clean |
| `purpose` :8 | `none (library module -- no validator or script purpose in source)` | ✓ honest (§1.7) |
| `base-commit` :9 | `2c2700dcc…c36f` | ✓ = ask = campaign.lock.json = git (ancestor of HEAD) |
| `date` :10 | `2026-09-23` | ✓ **C-2 applied** — = SOURCE.md:12 translation date = coverage row `date` |
| `lane` :11 | `w1-cu-089-karda` | ✓ **C-1 applied** — = coverage row `lane` (my read-only grep), KRD-19(2) unit-based `wave-<unit-slug>-karda` form |
| `reviewer` :12 | `queued` | ✓ bare literal — correct at this stage; see ruling below |

**Reviewer-field ruling (the one class-5 question round 2 raises):** the ask
reserves a queued-plus-reviewer-id form for artifacts already through an
earlier review round and calls bare `queued` correct otherwise. This artifact
**has** been through round 1, yet bare `queued` is still the correct value,
for three converging reasons: (a) **KRD-19(1)** (sections/karda.md:323-327):
the reviewer field "is written `queued` by lanes and filled ONLY by the
controller, per A11/A12, **after ACCEPT** … never self-fill" — no ACCEPT has
happened (round 1 was REVISE; this review is the acceptance event), so no
reviewer id may lawfully appear in the artifact yet, by anyone's hand; (b) the
round-1 dossier explicitly passed field :12 as-is and scoped its corrections
to :10-11 only ("header fields :1-9 and :12 remain as-is") — a round-2 REVISE
on :12 would manufacture a correction round 1 declined and violate the
"REVISE only for a specific exact last-round correction" final-round law;
(c) precedent: the sibling r2 review (`reviews/w1-r2/CU-061-…-karda/REVIEW.md`,
reviewer work product, read) rules the identically-situated previously-reviewed
CU-061 artifact's bare-substantive `queued` correct under the same ask clause,
with a 34-header census showing **zero** reviewer-ids anywhere in the wave and
the revise sweep deliberately touching no reviewer line. WORK-ORDER-TEMPLATE.md:122-123
("The lane always writes the literal `reviewer: queued`") is the template pin
round 1 applied. The controller fills the field per A11/A12 upon recording
this ACCEPT.

SOURCE.md carries row id, repo, pin, path, source sha256, license, base
commit, and translation date (:3-12) — the lane token lives in the artifact
header; between the two records all asked-for provenance data is present.

## 6. Class 6 — Parse evidence: **PASS** (blocking class, no finding)

VERIFICATION.md karda section (:30-35, regenerated after the revise round per
:3) records: command `dune exec karda -- check <artifact>` (executed via
`_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column
1-line 1, column 1: unexpected character`.

**My reproduction (check 4), from `/Users/angerman/Projects/zw3rk/cabol`:**

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Exit code, state, and diagnostic match VERIFICATION.md and the coverage row
verbatim. Baseline controls: the **locked fixture itself** rejects identically
(check 5) — proving the rejection is the pre-lock route state
(HARNESS.md baseline evidence; style-guide Verification note), not an artifact
defect — and so does the **pilot-ACCEPTed CU-084 karda artifact** (check 6),
the same entry-less Boolean-lambda shape, proving the shape's rejection is
route-attributable, not form-attributable. The diagnostic sits at line 1
column 1 (the leading `/`), attributable to no later form, and the C-1/C-2
edits kept line 1 = `/`. Binary staleness excluded (check 7): exe dated Sep 14
08:45; `find src/karda -newer <exe>` → empty; `git log 2c2700dcc..HEAD --
src/karda` → empty; last src/karda commit `2a52e488c` (Sep 13). No build run
(forbidden); no missing/stale-executable finding. The revised bytes' gate
evidence chain is closed: coverage row pins `artifact_sha256: ff607fc8…` with
`parse_exit: 1` and the same diagnostic, and my run reproduces it on exactly
those bytes.

## 7. A6 determination — **a6_confirmed: true**

(a) **Every locked-surface form the artifact uses is authority-sanctioned** —
§2 inventory: slash comments (fixture:1, authority 983-987), q
binding/lambda/semicolon sequencing (authority 1265-1272 frozen grammar),
scalar comparison (KRD-15 list; FC03 idiom family), bare-name Boolean result
(fixture:6 shape; CU-084 precedent), lowerCamelCase naming (KRD-11), and the
withheld import/combinator/export trio as the KRD-17 no-export posture.
(b) **The parse failure is reproduced and logged** — my check 4 =
VERIFICATION.md:30-35 = coverage row. Both rubric §5 conditions hold; the
controller records **accepted-pending-route**, re-verifying at the W1
integration gate; the artifact must not be weakened to please the pre-lock
route.

## 8. Non-blocking observations (no revise required; no action demanded this round)

- **O-1 (permanent entry-less shape):** no route upgrade will ever give this
  file an entry; the coverage row must not be read as "CU-089 covered by a
  karda validator" — karda's coverage of this unit is the InvalidRange Boolean
  fragment plus recorded gaps (round-1 O-2, still true, unchanged).
- **O-2 (unit posture divergence, KRD-18):** karda is entry-less/no-export
  while adabasic/cabol/cardalog siblings render spending vehicles and pascard a
  clauseless entry program; each posture is the sanctioned one for its surface
  and disclosed in its own records; unit-level reconciliation remains the
  controller's item (round-1 O-4, carried).
- **O-3 (library-row purpose spelling):** `purpose: none (library module -- …)`
  remains the honest first-of-kind spelling; manifest row CC-0089's generic
  "Spending" label still diverges from the file's content; canonical form is a
  controller reconciliation item (round-1 O-1, carried).
- **O-4 (reviewer-token parenthetical variance, wave-uniform):** this artifact
  carries bare `queued` while 19+ wave siblings carry
  `queued (a senior review is pending; you never self-accept)`; substantive
  value identical and correct pre-ACCEPT; template literal favors bare
  `queued`. Controller may normalize at integration. Not a finding (same
  treatment as the sibling r2 O-1).

## 9. Checks run (this session, all commands live)

1. `shasum -a 256` artifact → `ff607fc8…3cac` (= ask; = coverage row
   `artifact_sha256`); `shasum -a 256` corpus source → `6d8e3379…cc5a9` (=
   ask = header :6 = SOURCE.md:9). Read-only.
2. Round-1 pin: `git show 6697c680e:…karda | shasum -a 256` → `7fecb5b6…4e7bd7`
   (= round-1 dossier's pinned hash); `diff` of that blob vs the worktree file
   → only `10,11c10,11` (C-2, C-1, nothing else); `git log --oneline -3 -- <artifact>`
   → `fccd5ef18` (revise round 1), `6697c680e` (authoring); `git status
   --porcelain` on the unit directory → empty.
3. `wc -lc` artifact → 81 lines / 4463 bytes; perl non-ASCII scan → none; perl
   tab/trailing-whitespace scan → none; `tail -c 1 | xxd` → `0a`.
4. `_build/install/default/bin/karda check <artifact>` → `karda syntax line 1,
   column 1-line 1, column 1: unexpected character`, `EXIT=1` (= VERIFICATION.md:30-35,
   = coverage row).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → identical diagnostic, `EXIT=1` (A6 baseline; fixture sha256
   `ad279f33…b6153` = sections/karda.md:5 claim).
6. `_build/install/default/bin/karda check examples/…/CU-084-transaction-level-minting.karda`
   → identical diagnostic, `EXIT=1` (same-shape ACCEPTed precedent; sha256
   `1979796f…83b30`).
7. Staleness: `_build/install/default/bin/karda` symlink → `karda_main.exe`
   (Sep 14 08:45); `find src/karda -type f \( -name '*.ml' -o -name '*.mll'
   -o -name '*.mly' -o -name dune \) -newer <exe>` → empty; `git log
   2c2700dcc..HEAD -- src/karda` → empty; `git log -1 -- src/karda` →
   `2a52e488c`. No `dune build`/`make` run (forbidden).
8. Read in full: artifact (81 lines), corpus source `.ak` (76 lines),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md,
   sections/karda.md (KRD-01…KRD-19 + Verification note), locked fixture
   (16 lines), WORK-ORDER-TEMPLATE.md:95-130; authority regions 969-990,
   936-940, 1265-1272 of PHASE8-DESIGN-ACTIONS.html (sha256 `454ed2ab…f9bf4`
   = sections/karda.md:8 claim); FC03 multisig `port.karda:28-32`;
   `.pascard:48-52`; FC00-FC07 directory census (`ls` → all eight present).
9. `grep -inE 'validator|spend|mint' <source.ak>` → zero matches (exit 1).
10. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; `grep -o
    '"campaign_base_commit"[^,}]*' corpus-idiomatic/cardano-2026-08-29/campaign.lock.json`
    → the pin.
11. **Read-only ledger reads (disclosed):** `grep 'cu-089' …/coverage.jsonl |
    grep karda` → the cell's row (lane `w1-cu-089-karda`, date `2026-09-23`,
    artifact_sha256 `ff607fc8…`, parse_exit 1, state
    `parse-rejected-route-prelock`, revision `w1-r1-revise (2026-09-23)`,
    gate_verdict OK); `grep 'CU-089' …/review-log.jsonl | grep -i karda` → the
    round-1 row (verdict REVISE, reviewer qwen3.8-max xhigh fresh, a6 true,
    dossier path). No ledger written; `grep` cannot modify. Note: the ledgers
    live at `corpus-idiomatic/cardano-2026-08-29/` (repo root), not under
    `examples/`.
12. `mkdir -p` not needed (dossier directory already existed with the
    predecessor's files, §Reviewer identity); writes limited to this REVIEW.md
    + SHA256SUMS.

## 10. What I did NOT check

- **Campaign ledgers beyond the three targeted read-only greps** of check 11
  (units.jsonl, catalogue-map.jsonl, STATUS.md unread; no full-file reads of
  coverage/review-log) — enough to close round-1's reliance note and confirm
  the round-1 verdict row; broader census work stays with the controller.
- **The filled W1 work order given to the karda lane** — not in the repo
  (round-1 finding, unchanged); immaterial now that the corrected tokens are
  confirmed against the coverage row directly.
- **Semantic/execution behavior** — the campaign route is syntax-only at the
  base commit; no UPLC, cost, or on-chain behavior exercised (none exists to
  exercise: no entry).
- **The unit's other four language artifacts** — outside this ask; only
  `.pascard:48-52` was read to test a SOURCE.md claim. Sibling-posture
  observations (O-2/O-3) rest on the unit's own records, not independent
  audits of those artifacts.
- **Corpus manifest rows other than this cell's** (e.g. the CC-0083…CC-0090
  siblings sharing file CF-0001805) — not inspected; the source-file
  provenance chain (ask → header :6 → SOURCE.md:9 → coverage row → my shasum)
  is verified without them.
- **"The lane ran no syntax check"** (LIMITATIONS:79) — negative claim about
  another session; unverifiable; consistent with the controller-attributed
  gate record.
- No `dune build`, no `make`, no test suite, no corpus execution, no branch
  switch, no git write.

## 11. Verdict

**ACCEPT** (W1 re-review round 2, FINAL — plan L-5/T-21). All round-1
corrections applied exactly; zero findings in all six classes on independent
re-score; a6_confirmed true → controller records **accepted-pending-route**
(A11/A12), fills the reviewer field per KRD-19(1), and re-verifies at the wave
integration gate. No third round exists or is needed.
