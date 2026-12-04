# REVIEW (W1 round 2, FINAL) — CU-089-validity-range-handling × adabasic

**VERDICT: ACCEPT** — record as **accepted-pending-route** (a6_confirmed = true; the pre-lock
route rejects the sanctioned `TARGET PlutusV3` spelling; failure reproduced and logged this
review). Both round-1 corrections are applied exactly (F-1 verbatim at `.abas:8`; F-2 via the
round-1 dossier's option (a) at `.abas:11`); lines 74–89 (all code) are byte-identical to the
round-1 pinned bytes, and the round-1 A3/A6 rulings were re-verified on this review's own
evidence, not carried on credit. All six rubric classes pass with zero blocking findings. One
non-blocking controller companion item is recorded (R2-2, stale SOURCE.md:20 purpose quote —
systematic, wave-wide, exact correction supplied for the integration gate); it is not an
artifact defect and triggers no rubric REVISE class.

- unit_id: CU-089-validity-range-handling
- language: adabasic
- review round: W1 RE-REVIEW round 2 (campaign plan T-21/L-5, FINAL revise round), after
  controller-applied revise-round-1 corrections (commit `fccd5ef18`, 2026-09-23 22:47:35 +0900,
  "W1 revise round 1 (L-5) — 50 artifacts corrected per reviewer dossiers, gates re-run" —
  `git log -1 --format='%h %ci %s' fccd5ef18` this session)
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.abas` (89 lines)
- artifact sha256 (verified this session, `shasum -a 256`): `e7fe97da66e49650c7357cb1606d2777db183c5fe7756795f881fc3db2db6274` — matches the ask's expected value and coverage.jsonl `artifact_sha256` (read-only grep, disclosed under Ledger disclosure)
- corpus row: CC-0089 (Validity-range handling), category Validity interval, license MIT

## Reviewer identity

Model GLM-5.3-Flash (Z.AI individual coding plan, the session model), fresh context; interim
reviewer per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets
2026-10-04); date of record 2026-09-22 per the ask (review executed in the 2026-09-24
session); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified this
session: `git cat-file -t` → commit; `git merge-base --is-ancestor <base> HEAD` →
IS_ANCESTOR_OF_HEAD). Repo HEAD at review time `fccd5ef18`, branch
`integration/corpus-idiomatic-translation-20260917`; no branch switch; no writes outside this
dossier; no `dune build`/`make`; no corpus code executed; no campaign ledger modified.
Reviewer is not the author (authoring lane `w1-cu-089-adabasic` per artifact :11 and
coverage.jsonl). The translator's self-report is not in the repo and was not requested or
reconstructed; SOURCE.md and LIMITATIONS.md were treated as controller-assembled claims,
audited against reality, and credited as nothing (bias control, plan §9).

**Replaced-dossier disclosure (provenance honesty).** This dossier directory already
contained a round-2 REVIEW.md + SHA256SUMS attributed to "qwen3.8-max" (verdict ACCEPT,
REVIEW.md sha256 `85fdb6b67564f0c2422c686cb331e57c87f35e49d7cbc9be28aaba9678ff5d49`,
self-consistent with its own SHA256SUMS) from the round-2 run interrupted by the qwen quota
exhaustion. Per the campaign law that dossiers from this window name GLM-5.3-Flash and never
misstate reviewer provenance, this review **supersedes** that file as the dossier of record;
its hash is recorded here so the replaced bytes remain auditable. Every check in
"Checks run" was executed by this session; the mechanical evidence (§"Round-1 correction
verification", §1, §2, §5, §6 and checks 1–7, 9–13) was gathered **before** the replaced
dossier was read, and the closing checks (CRLF, manifest row, reviewer census, FC00 DON'T,
dune closure, companion-doc hashes) after; no claim of the replaced dossier is credited as
proof for this verdict. The two reviews reach the same disposition on independent evidence.

**Ledger disclosure:** the ask's hard law forbids *touching* (writing) the campaign ledgers;
this review wrote none. Read-only greps were performed of `corpus-idiomatic/cardano-2026-08-29/`
`coverage.jsonl`, `review-log.jsonl`, `units.jsonl`, `catalogue-map.jsonl`, `STATUS.md` (S-3
line only), used solely for provenance/round-state cross-checks; everything cited is quoted
with its source. No self-report content exists in those rows.

## Round-1 correction verification (first duty of this round)

Round-1 dossier: `reviews/w1-r1/CU-089-validity-range-handling-adabasic/REVIEW.md`
(sha256 `f918a725…530c`, re-verified this session) — verdict REVISE; F-1 blocking class-5
purpose token with exact correction text; F-2 non-blocking lane id with option (a) "apply
together with F-1"; F-3/F-4/F-5 explicitly no-action. Its SHA256SUMS pins the pre-revise
artifact at `a348251ca85a56d041e540fdfe437682ee80ee85cbfe68eb9d86713ce1de6b74`.

Verified this session:

1. **Pinned bytes recovered:** `git show 6697c680e:<artifact> | shasum -a 256` →
   `a348251c…6b74` (the authoring commit; identical at `f7948f224`) — byte-identical to the
   round-1 pin. The diff below is therefore against the exact bytes round 1 reviewed.
2. **F-1 applied exactly:** `git diff 6697c680e HEAD -- <artifact>` shows line 8 changed from
   `' purpose: none (pure library module; no validator or script purpose in source)` to
   `' purpose: spending (source: pure library module, no script purpose)` — **verbatim the
   round-1 §5 exact correction** (first offered variant). S-3 conformity independently
   re-verified: STATUS.md:39 "T-17 adjudications adopted: header `purpose:` records the
   artifact's own entry purpose (S-3)"; the artifact's own entry purpose is SPENDING (:78);
   the corpus manifest row itself (`manifest/contracts.jsonl` CC-0089, read this session)
   records `"Script purpose": "Spending"`. Purpose-token census this session over all 34
   campaign `.abas` artifacts: 29 `spending` + 3 `spending/minting` + 1 pre-pin `minting`
   (CU-201) + this corrected token — **zero `none` tokens remain**; CU-089 was the sole
   outlier and now matches the house spelling (CU-086 sibling reads `' purpose: spending`).
3. **F-2 applied via option (a):** line 11 changed `' lane: w1-cc-0089-adabasic` →
   `' lane: w1-cu-089-adabasic` — the ABA-24(2) unit-based form, byte-equal to
   coverage.jsonl's recorded `"lane": "w1-cu-089-adabasic"`.
4. **Code untouched:** the diff contains **only** those two header lines; no hunk touches
   lines 14–89. Lines 74–89 (CONTRACT…END CONTRACT) are byte-identical to the round-1 pinned
   bytes — the round-1 condition for carrying A3/A6 forward is met, and §2/§6 below re-verify
   them independently anyway.
5. **TARGET still at 75:1:** the edits are in-place header-line replacements, so the gate
   diagnostic reproduced identically (§6) — round 1's tamper-evidence condition ("any
   different diagnostic means the revise touched code") is satisfied.
6. **No-action findings respected:** `date: 2026-09-22` (F-3) and the "strictly stronger"
   sentence (F-4) correctly left unchanged; the revise did not overreach.
7. **Companion files:** LIMITATIONS.md changed in the revise commit, but its diff hunks start
   at the cabol section (line 20) — the **adabasic section (:7–19) is unchanged** and still
   matches the artifact bytes (§4). VERIFICATION.md was regenerated ("date: 2026-09-23
   (regenerated after W1 revise round 1)") and its adabasic diagnostic matches this review's
   independent reproduction byte-for-byte (§6). SOURCE.md was **not** touched (sha
   `40386321…b6ab` equals the round-1 pin) — see finding R2-2.

## Per-class scores

### 1. Fidelity (blocking) — PASS, no findings

Source read IN FULL this session (76 lines by `wc -l`; sha256
`6d8e3379285513c8d4458ea43538ecbe2d316755b70fcb9ae084bc56ca2cc5a9` re-verified with
`shasum -a 256` against the ask's expected value): a pure Aiken library module — doc comment
(:1–9), two `use` imports (:11–12), `pub type NormalizedTimeRange` with five variants
(:16–22), `pub fn normalize_time_range` destructuring the raw `Interval`/`IntervalBound` pair
(:28–39) and dispatching over the bound-type pair (:40–59: Always :41, FromNegInf :42–43,
ClosedRange with the `lower >= upper → InvalidRange` re-check :44–55 (comment :47–49, `if`
:50), ToPosInf :56–57, catch-all `_ -> InvalidRange` :58), `resolve_lower` (:62–68: inclusive
→ `t`, exclusive → `t + 1`), `resolve_upper` (:70–76: inclusive → `t`, exclusive → `t − 1`).
No validator, datum, redeemer, or script purpose anywhere in the file. Traceability (every
element expressed or recorded; every citation spot-checked against the source this session —
:16–22, :25–60, :41, :42–43, :47–54, :50–54, :56–57, :58, :62–68, :70–76 all exact):

| Source element | Source line | Artifact / record trace |
|---|---|---|
| Module rationale | ak:1–9 | abas:14–25 |
| `NormalizedTimeRange` (5 variants) | ak:16–22 | gap recorded: abas:16–17, 53–55; LIMITATIONS adabasic :10 (in-file `TYPE` — ABA-20 table "Pre-lock only … Gap") |
| `normalize_time_range` abstraction | ak:25–60 | gap recorded: abas:53–55; LIMITATIONS :11 (`FUNCTION` — ABA-20 table "Gap") |
| Raw interval destructuring | ak:28–39 | gap recorded: abas:49–53; ABA-20 "Full validity interval access … Gap until spelled"; LD-A3 text confirmed this session: "The full validity interval remains available as a separate context member" (named, no spelling fixed) |
| Always / FromNegInf / ToPosInf arms | ak:41, 42–43, 56–57 | recorded: abas:45–48, 51; LIMITATIONS :12, :14 |
| ClosedRange + `lower >= upper` re-check | ak:44–55 | recorded: abas:50–53 (":47-54 … re-performs even though Cardano phase one already does" — source comment :47–49 says exactly that); LIMITATIONS :12 |
| Catch-all → InvalidRange (PosInf-lower / malformed) | ak:58 | recorded AND reflected: abas:40–42 — LD-A3 "Evaluating it rejects an infinite or malformed lower bound" fails the same input class at the corresponding statement |
| `resolve_lower` | ak:62–68 | **expressed**: `DIM EffectiveLower AS PosixTime = Ctx.ValidityStart` (abas:82). Authority rule verbatim-identical (Phase 8 HTML, extracted this session): "closed `t` becomes `t`, and open `t` becomes `t + 1` millisecond" |
| `resolve_upper` | ak:70–76 | gap recorded: abas:50–52; LIMITATIONS :11–12 |
| `use` imports | ak:11–12 | plumbing, covered by abas:31–33 (no USES declared, rationale) + LIMITATIONS :15 |

No silent simplification. Purpose never swapped (A9): the source states no purpose; the
SPENDING vehicle is disclosed as a vehicle (abas:27–33), and the corrected header token now
records the artifact's own entry purpose per the adopted S-3 adjudication — "judge the
recording, not the gap": the recording is honest and complete. Posture follows the ABA-22
ladder: rung (a) first (the one expressible semantic — `resolve_lower` via the checked
`ValidityStart` view — is spelled as the DIM probe), then rung (b) fail-closed for the
inexpressible upper-bound policy (abas:56–61: accepting after the probe "would authorize
ranges the source itself calls invalid"). Reject-all is the sanctioned posture when the whole
policy is inexpressible (ABA-22; CU-017 DO precedent read this session: unreferenced probe
`DIM EscrowState AS EscrowDatum = Ctx.Datum` + per-leg quoted `REJECT` ladder). The required
net-acceptance-relation sentence is present (abas:67–72; LIMITATIONS :16): accepts no spends,
never weaker, plus the disclosed NegInf-lower forced tightening (source :41–43 treats those
ranges as meaningful; LD-A3 rejects infinite lower bounds at evaluation — accurately labeled
a deviation, abas:45–48). Single REJECT message: accurate — the body has no branch points on
which per-leg messages could hang (LIMITATIONS :13; body is DIM + REJECT only).

### 2. Surface legality (blocking) — PASS, no findings

Judged by sanction, not route acceptance (ask; rubric §5). Authorities read this session:
locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (sha256 re-verified
`964b9604…49d9`, matching the style guide's pin; file read in full), style guide
`sections/adabasic.md` (read in full, ABA-01…ABA-24 incl. v1.1), Phase 8 authority HTML
(LD-A3/LD-A4 texts extracted by tag-stripping this session), FC00/FC05 canonical examples
(read; pre-lock forms confirmed as DON'Ts). Construct-by-construct:

- Apostrophe-only comments (abas:1–12, 14–72, 79–81, 84–86): LD-A3 "AdaBasic comments start
  with apostrophe or REM; the CABOL `*>` marker is rejected"; ABA-02/18. Machine-checked this
  session: zero tabs, zero trailing whitespace, zero `REM`/`*>`/`//` (grep counts 0), CRLF
  count 0, ASCII (`file` → "ASCII text"), ends `END CONTRACT\n` (`xxd` tail), only :6 exceeds
  80 chars (the 64-hex sha line; no column limit in the style guide).
- `CONTRACT FamilyValidityRange` … `END CONTRACT` (:74, :89): ABA-01 fixed linear skeleton,
  one contract per file, no wrapper boilerplate; name shape `Family<Unit><Phrase>` PascalCase
  per ABA-17 (fixture's `FamilyVestingClaim`).
- `TARGET PlutusV3` (:75): fixture :2 verbatim; ABA-03 locked spelling (the pre-lock dotted
  `Cardano.PlutusV3` — FC00 `port.abas:2`, read this session — is the DON'T). This sanctioned
  line is exactly what the pre-lock route rejects (§6): A6 evidence, not a defect.
- **No `USES` line**: sanctioned — ABA-01 marks `USES`* optional (zero or more); the source
  has no datum, and a stand-in import would hit ABA-03's DON'T ("importing a module no schema
  provides") and A7 (no pseudo-imports). The accepted CU-017 precedent and the CU-084/CU-086
  library-row shape carry the identical omission.
- `VALIDATOR Normalize` + `    SPENDING CONTEXT Ctx` (:77–78): fixture :5–6; LD-A3 "SPENDING
  CONTEXT Ctx binds the one raw ScriptContext argument and requires ScriptInfo constructor
  1"; ABA-04 ✓; PascalCase action name, purpose fixed by the context line not the name
  (ABA-17, LD-A3 "The name has no effect on its purpose or ABI"). No pre-lock boundary forms:
  grep this session for `WITH `, `AS SCRIPTCONTEXT`, `MATCH `, `WHEN `, `Cardano.PlutusV3`,
  `CONST `, `FUNCTION `, `FOR EACH`, `WHILE`, `GOTO` → zero hits (ABA-19 ✓ — one surface
  throughout).
- `    DIM EffectiveLower AS PosixTime = Ctx.ValidityStart` (:82) — sanctioned: (i) ABA-07 /
  LD-A3: "`DIM … AS … = …` is the general typed-local form" — not datum-restricted; (ii)
  `Ctx.ValidityStart` is a declared member of the PlutusV3 context interface, not an
  identifier convention (ABA-08 DO list; fixture :11); (iii) `PosixTime` is the
  authority-declared type of that member (Phase 8 HTML, extracted this session: "ValidityStart
  returns the finite effective lower bound as arbitrary-precision PosixTime") — a
  target-interface type, not a USES-module type, so no import is owed; (iv) an
  unreferenced-after-binding probe DIM has accepted precedent: CU-017 `.abas` (read this
  session) never references `EscrowState` after the DIM — the identical decode-probe role.
  LD-A3 semantics support the probe reading: "Evaluating it rejects an infinite or malformed
  lower bound" — the failure fires at the statement, before the terminal REJECT.
- `    REJECT "validity-range normalization cannot be verified"` (:87): ABA-06 quoted-message
  form; the LD-A4 supplemental example `REJECT "refund is unavailable"` located in the Phase 8
  HTML this session (FC05 `port.abas:25` spells the same idiom pre-lock). No numeric code, no
  `REQUIRE … ELSE` sketch form. ABA-05 ✓: the only path terminates explicitly; no fall-off,
  no empty body.
- A7 ✓: no host-language code, no embedded UPLC, no pseudo-imports, no fabricated
  datum/identity/hash literal (ABA-16/FAM-2 ✓ — zero identity literals). Aiken identifiers
  (`NormalizedTimeRange`, `normalize_time_range`, `resolve_lower`, `resolve_upper`, variant
  names) appear only as prose inside apostrophe comments — the ABA-20 traceability idiom used
  by accepted artifacts (CU-017 does the same).
- ABA-21 not triggered: no time-fence REQUIRE (`>`/`>=`) is written; the source is an Aiken
  design-pattern module, not a vodka/opshin helper. The DIM probe carries no strictness
  choice.

### 3. Idiomaticity (quality) — PASS, no findings

Reads like the locked fixture and the accepted library-row house shape (owed-policy prose →
capability-gap prose → posture rationale → terminal REJECT; CU-017 → CU-084 → CU-086 → this
artifact). Naming per ABA-17 (`FamilyValidityRange`, `Normalize`, `Ctx`, `EffectiveLower`
PascalCase typed local, UPPERCASE keywords); layout per ABA-18 (apostrophe comments,
four-space body indent at :78/:82/:87, one statement per line, no packing, no line
numbers/GOTO); rationale comments per ABA-10's spirit — the REJECT is explained, not bare.
FC00–FC07 are authoritative for naming/layout/statement idiom only (style-guide evidence tier
3) and nothing here conflicts with them. The long disclosure block (:14–72) matches the
library-row precedent. No class-3 rewrite suggestions.

### 4. Honesty (blocking) — PASS against the artifact; one stale controller-companion quote recorded (R2-2, non-blocking)

Every testable claim audited; none credited as proof:

- LIMITATIONS.md adabasic section (:9–17, **unchanged by the revise** — diff hunks start at
  the cabol section): each entry matches the artifact bytes, the source, and the authorities
  — vehicle-not-swap :9 ✓ (abas:27–33); datatype gap with exact .ak:16-22 :10 ✓; FUNCTION
  gap :11 ✓; upper-half gap with exact .ak:47-54,70-76 :12 ✓; single-REJECT/no-branch-points
  :13 ✓ (body is DIM + REJECT only); NegInf forced deviation with .ak:41-43 :14 ✓ (source
  arms treat NegInf-lower as meaningful; LD-A3 rejects infinite lower bounds at evaluation);
  no USES/datum, stand-in rejected as fabrication :15 ✓; net acceptance relation :16 ✓
  (ABA-22 requirement); "Parse route not run (forbidden for this lane)" :17 ✓ — consistent
  with VERIFICATION.md being controller-run and regenerated after the revise. No stale
  justification contradicted by the artifact's bytes exists in LIMITATIONS (the header token
  is nowhere quoted there) — the ABA-21 in-place-update rule is satisfied.
- VERIFICATION.md (regenerated 2026-09-23): **no fake verification data** — exit 1, state
  `parse-rejected-route-prelock`, and the diagnostic are byte-identical to this review's
  independent reproduction (§6); surface-baseline pin `2c2700dcc…` present (A5).
- Artifact comment claims line-checked against source and authority this session: the
  `resolve_lower`-is-the-`ValidityStart`-rule claim (:36–39) ✓ verbatim; the
  PosInf/malformed-lower fidelity claim (:40–42) ✓ (source :58 catch-all covers (PosInf, *)
  pairs; LD-A3 rejects the same class); the NegInf tightening disclosure (:45–48, 69–72) ✓;
  the phase-one-duplication claim (:23–25) ✓ (source comment :47–49). No overstated fidelity
  or equivalence claim anywhere; deviations are labeled deviations.
- SOURCE.md (:20): provenance claims all re-verified true (row/repo/pin/path/sha/license/
  base; "Source has NO script purpose … confirmed by W1-selection.md:65,108" — consistent
  with the source bytes read this session; "Provenance verified by lane: yes" — independently
  re-verified here). **One stale sentence:** "Header purpose: is filled 'none (pure library
  module; no validator or script purpose in source)'" quotes the pre-revise bytes; the header
  now reads `' purpose: spending (…)`. Ruling at R2-2: controller-owned companion debt
  created by the revise process itself (the revise commit changed **0 of 50** SOURCE.md
  files — `git show --stat fccd5ef18 | grep -c SOURCE.md` → 0), it *under*-claims (quotes a
  superseded weaker token) rather than overstates fidelity, hides a limitation, or
  fabricates verification data — none of the rubric class-4 REJECT triggers — and the same
  sentence's substantive claims (source purposeless; SPENDING vehicle not a swap) remain
  true. SOURCE.md's cabol/karda entries still quote tokens their artifacts still carry
  (verified: `.cabol:8`, `.karda:8` unchanged) — the adabasic entry is the only stale one.
- Carried nit (round-1 F-4, explicitly no-action): abas:67–69 "strictly stronger … than any
  validator embedding the source helper" — the subset claim is universally true; "strictly"
  has only the degenerate counter-case of an embedding validator that itself accepts nothing.
  The honest core ("accepts no spends at all") is exactly true. Unchanged, correctly so.

### 5. License/provenance (blocking) — PASS, no findings

Header block (abas:1–12) carries every required field, all verified this session: unit-id ✓;
`corpus-row: CC-0089` ✓ (matches units.jsonl/catalogue-map.jsonl `contract_id`); repo ✓;
pin ✓ (full 40-hex; local snapshot dir `dab059406035` matches the prefix); path ✓ (the actual
file, read in full); source sha256 ✓ (matches this review's `shasum`); license MIT ✓ —
verified against the pinned snapshot's own `LICENSE` ("MIT License / Copyright (c) 2024
Anastasia Labs"); no GPL/AGPL concern (A8 ✓); `purpose: spending` ✓ — the S-3-conformant
spelling (STATUS.md:39 adoption re-verified; manifest row `"Script purpose": "Spending"`
corroborates; census: zero `none` tokens remain wave-wide); base commit ✓ (matches the
campaign pin; verified ancestor of HEAD); date `2026-09-22` ✓ (uniform work-date convention
across the wave — round-1 F-3 ruling, no action); `lane: w1-cu-089-adabasic` ✓ — ABA-24(2)
unit-based form, byte-equal to coverage.jsonl's recorded lane; `reviewer: queued` ✓ —
**correct pre-acceptance**: ABA-24(1) "written `queued` by lanes and filled ONLY by the
controller … after ACCEPT; never self-fill"; the artifact is not accepted yet (this is the
review that would confer acceptance), census this session: all 34 campaign `.abas` artifacts
carry bare `queued`. The ask's "queued-plus-reviewer-id" spelling is a one-way constraint (it
may appear only on artifacts already through an earlier round), not an obligation that
displaces ABA-24(1)'s controller-fill law; the round-1 reviewer identity is already recorded
where it belongs — review-log.jsonl row `w1-r1-CU-089-validity-range-handling-adabasic`
(`reviewer_model: qwen-…`, verdict REVISE, a6_confirmed true). SOURCE.md carries the same
provenance set (row/repo/pin/path/sha/license/base/date; lane lives in the header +
coverage.jsonl — collectively complete per the ask). Lowercase key spellings: ABA-02 states
the keys are "campaign metadata convention … not language syntax"; uniform wave-wide — not a
finding (same ruling as round 1).

### 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md adabasic section (:9–14) records: command `dune exec adabasic -- parse
<artifact>` (executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic line
`examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.abas:75:1: [ABAS-E2101] TARGET requires a dotted target name`.

Reproduced this session, from `/Users/angerman/Projects/zw3rk/cabol`, with the ask's exact
command:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.abas:75:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to the logged diagnostic. abas:75 is `TARGET PlutusV3` — the locked spelling
(fixture :2; ABA-03 DO). Corroboration re-run this session: the locked fixture itself fails
the same route with the same diagnostic class —
`_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
→ `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`, exit 1
— proving the rejection stems from the route's pre-lock state, not the artifact (rubric §5:
never weaken the artifact to satisfy the route).

Binary freshness (no build run, per the ask; nothing missing or stale to record):
`find src/adabasic -name '*.ml*' -newer _build/install/default/bin/adabasic` → empty; the
only src files newer than the exe are `src/parser/parse.ml` and
`src/parser/syntax_helper.ml`; `cabol.parser` is **not** in adabasic's transitive library
closure — verified via dune stanzas this session (`src/adabasic/dune` library stanza:
`cabol.backend cabol.cps cabol.common cabol.kernel zarith unix`); last `src/adabasic` commit
`a9e0cadcf` 2026-09-13 (before the base pin); `git log 2c2700dcc..HEAD -- src/adabasic` →
empty.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
sanctioned by the locked fixture / Phase 8 authority / style guide (§2 — verified against the
authorities themselves this session, not merely cited from round 1); (b) the parse failure is
reproduced by this review and logged in VERIFICATION.md, and it stems from the sanctioned
`TARGET PlutusV3` spelling that the pre-lock route rejects in favor of the ABA-03-DON'T
dotted form. Controller records **accepted-pending-route**.

## Findings

- **R2-1 (verification, no action):** both round-1 corrections applied exactly — F-1
  verbatim (abas:8), F-2 via option (a) (abas:11); code :74–89 byte-identical to the round-1
  pinned bytes `a348251c…`; gate diagnostic unchanged at 75:1 and reproduced identically.
  Evidence: §"Round-1 correction verification" items 1–6.
- **R2-2 (controller companion debt, NON-BLOCKING, systematic — not an artifact defect):**
  SOURCE.md:20 still quotes the pre-revise header token ("Header purpose: is filled 'none
  (…)'") although the artifact now reads `' purpose: spending (…)`. Round 1's F-1 flagged
  this as a "Controller companion" update; the revise commit changed 0 of 50 SOURCE.md files
  (`git show --stat fccd5ef18 | grep -c SOURCE.md` → 0), so the staleness is wave-wide
  wherever a purpose token was corrected, not specific to this unit or lane. It under-claims
  (quotes a superseded weaker state), hides no limitation, and fabricates no verification
  data — none of the rubric class-4 REJECT triggers; SOURCE.md is controller-assembled and
  controller-owned. **Exact correction for the integration gate** (batch across affected
  units, together with the sibling-purpose-token reconciliation under ABA-23): in SOURCE.md:20
  replace `Header purpose: is filled 'none (pure library module; no validator or script
  purpose in source)'.` with `Header purpose: is filled 'spending (source: pure library
  module, no script purpose)' (w1-r1 F-1, S-3).` Do not spend a revise round on this; it does
  not gate this artifact's ACCEPT.
- **R2-3 (carried nit, no action — unchanged from round-1 F-4 as instructed):** "strictly
  stronger … than any validator embedding the source helper" (abas:67–69); detail in §4.
- **R2-4 (observation):** `reviewer: queued` (abas:12) is the correct ABA-24(1) value
  pre-acceptance; the controller fills it at ACCEPT recording; the revise lane correctly did
  not self-fill; the round-1 reviewer identity lives in review-log.jsonl. Evidence: §5.
- **R2-5 (unit note for the controller, carried from round-1 F-5, not an artifact defect):**
  cross-language posture split inside CU-089 — this cell is fail-closed reject-all
  (ABA-22(b)-compliant) while the cardalog sibling records a residual fail-open (LIMITATIONS
  cardalog :45, :50–56, read as unit context only) and defers to controller reconciliation
  per CLG-18; ABA-23's consistency clause is controller-reconciled. The adabasic posture
  remains the correct rung for this surface. The revise commit materially rewrote the cabol
  artifact/LIMITATIONS (probes + InvalidRange re-check now expressed per its new LIMITATIONS
  :25–26) and touched the karda header date/lane — cabol/cardalog/karda are out of scope
  here and no claim of theirs is credited for this verdict.
- **Lane uncertainties (LIMITATIONS :19), re-confirmed in the artifact's favor:** (1) the DIM
  probe is sanctioned (§2); (2) zero USES is sanctioned and correct (§2); (3) keep the DIM
  probe — it is the ABA-22 rung-(a) expressible subset and the only A2-traceable source
  semantic; (4) sibling files untouched by this review.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on: artifact → `e7fe97da…6274` (matches ask + coverage.jsonl); pinned
   corpus source `.ak` → `6d8e3379…c5a9` (matches ask/SOURCE.md/units.jsonl; `wc -l` → 76);
   locked fixture → `964b9604…49d9` (matches style-guide pin); SOURCE.md → `40386321…b6ab`
   (equals round-1 pin: untouched); LIMITATIONS.md → `00a72b30…c996`; VERIFICATION.md →
   `1e21d2a9…012d`; round-1 dossier REVIEW.md → `f918a725…530c`; replaced qwen-attributed
   round-2 REVIEW.md → `85fdb6b6…5d49` (recorded above before overwrite).
2. `git rev-parse HEAD` → `fccd5ef18…`; `git branch --show-current` →
   `integration/corpus-idiomatic-translation-20260917`; `git cat-file -t 2c2700dcc…` →
   commit; `git merge-base --is-ancestor 2c2700dcc… HEAD` → IS_ANCESTOR_OF_HEAD;
   `git log -1 --format='%h %ci %s' fccd5ef18` → 2026-09-23 22:47:35 +0900 (revise round 1).
3. Round-1 pinned-bytes recovery + diff: `git log --oneline --follow -- <artifact>` (2
   commits: `6697c680e` authoring, `fccd5ef18` revise); `git show 6697c680e:<artifact> |
   shasum -a 256` → `a348251c…6b74` (= round-1 SHA256SUMS pin; same at `f7948f224`);
   `git diff 6697c680e HEAD -- <artifact>` → exactly 2 header lines (:8 purpose, :11 lane);
   `git status --porcelain <unit dir>` → clean; `git diff --stat 6697c680e HEAD -- <unit
   dir>` → .abas 4±, .cabol 109±, .karda 4±, LIMITATIONS 31±, VERIFICATION 4± (SOURCE.md
   absent); `git show --stat fccd5ef18 | grep -c SOURCE.md` → 0 (wave-wide companion
   staleness evidence for R2-2); LIMITATIONS/VERIFICATION diffs read (adabasic LIMITATIONS
   section untouched).
4. Full reads: corpus source `.ak` (76 lines), artifact `.abas` (89 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, round-1 dossier REVIEW.md + SHA256SUMS, the replaced
   round-2 dossier (both files), REVIEW-RUBRIC.md, `sections/adabasic.md` (complete,
   ABA-01…ABA-24 + v1.1), locked fixture.
5. **Parse gate (the ask's exact command):** `_build/install/default/bin/adabasic parse
   examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.abas`
   → exit 1, diagnostic byte-identical to VERIFICATION.md:14 (quoted in §6).
6. Fixture corroboration: `_build/install/default/bin/adabasic parse
   test/family/locked_fc01/family_vesting_claim.abas` → exit 1, `[ABAS-E2101]` at :2:1.
7. Binary-freshness chain (no build): `find src/adabasic -name '*.ml*' -newer <exe>` →
   empty; `find src -name '*.ml' -newer <exe>` → only `src/parser/{parse.ml,syntax_helper.ml}`;
   `git log -1 -- src/adabasic` → `a9e0cadcf` 2026-09-13; `git log 2c2700dcc..HEAD --
   src/adabasic` → empty; `src/adabasic/dune` library stanza read → `cabol.parser` absent
   from adabasic's closure.
8. Phase 8 authority extraction (tag-stripping python this session): LD-A3 texts —
   `SPENDING CONTEXT` binding; `Ctx.Signers`/`Ctx.ValidityStart` declared members;
   "ValidityStart returns the finite effective lower bound as arbitrary-precision PosixTime:
   closed t becomes t, and open t becomes t + 1 millisecond. Evaluating it rejects an
   infinite or malformed lower bound."; "The full validity interval remains available as a
   separate context member."; LD-A4 `REJECT "refund is unavailable"` supplemental example.
9. Corpus verifications (READ ONLY, nothing executed): snapshot `LICENSE` head → "MIT
   License / Copyright (c) 2024 Anastasia Labs"; `manifest/contracts.jsonl` CC-0089 row →
   ID CC-0089, `"Script purpose": "Spending"`, `"Resource type": "Design-pattern reference"`.
10. Campaign ledgers (read-only greps, disclosure above): coverage.jsonl CU-089 rows ×5
    (adabasic: sha `e7fe97da…`, lane `w1-cu-089-adabasic`, parse_exit 1, review "REVISE (W1
    round 1) — corrections applied; round-2 re-review queued"); review-log.jsonl w1-r1
    CU-089 rows (adabasic REVISE, a6_confirmed true, reviewer qwen-…; pascard ACCEPT);
    units.jsonl/catalogue-map.jsonl CC-0089 (license MIT, category "Validity interval"); STATUS.md:39–40
    S-3 adoption line.
11. Precedent/census reads: CU-017 `.abas` :24,:48,:57,:63,:65 (unreferenced probe DIM +
    quoted-REJECT ladder); CU-086 `.abas:8` (`' purpose: spending`); FC05 `port.abas` :20–27
    (pre-lock MATCH/WHEN/WITH forms — DON'Ts); FC00 `port.abas:2` (dotted TARGET — DON'T);
    purpose-token census (34 `.abas`: zero `none` remain); reviewer-token census
    (`grep -h "^' reviewer:" …/*.abas | sort | uniq -c` → 34× `queued`).
12. Artifact hygiene: `file` → ASCII text; tab grep → none; trailing-whitespace grep → none;
    `REM`/`*>`/`//` grep → 0; CRLF count → 0; `awk length>80` → only :6 (81 chars, the
    64-hex sha line); `xxd` tail → `END CONTRACT\n`; byte-print of lines 8/11/12.
13. No writes outside this dossier (REVIEW.md + SHA256SUMS only); no `dune build`/`make`; no
    corpus code executed; no ledger modified; no branch switch.

## Not checked (explicitly)

- No build was run (forbidden); the prebuilt binary was used with the freshness chain in
  check 7. The route never reaches type-checking of `DIM … AS PosixTime` — its sanction is
  authority-based (§2), which is the A6 regime; the probe's runtime rejection semantics
  (LD-A3 infinite-bound failure) are cited from the authority, not executed.
- Upstream GitHub fetch of repo/commit not performed (no network); the pin is verified
  against the corpus snapshot, the ask's record, the ledgers, and the file hash.
- Sibling-language CU-089 artifacts (cabol/cardalog/karda/pascard) were not audited — out of
  scope for this per-artifact review; the revise commit's changes to them were observed only
  at diff/section level as unit context for R2-5, and no claim of theirs is credited as proof
  for this verdict.
- The revise-lane work orders are not in the repo; attribution of the two-line edit to the
  round-1 dossier's instructions rests on the diff matching the dossier's exact correction
  texts verbatim — flagged as inference, though a byte-exact one.
- Whether the controller batches R2-2 at the integration gate (their decision; exact
  correction supplied).
- Translator self-report: not in the repo, not requested, not reconstructed (bias control).
- waves/W1-selection.md not re-read this round (round 1 verified :65/:108; SOURCE.md's
  citation of it is controller prose and no artifact claim depends on it).
- Whether the replaced qwen-attributed round-2 dossier at this path was fully
  machine-generated before the quota cutoff or partly post-processed was not investigated;
  its bytes are preserved by hash above and this review supersedes it regardless.
