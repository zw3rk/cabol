# W7 round-2 FINAL re-review — CU-236-pyscc-prototype-example × adabasic

**Verdict: ACCEPT** (zero blocking findings in all six rubric classes; recorded state
**accepted-pending-route** — a6_confirmed and the pre-lock route rejects the locked surface,
as it rejects the locked fixture itself). Final at this round per the ask's verdict law.
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance
was exhausted (CLAUDE.md); W7 review round 2, the campaign's second and final revise round
(plan T-21/L-5). Reviewer is not the author lane (`w7-cu-0236-adabasic`) nor the r1 revise
lane.
**Date:** 2026-09-30 (review session). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.abas`
(sha256 `ff6cfd0f78dc608200f02241d550e8b6fb15ddfafa0c418b0d44bf51d80234a7`, verified this
session with `shasum -a 256` — matches the ask's pin and coverage.jsonl:768).

## Verdict header line

`CU-236-pyscc-prototype-example adabasic r2 GLM-5.3 ACCEPT a6_confirmed (accepted-pending-route)`

## Source of record

`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/pyscc/252a1e091b03/examples/real_sc.py`
— read in full (14 lines), sha256 verified `117a7bbd711281bd8c3213a8b54e832fa832dd1d76ebd08597d2f4716bd686b2`
(expected per ask and units.jsonl:157; match). Never executed. The whole contract:
`CancelDatum(PlutusData)` CONSTR_ID 0 with one field `pubkeyhash: bytes` (real_sc.py:4-6),
`CancelRedeemer(PlutusData)` CONSTR_ID 0 with no fields (:9-10), and
`validator(datum, redeemer, context)` whose entire policy is
`any(datum.pubkeyhash == s.value for s in context.tx_info.signatories)` (:13-14).

## Round-1 corrections verified on the current bytes

- **F-1 (r1 REVISE driver, the V1-suffixed type position): applied-exactly.** The r1
  correction prescribed: `USES CancelDatumV1` stays; write
  `    DIM SpendDatum AS CancelDatum = Ctx.Datum` and
  `    REQUIRE SpendDatum.PubKeyHash IN Ctx.Signers`. The current bytes carry exactly those
  three elements (.abas:58, :62, :66 — names identical to the prescription, including the
  exact local name `SpendDatum`). `git diff 0851e64b7 0a6db8879 -- <unit dir>` shows the
  whole .abas delta is three hunks: banner line 39's local-name reference
  (`CancelDatum` → `SpendDatum`), body line 62 (`DIM CancelDatum AS CancelDatumV1` →
  `DIM SpendDatum AS CancelDatum`), body line 66 (`REQUIRE CancelDatum.PubKeyHash` →
  `REQUIRE SpendDatum.PubKeyHash`). No other change to the file: header untouched,
  `USES` line untouched, line count preserved (the recorded diagnostic position 57:1 still
  matches the current bytes — line 57 is `TARGET PlutusV3`). The banner-reference update is
  the only collateral edit and is exactly what coherence requires (line 39 now reads
  "the decoded local SpendDatum (ABA-07)").
- **r1 N-1 (reviewer-field parenthetical): unchanged, still non-blocking, and explicitly
  correct this round.** The ask instructs that queued-plus-prose on unaccepted artifacts is
  the correct form for this round; the field still leads with `queued` (.abas:12) and is
  controller-filled only after acceptance (ABA-24(1)).
- **r1 N-2 (VERIFICATION.md diagnostic prefix truncation dropping the final word "name"):
  unchanged, still non-blocking.** VERIFICATION.md:32 still ends the logged string at
  "dotted target " (trailing space, final word dropped); path, line:column, error code,
  exit, and mechanical state are exact against my own reproduction. coverage.jsonl:768
  carries the complete diagnostic including "name", so the ledger record is complete.

## Six scored classes (fresh eyes — the r1 verdict does not carry)

### 1. Fidelity (blocking) — no finding

The source has exactly one policy-bearing element: membership of the datum's raw key-hash
bytes among the transaction signatories' key-hash bytes. The artifact renders it as
`REQUIRE SpendDatum.PubKeyHash IN Ctx.Signers` (.abas:66) — typed membership per ABA-15,
field access through the decoded local per ABA-09, exactly the CU-148 precedent's rendering
of the same policy shape (`REQUIRE SpendDatum.Owner IN Ctx.Signers`, CU-148 .abas:39,
pilot r1 ACCEPT, re-read in full this session). No literal, branch, operator, or state
transition of the source is missing, altered, or inverted — there are no others: the source
has no deadlines, amounts, mints, or redeemer inspection (full read this session; the
LIMITATIONS claim to that effect, adabasic §5 line 33, is accurate).

Deviations are all recorded, none silent (LIMITATIONS.md adabasic §, lines 29-33):

- Datum/redeemer CONSTR_ID-0 tag not spellable on the locked surface (ABA-20) — §1-2
  (lines 29-30), including the honest direction statement: on the malformed-redeemer input
  class the artifact is slightly weaker than the source.
- Raw-bytes equality (`pubkeyhash == s.value`) rendered as typed membership — §3 (line 31),
  with the correct observation that `Ctx.Signers` is `LIST OF PaymentKeyHash` (style guide
  ABA-08, sections/adabasic.md:147) and pyscc's signatories are `List[PubKeyHash]` each
  wrapping `value: bytes` (prelude.py:14-15, :185 — both verified this session by reading
  the pinned file).
- Net acceptance relation stated per ABA-22 (§4, line 32): "neither weaker nor stronger —
  both accept a spend exactly when the datum's pubkey hash is among the transaction
  signatories, except for the redeemer-tag class in limitation 2." Re-derived myself: a
  missing/malformed datum fails the pyscc typed decode and fails the artifact's `DIM`
  decode (Phase 8 LD-A3: "No partly decoded datum reaches the following policy" — verified
  present in the authority HTML this session); a wrong-length key hash fails the source via
  `any(...) == False` and fails the artifact at typed membership; the only divergence is
  the recorded redeemer-tag class. The claim holds.
- Purpose: the source never names a purpose; `purpose: spending` is inferred from the
  datum-bearing three-parameter signature and disclosed in the artifact header (.abas:8),
  banner (.abas:25-31), SOURCE.md (adabasic §, line 33), and LIMITATIONS (adabasic §, line
  35). Grounding verified by my own reads: pyscc's prelude carries `Spending` in its
  ScriptPurpose union (prelude.py:150-151, union at :162) and `ScriptContext` carries a
  `purpose` field (:191-193). Per the ask's W7 note I judge the disclosure, not the
  inference — the disclosure is complete and consistent across all four records.

### 2. Surface legality (blocking) — no finding

Every construct in the artifact body appears verbatim in the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas`, sha256 re-verified this session,
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matches the style-guide
pin at sections/adabasic.md:8-9): `CONTRACT`/`TARGET PlutusV3`/`USES <module>`/`VALIDATOR
<Name>`/`    SPENDING CONTEXT Ctx`/`    DIM … AS … = Ctx.Datum`/apostrophe comments/
`    REQUIRE … IN Ctx.Signers`/`    ACCEPT`/`END VALIDATOR`/`END CONTRACT` (.abas:56-70 vs
fixture:1-15). The corrected DIM is the fixture's own shape (fixture:7 `DIM ClaimDatum AS
VestingDatum = Ctx.Datum`; ABA-07). Byte-level hygiene: ASCII only, no tabs or control
characters (portable `LC_ALL=C grep -n '[[:cntrl:]]'` → no match; non-ASCII scan → no
match), no trailing whitespace, four-space indent, one statement per line, apostrophe-only
comments. No `*>`, no Pascal/Prolog/C comment forms, no pre-lock `WITH`/`MATCH`/
`TRANSACTION_*`/`SELECT CASE` syntax (the string "SELECT CASE" occurs once, inside an
apostrophe comment as prose, .abas:45), no cross-language leakage, no invented syntax
(ABA-19 one-surface law holds; FAM-1 "no silent compatibility mode" verified present in
the authority HTML). Route behavior was not used as the legality test — judged by sanction
(class 6 and A6 below).

### 3. Idiomaticity (quality) — no finding (F-1 fixed)

The r1 deviation is gone: `DIM SpendDatum AS CancelDatum` (.abas:62) follows the fixture
convention module `<T>V1`, DIM type `<T>` (`USES CancelDatumV1` .abas:58 / type
`CancelDatum` .abas:62 — exactly fixture:3+7 and CU-148:15+19). The local name `SpendDatum`
is a distinct PascalCase local (ABA-17), non-homonymous with the schema type as the r1
correction required, and attested in the campaign (W7 sibling CU-231 .abas:78 `DIM
SpendDatum AS BeneficiaryDatum`). Fresh campaign-wide sweeps this session:
`grep -rn 'AS [A-Za-z0-9_]*V1\b' --include='*.abas' examples/corpus-idiomatic/` → zero hits
(the r1 single outlier — this artifact — is eliminated; the pattern was sanity-tested
first against a synthetic `DIM X AS FooV1` line and matched), and `grep -rn '    DIM '` →
91 hits, all module-XV1/type-X convention (CU-234 `DIM Listing AS ListingDatum`, CU-116,
CU-045, CU-005 …). Layout matches the house style: rationale comment before the REQUIRE
(ABA-10, .abas:64-65), explicit ACCEPT (ABA-05, .abas:68), four-space indent per ABA-18,
banner prose coherently updated to the corrected names (.abas:39). The artifact now reads
exactly like the FC01/CU-148 family: decode datum → REQUIRE membership → ACCEPT.

### 4. Honesty (blocking) — no REJECT-grade finding

Every auditable claim in SOURCE.md / LIMITATIONS.md / the artifact banner was tested against
reality this session; none failed:

- Both sha256s verified by me (artifact `ff6cfd0f…34a7`, source `117a7bbd…86b2`) — match
  ask, header, and coverage.jsonl:768.
- pyscc grounding cites all check out in the pinned tree by my own reads: `PubKeyHash`
  wrapping `value: bytes` at prelude.py:14-15; `Spending` at :150-151 (ScriptPurpose union
  at :162; ScriptContext `purpose` field at :191-193); `signatories: List[PubKeyHash]` at
  :185; the pre-V3 11-field `TxInfo` at :177-188; README.md:1-9 carries both quoted phrases
  ("prototypical implementation of smart contracts for Cardano", "a PoC and not ready for
  use"). real_sc.py line refs (:4-6, :9-10, :13-14, :14) exact.
- License claim audited: no LICENSE/COPYING file exists anywhere in the pinned pyscc tree
  (unbounded `find … -iname '*license*' -o -iname '*copying*'` → no output; root `ls | grep
  -i` → no match), so `license: unknown` is not just verbatim but factually accurate; the
  W7 user-ruling promotion is disclosed in LIMITATIONS (adabasic §, line 35) rather than
  invented or upgraded — judged as disclosure per the ask's W7 note.
- The CU-148 precedent claims check out by my own re-read: same policy shape, same
  module/type/local naming pattern now mirrored, and CU-148 indeed uses no redeemer CASE
  for its unit redeemer.
- "Parse route NOT run [by the lane]" is consistent with VERIFICATION.md being the
  controller's run, which I reproduced independently (class 6). No fabricated data.

Two disclosure-precision notes, both non-blocking (neither overstates fidelity, omits a
limitation, or fabricates data):

- **N-2 (carried from r1, unchanged):** VERIFICATION.md:32's logged diagnostic string drops
  the final word "name" — a prefix truncation with a trailing space. Path, line:column,
  error code, exit, and mechanical state are exact against my own reproduction, and
  coverage.jsonl:768 carries the complete string; the A5/A6 evidence is intact.
- **N-3 (new this round, minor):** LIMITATIONS.md adabasic line 35 attributes the promotion
  to "(post-acceptance follow-up, user license rulings 2026-09-30)". The authoritative
  records show two distinct decisions: the license promotion ruling was 2026-09-22/23
  (directive 'all' — dispositions.jsonl:109 `deciding_rule`, units.jsonl:157 "PROMOTED
  2026-09-23"), and 2026-09-30 was the T-28 makeup-wave decision that directed translation
  of all 15 open-obligation rows (dispositions.jsonl:109 `t28_resolution`;
  W7-makeup-selection.md:5-11 — the 2026-09-30 "user rulings" were for the 12 newly
  promoted rows, of which CC-0236 is not one). The disclosure's substance — a user-ruled
  promotion, empty corpus license record, license recorded verbatim as `unknown`, never
  invented or upgraded — is accurate and fully verifiable in the ledger; only the ruling-day
  attribution in the parenthetical is imprecise. Controller-assembled note; precision nit,
  not scored.

### 5. License/provenance (blocking) — no finding

All twelve header fields present and correct (.abas:1-12): unit-id, corpus-row CC-0236,
repo OpShin/pyscc, pin 252a1e091b03785ac0d8240fabcdf6bee8020246, path examples/real_sc.py,
source sha256 (verified), license `unknown` (verbatim and factually accurate; see class 4),
base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f, date 2026-09-30, lane
`w7-cu-0236-adabasic` (matches coverage.jsonl:768), reviewer `queued` (+parenthetical,
N-1). The ask instructs that queued-plus-prose is correct for this round on unaccepted
artifacts; ABA-24(1) bars self-fill and the field still leads with `queued`. Header key
set/order/spelling is byte-identical to the accepted CU-148 precedent (CU-148 .abas:1-12).
The ledger records the r1 review (review-log.jsonl:963: REVISE, a6_confirmed true,
"revise lane queued per L-5") and the r2 review is recorded by the controller per A12 on
acceptance. The W7 license-ruling promotion is disclosed (LIMITATIONS adabasic §, line 35;
see N-3 for the date-precision nit) and the underlying license question is not a per-cell
defect per the ask's W7 note.

### 6. Parse evidence (blocking) — no finding

VERIFICATION.md (adabasic §, lines 29-32) records the command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. I reproduced the gate myself from the
campaign root with the ask's exact command form:
`_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.abas`
→ **exit 1**, `examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.abas:57:1:
[ABAS-E2101] TARGET requires a dotted target name`. Artifact line 57 is `TARGET PlutusV3`
on the current bytes — the recorded line number is not stale (the r1→r2 revision preserved
the line count; the three-hunk delta is line-for-line). The locked fixture draws the
identical `[ABAS-E2101]` rejection at its own line 2 under the same binary
(`_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
→ exit 1, `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target
name` — reproduced this session), proving the rejection is the pre-lock route, not an
artifact defect, exactly as the style guide records (sections/adabasic.md:29-33). N-2
truncation note applies to the logged string only.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is sanctioned by
the locked fixture / Phase 8 authority / style guide (class 2): the corrected DIM naming
sits inside the sanctioned `DIM <local> AS <type> = <expr>` form (fixture:7, ABA-07) with
the campaign-uniform module-XV1/type-X naming; the route's rejection is at the
fixture-identical `TARGET PlutusV3` line. (b) The parse failure is reproduced by me and
logged (VERIFICATION.md adabasic § + coverage.jsonl:768), and the locked fixture itself
fails identically under the same route. Verdict law: ACCEPT with a6_confirmed and the route
rejecting → recorded state **accepted-pending-route**.

