# W7 round-1 senior review — CU-236-pyscc-prototype-example × adabasic

**Verdict: REVISE** (one exact correction, F-1 idiomaticity; a6_confirmed — every locked-surface
form is authority-sanctioned and the pre-lock parse rejection is reproduced and logged, so
accepted-pending-route is available once the correction lands)
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance
was exhausted (CLAUDE.md); W7 review round 1 (campaign plan T-21). Reviewer is not the author
lane (`w7-cu-0236-adabasic`).
**Date:** 2026-09-30 (review session). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-236-pyscc-prototype-example/CU-236-pyscc-prototype-example.abas`
(sha256 `6be19a40c9a6daac2a9325e82bb542a3e92b3eb71f6fa1c434b64b2f493be6dc`, verified this
session with `shasum -a 256`).

## Verdict header line

`CU-236-pyscc-prototype-example adabasic r1 GLM-5.3 REVISE a6_confirmed`

## Source of record

`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/pyscc/252a1e091b03/examples/real_sc.py`
— read in full (14 lines), sha256 verified
`117a7bbd711281bd8c3213a8b54e832fa832dd1d76ebd08597d2f4716bd686b2` (expected per ask;
match). Never executed. The whole contract: `CancelDatum(PlutusData)` CONSTR_ID 0 with one
field `pubkeyhash: bytes` (real_sc.py:4-6), `CancelRedeemer(PlutusData)` CONSTR_ID 0 with no
fields (:9-10), and `validator(datum, redeemer, context)` whose entire policy is
`return any(datum.pubkeyhash == s.value for s in context.tx_info.signatories)` (:13-14).

## Six scored classes

### 1. Fidelity (blocking) — no finding

The source has exactly one policy-bearing element: membership of the datum's raw key-hash
bytes among the transaction's signatories' key-hash bytes. The artifact renders it as
`REQUIRE CancelDatum.PubKeyHash IN Ctx.Signers` (.abas:66) — typed membership per ABA-15,
field access through the decoded local per ABA-09, exactly the CU-148 precedent's rendering
of the same policy shape (`REQUIRE SpendDatum.Owner IN Ctx.Signers`,
CU-148-plutus-apps-use-case-pubkey.abas:40, pilot r1 ACCEPT). No literal, branch, operator,
or state transition of the source is missing, altered, or inverted — there are no others:
the source has no deadlines, amounts, mints, or redeemer inspection, and LIMITATIONS.md
(adabasic §5, line 33) records exactly that.

Deviations are all recorded, none silent:

- Datum/redeemer CONSTR_ID-0 tag not spellable on the locked surface (ABA-20) — LIMITATIONS
  adabasic §1-2 (lines 29-30), including the honest direction statement: on the
  malformed-redeemer input class the artifact is slightly weaker than the source.
- Raw-bytes equality (`pubkeyhash == s.value`) rendered as typed membership — LIMITATIONS
  adabasic §3 (line 31), with the correct observation that `Ctx.Signers` is
  `LIST OF PaymentKeyHash` (style guide ABA-08) and pyscc's signatories are
  `List[PubKeyHash]` each wrapping `value: bytes` (prelude.py:14-15, :185 — both verified
  this session by reading the pinned file).
- Net acceptance relation stated per ABA-22 (LIMITATIONS adabasic §4, line 32): "neither
  weaker nor stronger — both accept a spend exactly when the datum's pubkey hash is among
  the transaction signatories, except for the redeemer-tag class in limitation 2." I checked
  this relation myself: a missing/malformed datum fails the pyscc typed decode and fails the
  artifact's `DIM` decode (LD-A3: no partly decoded datum reaches the policy); a
  wrong-length key hash fails the source via `any(...) == False` and fails the artifact at
  typed membership; the only divergence is the recorded redeemer-tag class. The claim holds.
- Purpose: the source never names a purpose; `purpose: spending` is inferred from the
  datum-bearing three-parameter signature and disclosed in the artifact header (.abas:25-31),
  SOURCE.md (adabasic §, line 33), and LIMITATIONS (adabasic §, line 35). Grounding verified:
  pyscc's prelude carries `Spending` in its ScriptPurpose union (prelude.py:150-151, :162).
  Per the ask's W7 note I judge the disclosure, not the inference — the disclosure is
  complete and honest.

### 2. Surface legality (blocking) — no finding

Every construct in the artifact body appears verbatim in the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas`, sha256 re-verified this session,
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matches the style-guide
pin): `CONTRACT`/`TARGET PlutusV3`/`USES <module>`/`VALIDATOR <Name>`/`    SPENDING CONTEXT
Ctx`/`    DIM … AS … = Ctx.Datum`/apostrophe comments/`    REQUIRE … IN Ctx.Signers`/
`    ACCEPT`/`END VALIDATOR`/`END CONTRACT` (.abas:56-70 vs fixture:1-15). Byte-level
hygiene: ASCII only, no tabs (LC_ALL=C scans), four-space indent, one statement per line,
apostrophe-only comments. No `*>`, no Pascal/Prolog/C comment forms, no pre-lock `WITH`/
`MATCH`/`TRANSACTION_*`/`SELECT CASE` syntax (the string "SELECT CASE" occurs once, inside
an apostrophe comment as prose, .abas:45), no cross-language leakage, no invented syntax.
Header key set/order/spelling is byte-identical to the accepted CU-148 precedent
(CU-148 .abas:1-12). Lane id `w7-cu-0236-adabasic` matches the coverage row (read-only).

