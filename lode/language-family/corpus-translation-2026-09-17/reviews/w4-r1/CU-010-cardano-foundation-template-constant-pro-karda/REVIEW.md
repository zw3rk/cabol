# REVIEW — CU-010-cardano-foundation-template-constant-pro × karda (W4 round 1)

- **Verdict: ACCEPT** (record accepted-pending-route: a6_confirmed and the base-commit route rejects)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the
  Kimi allowance was exhausted. Date 2026-09-28. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W4 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/CU-010-cardano-foundation-template-constant-pro.karda`
  (136 lines, ascii-only, no tabs — perl check below), sha256
  `73739fddcd33e4cbbe3df92e482e1d9324385cecf83e3dfb3ff007792c240483` — matches the ask.
- **Corpus source of record:** `AmmValidator.scala` at pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`,
  sha256 `9ba46ada5205af7ad6c2ccbd32b5e6974009a2b45ffce174514113d099b7320d` — matches the ask; I read
  all 212 lines. Row CC-0010, MIT.

## Rubric classes

### 1. Fidelity — PASS (blocking classes all pass)

Every policy-bearing element of the source is traceable in the artifact's contract text or recorded in
LIMITATIONS.md; I verified each mapping against the source line-by-line:

- **Dual-purpose disposition (honest, not swapped).** The source's class doc (lines 41-46) makes one
  scriptHash both pool spending validator and LP minting policy. The artifact header (`.karda:14-26`,
  `:59-73`) states the spending half as code and keeps the minting half as recorded contract; the
  purpose field reads `spending/minting` and LIMITATIONS.md karda § records "no entry stated or
  exported (CU-084/CU-201/CU-104 disposition)". I verified the no-export precedent is real:
  `CU-084-transaction-level-minting.karda` contains no `imports:` and no `exportValidator` (grep,
  2026-09-28). The rubric's dual-purpose clause is satisfied — the recording is judged and is accurate.
- **Datum.** Source `AmmDatum(r0, r1, lpSupply: BigInt)` (lines 22-27) ↔ artifact `.karda:88-95`
  (tag 0, fields r0/r1/lpSupply in order, arbitrary-precision integers) and the qualified reference
  `AmmDatumV1.AmmDatum` at `.karda:131`.
- **Redeemer dispatch.** `AmmRedeemer` (36-39) and the match (104-111) ↔ header `.karda:28-33` +
  LIMITATIONS "AmmRedeemer dispatch inexpressible … policy is redeemer-blind (KRD-15(4),(6))" — correct
  against the locked fixture, whose policy lambda takes only `[tx;datum]`
  (`test/family/locked_fc01/family_vesting_claim.karda:3`).
- **Deposit contract.** `.karda:101-110` vs source 126-152, formula by formula: x0,x1 > 0 (133);
  lpSupply==0 ⇒ sqrt(x0*x1) (136); else ratio x0*r1 = x1*r0 (138) and min(x0*lpSupply/r0,
  x1*lpSupply/r1) (139-141); lpMinted > 0 (144); continuation datum = (r0+x0, r1+x1, lpSupply+minted)
  (146-151). All exact.
- **Redeem contract.** `.karda:106-110` vs source 154-176: 0 < lp ≤ lpSupply (164-165);
  out0/out1 = lp*r{0,1}/lpSupply (167-168); datum = (r0-out0, r1-out1, lpSupply-lp) (170-175); the
  "no destination checked" note matches the source's own comment (159-162).
- **Swap contract.** `.karda:111-118` vs source 178-208: amountIn > 0 (191); dxAdjusted =
  amountIn*feeNumerator (193); token0-in out = r1*dxAdjusted/(r0*feeDenominator+dxAdjusted) into
  (r0+amountIn, r1-out) and the mirror (196-201); minAmountOut slippage (203); invariant
  newR0*newR1 ≥ r0*r1 (204); lpSupply unchanged (206). All exact.
- **Reserve binding.** `.karda:41-44` and `:118-122` vs source 113-123 with the verbatim strings
  "Pool output must hold r0 of token0" / "…r1 of token1" (210-211) and the drain-protection rationale
  the source itself states at 113-115. Quoted strings verified character-for-character.
- **Mint obligations.** `.karda:59-73` vs source 66-86: script-credential==policyId input scan
  (68-73), inline datum read, unique continuation output with absent/ambiguous rejection (57-63),
  actualDelta = Σ tx.mint.tokens(policyId) (82-84) == lpSupply transition (81), "Mint: LP delta
  mismatch" (85), no invariant in the mint endpoint. Exact.