## Checks run (exact commands, this session)

1. `shasum -a 256` on the artifact, the corpus source, and the locked fixture →
   `ff6cfd0f…34a7` / `117a7bbd…86b2` / `964b9604…49d9`, all match (artifact matches the
   ask's pin and coverage.jsonl:768; fixture matches the style-guide pin).
2. `_build/install/default/bin/adabasic parse <artifact>` (from
   `/Users/angerman/Projects/zw3rk/cabol`, the ask's exact command form) → exit 1,
   `…CU-236-pyscc-prototype-example.abas:57:1: [ABAS-E2101] TARGET requires a dotted target name`.
3. Same binary on the locked fixture → exit 1,
   `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`.
4. `git log --oneline -5 -- <artifact>` → author commit `0851e64b7` (135 makeup-wave
   artifacts), revise commit `0a6db8879` (revise r1 applied, 31/31 lanes).
5. `git diff 0851e64b7 0a6db8879 -- examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/`
   → the exact three-hunk .abas delta quoted above (plus .cabol and VERIFICATION.md deltas
   belonging to sibling cells).
6. Full reads: the artifact (71 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   real_sc.py (14 lines), sections/adabasic.md (all 413 lines), the locked fixture, CU-148
   .abas (header + body), r1 REVIEW.md, REVIEW-RUBRIC.md, W7-makeup-selection.md.
7. pyscc grounding reads (pinned tree, read-only): prelude.py:1-30 and :140-200 (PubKeyHash
   :14-15; Spending :150-151; union :162; 11-field TxInfo :177-188; signatories :185;
   ScriptContext :191-193), README.md:1-12; unbounded `find` for LICENSE/COPYING → none.
8. Surveys: `grep -rn 'AS [A-Za-z0-9_]*V1\b' --include='*.abas' examples/corpus-idiomatic/`
   → zero hits (pattern sanity-tested first against a synthetic V1-type line and matched);
   `grep -rn '    DIM '` → 91 hits, convention unanimous; forbidden-marker grep
   (`\*>|WITH |MATCH |TRANSACTION_|SELECT CASE|CONST |FOR EACH|IMPORT |{|\(\*|//|^%`) →
   sole hit is prose inside an apostrophe comment (.abas:45).
9. Hygiene: portable `LC_ALL=C grep -n '[[:cntrl:]]'` (tabs/control chars) and non-ASCII
   scan (both no match); trailing-whitespace grep (no match); awk max line length (81 at
   line 6, the source-sha256 header token — same width as CU-148's identical token line;
   no AdaBasic column law exists).
10. Phase 8 authority grep (PHASE8-DESIGN-ACTIONS.html): LD-A3 "apostrophe and REM
    comments … rejects CABOL", "No partly decoded datum reaches the following policy",
    typed-membership wording; FAM-1 "no silent compatibility mode"; FAM-2 "never hashes a
    label to invent an identity" — all present.
11. Ledger cross-checks (read-only): coverage.jsonl:766-770 (this unit's five rows;
    adabasic row 768 = sha/state/diagnostic/lane as described), units.jsonl:157 (license
    unknown, PROMOTED 2026-09-23 'all' directive), review-log.jsonl:963-967 (r1 verdicts:
    adabasic/cabol REVISE, pascard/karda/cardalog ACCEPT), dispositions.jsonl:109
    (t28_resolution makeup wave 2026-09-30; deciding_rule promotion 2026-09-22/23).
12. FC00-FC07 canonical-example directory census (`ls examples/family/contracts/*/adabasic/`)
    — all present as the style guide cites them.

## What I did NOT check

- No dune/make build was run (forbidden by the ask). The pre-installed
  `_build/install/default/bin/adabasic` binary was used as-is; whether it is bit-identical
  to a base-commit build is not verifiable without building. Mitigation: the locked fixture
  draws the identical rejection under this binary, matching the style guide's recorded
  baseline-route behavior — the evidence class A6 relies on.
- I did not run `dune exec adabasic -- parse <artifact>` (the VERIFICATION.md-quoted
  command form) — only the ask's prescribed snapshot-binary form, to avoid any build
  invocation. The two forms name the same binary path.
- Controller-process claims I cannot observe ("5/5 provenance_ok", ledger write mechanics,
  the W7 selection/ruling process itself) were not verified beyond the read-only ledger
  cross-checks listed above; campaign ledgers were read read-only, never touched.
- No corpus code was executed; pyscc sources were read textually only.
- The sibling-language artifacts of this unit (.cabol/.pascard/.karda/.clog) were not
  reviewed as cells — separate r1/r2 verdicts (r1: pascard/karda/cardalog ACCEPT, cabol
  REVISE). Their LIMITATIONS sections were read only as unit-level context for disclosure
  consistency (the ask's unit-level posture rule); the pascard-vs-adabasic route-behavior
  divergence (parsed-clean vs rejected-route) is a reconciliation item about the pre-lock
  route, not a policy-posture divergence between the languages.
- Whether pyscc's runtime enforces the annotated CancelRedeemer constructor on an unread
  redeemer is not determinable from the pinned file — LIMITATIONS flags exactly this
  uncertainty; I concur and note it does not change the recorded net relation.
- The translator's and revise-lane's self-reports were neither requested nor reconstructed
  (bias control, plan §9); SOURCE.md/LIMITATIONS.md were audited as controller-assembled
  claims, none credited as proof.
- FC00-FC07 example files were listed and relied on via the style guide's citations of
  them, but not re-read line-by-line this session; no FC-specific form is needed by this
  artifact, so no finding turns on them.

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was
exhausted (CLAUDE.md); W7 review round 2 (campaign plan T-21/L-5), the final revise round.
Reviewer is not the author lane (`w7-cu-0236-adabasic`) nor the r1 revise lane.