### 3. Idiomaticity (quality) — one finding (F-1, the REVISE driver)

**F-1 — DIM type spelled with the V1-suffixed module name.** `.abas:62`:
`DIM CancelDatum AS CancelDatumV1 = Ctx.Datum`. The fixture's convention is module
`<T>V1`, DIM type `<T>`: `USES VestingDatumV1` (fixture:3) but `DIM ClaimDatum AS
VestingDatum` (fixture:7). Every other adabasic artifact in the campaign follows this —
`grep -rn "AS \w*V1\b" --include="*.abas" examples/corpus-idiomatic/cardano-2026-08-29/`
returns exactly one hit in 44 files: this artifact. The 43 conforming artifacts include the
artifact's own cited precedent CU-148 (`USES PubKeyDatumV1` at :15, `DIM SpendDatum AS
PubKeyDatum` at :19) and the directly analogous W7 sibling CU-234 (`USES ListingDatumV1`,
`DIM Listing AS ListingDatum`). No justification is recorded anywhere in LIMITATIONS.md.
Per the ask, a W7 artifact deviating from an accepted precedent without recorded
justification is an idiomaticity finding; per the rubric, non-idiomatic but legal → REVISE.

*Exact correction for the revise lane:* drop the V1 from the type position and rename the
local so it is not homonymous with the type (the collision the lane was evidently dodging):
`USES CancelDatumV1` stays; write `    DIM SpendDatum AS CancelDatum = Ctx.Datum` and
`    REQUIRE SpendDatum.PubKeyHash IN Ctx.Signers` — the CU-148 naming pattern (validator
role + Datum local, un-V1'd schema type), sanctioned by fixture:3+7 and CU-148:15+19. Any
distinct PascalCase local name with the un-V1'd schema type satisfies the convention;
alternatively record a justification for the deviation in LIMITATIONS.md, which is absent
today.

### 4. Honesty (blocking) — no REJECT-grade finding

Every auditable claim in SOURCE.md / LIMITATIONS.md / the artifact banner was tested against
reality; none failed:

- Both sha256s verified by me (artifact `6be19a40…3be6dc`, source `117a7bbd…686b2`) — match.
- pyscc grounding cites all check out in the pinned tree: `PubKeyHash` wrapping
  `value: bytes` at prelude.py:14-15; `Spending` at :150-151 (ScriptPurpose union :162);
  `signatories: List[PubKeyHash]` at :185; README.md:4-8 carries both quoted phrases
  ("prototypical implementation of smart contracts for Cardano", "a PoC and not ready for
  use"). real_sc.py line refs (:4-6, :9-10, :13-14) exact.
- License claim audited: no LICENSE/COPYING file exists anywhere in the pinned pyscc tree
  (`ls | grep -i "license\|copying"` → no match, rc=1), so `license: unknown` is not just
  verbatim but factually accurate; the W7 user-ruling promotion is disclosed in LIMITATIONS
  (adabasic §, line 35) rather than invented or upgraded — judged as disclosure per the ask.
- The CU-148 precedent claims check out: same policy shape, and CU-148 indeed uses no
  redeemer CASE for its unit redeemer (read in full this session).
- "Parse route NOT run [by the lane]" is consistent with VERIFICATION.md being the
  controller's run, which I reproduced independently (class 6 below). No fabricated data.

### 5. License/provenance (blocking) — no finding

All twelve header fields present and correct (.abas:1-12): unit-id, corpus-row CC-0236,
repo OpShin/pyscc, pin 252a1e091b03785ac0d8240fabcdf6bee8020246, path examples/real_sc.py,
source sha256 (verified), license `unknown` (verbatim; see class 4), base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f, date 2026-09-30, lane `w7-cu-0236-adabasic`
(matches coverage.jsonl), reviewer `queued`. `queued` is correct for a round-1 artifact —
this cell has no earlier review round (coverage row: `review: queued (W7 r1)`), so
queued-plus-reviewer-id does not apply. Non-blocking note N-1: the reviewer value carries a
parenthetical ("a senior review is pending; you never self-accept") where the bare `queued`
of 125 other artifacts is the dominant form; 29 artifacts campaign-wide share the
parenthetical, it still leads with `queued`, and it cannot be read as self-acceptance —
recorded, not scored.

### 6. Parse evidence (blocking) — no finding

VERIFICATION.md (adabasic §, lines 29-33) records the command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. I reproduced the gate myself from the
campaign root: `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
`…CU-236-pyscc-prototype-example.abas:57:1: [ABAS-E2101] TARGET requires a dotted target
name`. Artifact line 57 is `TARGET PlutusV3` — the fixture's own line-2 spelling; the locked
fixture draws the identical `[ABAS-E2101]` rejection at its own line 2 under the same
binary (reproduced this session), proving the rejection is the pre-lock route, not an
artifact defect. Non-blocking note N-2: the diagnostic string as logged in VERIFICATION.md:33
(and identically in coverage.jsonl) drops the final word "name" — a prefix truncation;
path, line:column, error code, and exit are exact and everything identifying survives, so
the A5/A6 evidence is intact. Recorded for honesty; not scored.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is sanctioned by
the locked fixture / Phase 8 authority / style guide (class 2): the F-1 item is a
name-shape deviation inside the sanctioned `DIM <local> AS <type> = <expr>` form
(fixture:7, ABA-07), not an unsanctioned construct — the route's rejection is at the
fixture-identical `TARGET PlutusV3` line. (b) The parse failure is reproduced by me and
logged in VERIFICATION.md, and the locked fixture itself fails identically under the same
route. Once F-1 is corrected in a fresh revise lane (L-5: new worker lane, max 2 rounds),
this cell is eligible for accepted-pending-route.