- **Parameters.** `AmmParams` (13-20, applied at 48) ↔ header `.karda:75-86` + LIMITATIONS
  "not relocated … recorded gap, not … unresolved symbol (KRD-19(3) deviation, CU-006 rationale)". I
  verified CU-006 karda takes the identical posture (`.karda:82-90` of that unit) and that the rule's
  own text supports recording the gap "where datum relocation would change the policy" (karda.md
  KRD-19(3)). The artifact's claim that the parameters' only consumers are the swap fee legs and the
  reserve binding is correct: `params` is unused in handleDeposit, absent from handleRedeem, and used
  at 117/121 (t0/t1) and 193/197/200 (fees).
- **Net acceptance relation.** "Strictly stronger" (`.karda:53-57`, LIMITATIONS karda §) is logically
  correct: the `0b` body accepts the empty set, which is a strict subset of the source's non-empty
  spending acceptance set, and no minting entry exists. Required by KRD-17; stated.
- **No silent simplification found.** Nothing policy-bearing is dropped without record; the karda
  section also correctly does *not* claim a precision gap (Karda integers are arbitrary-precision,
  KRD-12), unlike the cabol sibling — per-language honesty is differentiated, not templated.

### 2. Surface legality — PASS

The artifact's entire used surface is: slash comments, `imports:`PlutusV3`AmmDatumV1;`, the lambda
`ammLogic:{[tx;datum] … 0b };`, the qualified `PlutusV3.spendingValidator[AmmDatumV1.AmmDatum;
ammLogic];`, and two-arg `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
(`.karda:97-136`). Each is fixture-sanctioned (`family_vesting_claim.karda:2-16`) and/or in the Phase 8
frozen extension list — "Freeze `module`, top-level `imports:`, … `constrType`, `cast`,
`spendingValidator`, and `exportValidator`" (PHASE8-DESIGN-ACTIONS.html, Karda bullet, read at the
lines around 1267). `0b` as the lambda result is authority-sanctioned: "`0b` rejects and `1b` becomes
the required V3 Unit success" (authority line 941; also line 1217). There is no minting combinator in
the frozen list — correctly not invented. No pre-lock vocabulary (`plutus: v3`, `on Tag:`, `ctx:`,
percent comments), no dot paths, no dossier algebra, no Unicode glyphs or tabs (perl check), no
cross-language leakage. The route's nonzero exit is baseline evidence, not a defect: the locked
fixture itself fails `karda check` with the identical diagnostic (reproduced below), exactly as
karda.md's Verification note records.

### 3. Idiomaticity — PASS (no corrections)

KRD-01 (locked layer only) ✓; KRD-02 (A1 provenance block as slash comments, all 12 fields in order,
`.karda:1-12`) ✓; KRD-03 (four fixture parts in fixture order, verbatim fixture comment lines reused)
✓; KRD-04 (policy touches only checked values, Boolean result, no hand-decode) ✓; KRD-05 (explicit
two-arg export) ✓; KRD-07 (Boolean-atom terminal result; `0b` under the KRD-17(b) reject-all posture,
precedents CU-006 `.karda:125` and CU-017 `.karda:57`, both read) ✓; KRD-11 (`ammLogic`,
`compiledValidator` lowerCamelCase) ✓; KRD-12 (no identity literals) ✓; KRD-13 (no retired/glyph
syntax) ✓; KRD-14 (datum from imported module, qualified reference, no inline declaration) ✓; KRD-17
(rung (b) chosen with the why on record and the net relation stated in LIMITATIONS) ✓; KRD-19 (lane id
`w4-cu-0010-karda` unit-based; reviewer not self-filled; parameter disposition disclosed in header and
LIMITATIONS) ✓. The artifact mirrors the accepted CU-006 karda conventions (same template family,
same dual-purpose shape, same header structure and net-relation wording) — no unjustified deviation
from accepted precedent found.

### 4. Honesty — PASS

Every testable claim I audited held. Hashes: artifact and source match the ask (shasum run). Line
citations spot-checked exact: :97, :100, :113-115, :116-123, :36-39, :104-111, :126-152, :154-176,
:178-208, :51-63, :66-86, :68-84, :13-20+48, 41-46 — all correct in the source. Rule citations
accurate against karda.md and the authority: KRD-15(2) frozen extension list (verified in the
authority), KRD-15(4)/(5)/(6) gap classes, KRD-17(b), KRD-12, KRD-19(3). Precedent citations verified
real: CU-006 and CU-017 karda `0b` postures (read in full), CU-084 karda no-export (grep), the
CU-011/CU-019/CU-144 `<Name>DatumV1` module convention (imports grep: CrowdfundDatumV1,
FactoryDatumV1, MultiSigDatumV1). The LIMITATIONS uncertainty notes are candid (integer field
spellings unattested, no syntax route run by the lane). The controller-assembled companions make no
overstated fidelity claim for karda. One aggregate controller claim not re-derived: "90/90
provenance_ok" (SOURCE.md) — this lane's provenance is what I re-verified.

### 5. License / provenance — PASS

Artifact header `.karda:1-12` carries all twelve fields with values matching the ask (unit id, CC-0010,
repo, pin, path, source sha256 — independently verified, MIT, base commit, 2026-09-28, lane
`w4-cu-0010-karda`, reviewer). The reviewer field reads `queued (a senior review is pending; you never
self-accept)` — the value is `queued`, not a reviewer id, correct for a first-round artifact; the
parenthetical is the W4 wave-wide form (grep across the 100 karda artifacts: 30 bare `queued`, 69 with
this exact parenthetical, 1 sibling variant), so it is campaign-consistent, not a one-off. SOURCE.md
matches the artifact on every field.

### 6. Parse evidence — PASS (reproduced)

Command I ran from `/Users/angerman/Projects/zw3rk/cabol`:
`_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-010-cardano-foundation-template-constant-pro/CU-010-cardano-foundation-template-constant-pro.karda`
→ **exit 1**, first diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
This reproduces VERIFICATION.md's karda row exactly (exit 1, mechanical state
`parse-rejected-route-prelock`, same diagnostic); VERIFICATION.md states the command was executed via
`_build/install/default/bin/karda`, which is the binary I invoked (`dune exec` itself is forbidden to
me). Cross-check that the rejection is the pre-lock baseline rather than artifact malformation:
`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1
with the identical diagnostic, and the fixture's sha256 `ad279f33…b6153` matches the karda.md pin.