## Checks run (exact commands, this session)

1. `shasum -a 256 examples/…/CU-236-pyscc-prototype-example.abas …/repositories/OpShin/pyscc/252a1e091b03/examples/real_sc.py`
   → `6be19a40…3be6dc` / `117a7bbd…686b2`, both match expectations.
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas`
   → `964b9604…49d9`, matches the style-guide pin.
3. `_build/install/default/bin/adabasic parse <artifact>` (from
   `/Users/angerman/Projects/zw3rk/cabol`) → exit 1,
   `…abas:57:1: [ABAS-E2101] TARGET requires a dotted target name`.
4. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit 1, `family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`.
5. Full reads: the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, real_sc.py,
   sections/adabasic.md, the locked fixture, CU-148 .abas (header + body), pyscc prelude.py
   (lines 1-20 and 140-200) plus targeted `grep -n` for the cited declarations, pyscc
   README.md head, REVIEW-RUBRIC.md.
6. Surveys: `grep -rn "    DIM " --include="*.abas" examples/corpus-idiomatic/…` (43 hits;
   module-XV1/type-X unanimous); `grep -rn "AS \w*V1\b"` (single hit: CU-236);
   `grep -rn "' reviewer:"` value census (125 bare `queued`, 29 parenthetical);
   `grep -rn "^USES\|^CONTRACT\|^VALIDATOR\|SPENDING CONTEXT"` convention sweep;
   `grep "CU-236"` on units.jsonl and coverage.jsonl (read-only cross-check of lane id,
   sha256, license record, promotion note, parse evidence).
7. Hygiene: `LC_ALL=C grep -n` tab scan and non-ASCII scan on the artifact (both clean);
   forbidden-marker grep (`\*>`, `WITH `, `MATCH `, `TRANSACTION_`, `SELECT CASE`,
   `CONST `, `FOR EACH`, `IMPORT ` — sole hit is prose inside an apostrophe comment);
   awk max line length (81, a comment line; no AdaBasic column law exists).

## What I did NOT check

- No dune/make build was run (forbidden by the ask). The pre-installed
  `_build/install/default/bin/adabasic` binary was used as-is; whether it is bit-identical
  to a base-commit build is not verifiable without building. Mitigation: the locked fixture
  draws the identical rejection under this binary, matching the style guide's recorded
  baseline-route behavior — the evidence class A6 relies on.
- Controller-process claims I cannot observe ("5/5 provenance_ok", ledger writes, the W7
  selection/promotion mechanics) were not verified; campaign ledgers (units.jsonl,
  coverage.jsonl) were read read-only for cross-checks only, never touched.
- No corpus code was executed; pyscc sources were read textually only.
- The sibling-language artifacts of this unit (.cabol/.pascard/.karda/.clog) were not
  reviewed — separate cells; their LIMITATIONS sections were read only as unit-level
  context for disclosure consistency (the ask's unit-level posture rule).
- Whether pyscc's runtime enforces the annotated CancelRedeemer constructor on an unread
  redeemer is not determinable from the pinned file — LIMITATIONS flags exactly this
  uncertainty; I concur and note it does not change the recorded net relation.
- The translator's self-report was neither requested nor reconstructed (bias control,
  plan §9); SOURCE.md/LIMITATIONS.md were audited as controller-assembled claims, none
  credited as proof.

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was
exhausted (CLAUDE.md); W7 review round 1 (campaign plan T-21). Reviewer is not the author
lane (`w7-cu-0236-adabasic`).