## A6 determination

**a6_confirmed = true.** Every locked-surface form the artifact uses is authority-sanctioned (locked
fixture lines 2-16; Phase 8 frozen extension list; `0b` semantics at authority line 941), and the
parse failure is reproduced and logged above (mine and VERIFICATION.md's).

## Findings

No blocking findings. Non-blocking observations, recorded for the wave ledger, no correction required:

- **O-1 (cosmetic, campaign-consistent).** Reviewer header field uses the W4 parenthetical form
  rather than earlier waves' bare `queued` (`.karda:12`). Wave-wide (69/100 karda artifacts), value
  still `queued`, no self-acceptance — consistent convention, not a deviation.
- **O-2 (prose nuance, no behavioral consequence).** Header line 66-67 says the mint endpoint
  "locates the one pool input"; the source's scan is find-first-match-or-fail (68-73), not a
  uniqueness check (unlike its output side, 57-63, which the artifact describes correctly as
  "absent or ambiguous rejects"). The phrasing mirrors the source's own comment ("Locate the pool
  input that we're spending", line 67) and LIMITATIONS records the leg precisely ("input scan by
  ScriptCredential==policyId, :68-84"). Contract-only leg; nothing hinges on it.
- **O-3 (recorded stand-in, honest).** `AmmDatumV1` resolves nowhere in the product at base — exactly
  what LIMITATIONS records as the module-convention gap (integer field spellings unattested; only
  PubKeyHash/POSIXTime appear in the authority's constrType example, karda.md KRD-14). Follows the
  attested CU-011/CU-019/CU-144 convention.

## Checks run (all executed 2026-09-28 in this session)

1. `shasum -a 256` on artifact and source — both match the ask (values above).
2. Full read of `AmmValidator.scala` (212 lines) and line-by-line fidelity audit (class 1 above).
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line
   1, column 1: unexpected character` (parse-evidence reproduction).
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` →
   exit 1, identical diagnostic; fixture sha256 matches karda.md pin.
5. Full reads: karda.md style guide, locked fixture, SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   CU-006/CU-017 karda precedents.
6. Authority greps in PHASE8-DESIGN-ACTIONS.html: `0b`/`1b` semantics (lines 941, 1217), frozen
   extension list (Karda bullet), open-decisions list (no frozen identity-literal spelling).
7. Precedent greps: CU-084 karda (no imports:/exportValidator), CU-011/CU-019/CU-144 module imports,
   reviewer-line distribution across all karda artifacts (30/69/1).
8. Artifact hygiene: `perl -ne` scan — no non-ASCII, no tabs; 136 lines, 93 comment lines.

## What I did NOT check

- `dune exec karda -- check` verbatim — dune is forbidden to me; I ran the installed binary
  `_build/install/default/bin/karda check`, which is the executor VERIFICATION.md itself names.
- SOURCE.md's controller-level "90/90 provenance_ok" aggregate — only this lane's provenance
  re-verified.
- The unit's four sibling-language artifacts (.cabol/.pascard/.abas/.clog) — outside this review's
  language lane; cross-language purpose-string reconciliation stays controller-owned.
- `waves/W4-selection.md` (T-19 selection provenance) — controller-level; not read.
- CU-040/CU-042 karda postures individually (two of four cited posture precedents read directly;
  the KRD-17(b) sanction does not rest on them).
- Any semantic execution of the artifact — no locked-surface executor exists at the base commit;
  that is the accepted-pending-route posture by design, to be re-verified at the wave gate.

## Verdict law application

ACCEPT: the artifact may be recorded accepted-pending-route (a6_confirmed true; the base-commit route
rejects, reproduced and logged). No revise round needed.
