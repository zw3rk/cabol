# REVIEW — CU-013-cardano-foundation-template-decentralize × adabasic (W3, round 1)

**Verdict: REVISE** — one exact correction (F-1, citation accuracy in LIMITATIONS.md); artifact itself stands.
**A6 determination: CONFIRMED** — every locked-surface form used is fixture/authority-sanctioned, and the pre-lock parse rejection is reproduced and logged (see §6).

- Unit: CU-013-cardano-foundation-template-decentralize
- Language: adabasic
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.abas`
- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); not the author lane
- Review date: 2026-09-27
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes; verdict law ACCEPT | REVISE | REJECT; ≤2 revise rounds — this is round 1)
- Translator self-report: not seen, not requested (bias control, plan §9). SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited against reality; nothing in them was credited as proof.

---

## 1. Fidelity (blocking) — PASS with one citation-accuracy finding (F-1)

Source of record read in full: corpus `identity.ak`, sha256 verified by me
(`8619fa852e75cc0a25ed758154523c7dccbfd3291a53c4516c717307b5ca1b8a`, matches the
expected pin). The source is a single-purpose Aiken `spend` validator (identity.ak:40-112):
datum `IdentityDatum{owner, delegates: List<Delegate{key, expires}>}` (:20-28), redeemer
`Action` with three variants (:30-34), owner-signature leg `key_signed` (:70), exactly-one
continuing same-address output (:57-63), new-state inline decode (:67-68), and per-arm
conjunctions TransferOwner (:75-82), AddDelegate (:86-97), RemoveDelegate (:100-108).

Traceability of every policy-bearing element:

| Source element | Disposition | Evidence |
|---|---|---|
| Typed datum decode (:54-55) | SPELLED — `DIM IdentityState AS IdentityDatum = Ctx.Datum` | artifact:75 |
| Owner-signature leg `key_signed` (:70) | SPELLED — `REQUIRE IdentityState.Owner IN Ctx.Signers`; hoist to a single precondition mirrors the source's own ordering (owner_signed at :70 precedes `when` at :72), disclosed | artifact:80; LIMITATIONS.md:51 |
| Redeemer dispatch, 3 arms + total match (:72-110) | SPELLED as `SELECT CASE REDEEMER` with CASE TransferOwner / AddDelegate / RemoveDelegate / ELSE | artifact:82-110 |
| find_input / spent-input decode (:50-55) | GAP, recorded | LIMITATIONS.md:43,50 |
| Exactly-one continuing output (:57-63) | GAP, recorded (ABA-08, no output access) | LIMITATIONS.md:43 |
| New-state decode + comparisons (:67-68, :78-79, :89) | GAP, recorded | LIMITATIONS.md:44 |
| Redeemer payload fields (:75-76, :86, :100) | GAP, recorded (ABA-20: only bare variant selection sanctioned) | LIMITATIONS.md:45 |
| Membership / length-delta legs (:37, :90-92, :104-106) | GAP, recorded (ABA-13: no iteration/counting) | LIMITATIONS.md:46 |
| Value-preservation legs (:80, :95, :107) | GAP, recorded — **but pinned `(:80, :96, :107)`: the `:96` pin is off by one (F-1)** | LIMITATIONS.md:47 |
| `valid_before(validity_range, expires)` (:94) | GAP, recorded (ABA-20 upper bound; ABA-21 strict-`<` mirror correctly restated) | LIMITATIONS.md:48 |
| `and{}` conjunction shape | GAP, recorded (boolean combinations unattested, ABA-20) | LIMITATIONS.md:49 |
| Inline-vs-hashed datum distinction (:54, :67) | Residual difference, recorded; no acceptance impact (artifact accepts nothing) | LIMITATIONS.md:50 |
| Aiken tests (:114-202) | Not translated — campaign scope, recorded | LIMITATIONS.md:55 |

Every line pin in the artifact banner (:14-64) and the adabasic LIMITATIONS section was
re-derived against the corpus file and is exact, with the single exception of F-1.
Posture: reject-all with the one expressible leg (owner signature) spelled — ABA-22 rung (b)
plus the permitted reject-all posture, with the CU-017 `.abas:48,57,63,65` ladder as the
sanctioned shape. Net acceptance relation (strictly stronger than source — accepts nothing)
is stated in the artifact banner (:57-64) and LIMITATIONS.md:52, and is true.
Purpose: `spending` (header :8) — the source is spend-only; no purpose swap (A9).
No silent simplification found.

**F-1 (class 1, repairable):** `LIMITATIONS.md:47` pins the AddDelegate value-preservation
leg as `:96`; the source leg `(input_value == output_value)?,` is at identity.ak:**95**
(line 96 is the arm's closing `}`). The leg itself is correctly recorded; the pin is wrong.
The cabol (:11) and cardalog (:80) sections of the same file cite `:95` correctly.
**Exact correction:** on LIMITATIONS.md line 47, change `(:80, :96, :107)` to `(:80, :95, :107)`.

## 2. Surface legality (blocking) — PASS

Full form inventory of the artifact, each checked against the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas`, sha256 re-verified by me:
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matches the style
guide pin) and the Phase 8 authority:

- Apostrophe comments only — LD-A3 / ABA-02. No `*>`, no `REM` misuse, no foreign comment forms.
- `CONTRACT FamilyIdentityRegistry` / `TARGET PlutusV3` / `USES IdentityDatumV1` (artifact:66-68) — fixture :1-3 forms verbatim.
- `VALIDATOR Identity` + `SPENDING CONTEXT Ctx` (artifact:70-71) — fixture :5-6 form.
- `DIM IdentityState AS IdentityDatum = Ctx.Datum` (artifact:75) — fixture :7 form; module/type naming (`IdentityDatumV1` module, `IdentityDatum` type) follows the fixture's `VestingDatumV1`/`VestingDatum` convention.
- `REQUIRE IdentityState.Owner IN Ctx.Signers` (artifact:80) — fixture :10 form.
- `SELECT CASE REDEEMER` … `CASE <Variant>` … `CASE ELSE` … `END SELECT` (artifact:82-110) — the LD-A4 supplemental form; confirmed present in the Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html:753` contains `SELECT CASE REDEEMER`). Bare variant names only; no unattested payload binding (ABA-20).
- `REJECT "<quoted message>"` (artifact:90,98,105,109) — ABA-06 / LD-A4 form; no numeric codes, no `REQUIRE … ELSE`.
- `END VALIDATOR` / `END CONTRACT` (artifact:111-112) — fixture :14-15.

No invented syntax, no pre-lock/locked mixing (ABA-19: no `WITH`, `MATCH`, `TRANSACTION_*`,
`FOR EACH`, `TYPE`, `CONST`), no cross-language leakage. `USES IdentityDatumV1` is the
campaign datum-module stand-in: no schema products resolve at the base commit for any unit
(verified: `grep -rln "IdentityDatumV1\|VestingDatumV1" src/ test/` → only the three locked
FC01 fixture files), and accepted precedent uses the identical pattern (CU-005
`USES AuctionDatumV1`, CU-017 `USES EscrowDatumV1`, CU-041 `USES VestingDatumV1`); the
stand-in is disclosed in artifact:51-55 and LIMITATIONS.md:54. W3 minting-shell caveat:
not applicable (spending artifact; no minting forms).

## 3. Idiomaticity (quality) — PASS

- Naming per ABA-17: `FamilyIdentityRegistry` follows the fixture's `Family<Unit><Phrase>` shape (`FamilyVestingClaim`); PascalCase validator role (`Identity`), short context (`Ctx`), PascalCase typed local (`IdentityState`) and datum field (`Owner`); keywords uppercase.
- Layout per ABA-18: apostrophe comments, one statement per line, four-space indent per level; CASE bodies at 8/12 spaces match the accepted CU-017 ladder exactly (CU-017 `.abas:48,57,63,65` is ABA-22's own DO example). Verified: no tabs, no trailing whitespace (checks below).
- Per-arm rationale comments name the dropped legs and the source lines they come from — the same disclosure idiom as CU-017. Long provenance/rationale banner matches accepted pilot/W1/W2 practice.
- No non-idiomatic-but-legal constructs found; no rule ids to cite against it.

## 4. Honesty (blocking) — PASS

Audited every testable claim; none credited as proof:

- SOURCE.md: row id CC-0013, repo `cardano-foundation/cardano-templates`, pin
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path, source sha256, license MIT, base commit,
  date — all verified against the corpus checkout and the ask (hashes independently
  re-computed; LICENSE file read: "MIT License, Copyright (c) 2025 Cardano Foundation").
  The "120/120 provenance_ok" aggregate claim is controller bookkeeping I cannot recompute;
  it is not load-bearing for this artifact.
- LIMITATIONS.md (adabasic section): all 13 entries re-derived against identity.ak; all
  accurate in substance; one line pin off by one (F-1, scored under class 1 — it does not
  overstate fidelity; the limitation stands and is real). Net-relation sentence present and
  true. Lane uncertainties are honest (parse gate not run by lane — correct per the lane
  laws; controller verification is exactly what VERIFICATION.md records).
- VERIFICATION.md (adabasic section): exit 1 and the diagnostic prefix reproduced by me
  byte-for-byte up to its truncation point (see §6). The recorded diagnostic is truncated
  mid-word ("…dotted target nam") — a systemic fixed-length cut visible in all five language
  sections of the file; the locator (`:67:1`), error code (`ABAS-E2101`) and message prefix
  are complete and match my reproduction. Observation, not a finding.

No overstated fidelity, no missing limitations, no fake verification data.

## 5. License/provenance (blocking) — PASS

Artifact header (:1-12) carries every A1 field: unit-id, corpus-row (CC-0013), source-repo,
full 40-char source-commit pin, source-path, source-sha256 (verified), license (MIT,
verified against the pinned repo's LICENSE), purpose (spending), base-commit, date
(2026-09-27), lane (`w3-cu-0013-adabasic`), reviewer (`queued`). Key casing/order matches
the accepted pilot artifacts byte-for-byte in convention (CU-005/CU-017/CU-041/CU-029).
`reviewer: queued` is correct for a first review round (ABA-24(1); the ask's rule).
Lane id follows the accepted W1/W2 convention (`w1-cu-0001-adabasic`, `w2-cu-006-adabasic`).
SOURCE.md repeats the same fields consistently for all five languages.

## 6. Parse evidence (blocking) — PASS; A6 CONFIRMED

VERIFICATION.md records (adabasic section): command `dune exec adabasic -- parse <artifact>`
(via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic prefix
`…CU-013-cardano-foundation-template-decentralize.abas:67:1: [ABAS-E2101] TARGET requires a dotted target nam`.

My own reproduction, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/CU-013-cardano-foundation-template-decentralize.abas:67:1: [ABAS-E2101] TARGET requires a dotted target name
exit: 1
```

Byte-identical to the logged record up to the record's truncation. The rejection lands on
line 67 (`TARGET PlutusV3`) — the pre-lock route demands the retired dotted spelling
(`TARGET Cardano.PlutusV3`, cf. FC00 `port.abas:2`), while the artifact's spelling is the
locked fixture's own (fixture :2). A6 conditions: (a) every locked-surface form the artifact
uses is fixture/authority-sanctioned (§2 inventory — no unsanctioned construct is involved
in the rejection); (b) the parse failure is reproduced here and logged in VERIFICATION.md.
**a6_confirmed = true** — the artifact qualifies as accepted-pending-route; per A6 law it
must never be weakened to satisfy the pre-lock route.

---

## Findings

- **F-1 (class 1 fidelity, repairable — the sole REVISE driver):**
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-013-cardano-foundation-template-decentralize/LIMITATIONS.md:47`
  cites the AddDelegate value-preservation leg as `:96`; the leg `(input_value ==
  output_value)?,` is at `identity.ak:95` (line 96 is the arm's closing brace; the cabol
  and cardalog sections of the same file cite `:95` correctly).
  **Exact correction:** LIMITATIONS.md line 47 — `(:80, :96, :107)` → `(:80, :95, :107)`.
  No other change is requested; the artifact `.abas` itself needs no modification.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact> <corpus identity.ak>` → artifact `0dc320618ce4a823468d4f9e7f6d91ca665fc3d3c9d19266bb35c6011385ac53` (matches the ask); source `8619fa852e75cc0a25ed758154523c7dccbfd3291a53c4516c717307b5ca1b8a` (matches the expected pin).
2. Full read of the artifact (113 lines), the corpus source `identity.ak` (202 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches the style-guide pin); fixture read in full.
4. Read of `REVIEW-RUBRIC.md` and `sections/adabasic.md` (style authorities).
5. `_build/install/default/bin/adabasic parse <artifact>` → exit 1; diagnostic `…abas:67:1: [ABAS-E2101] TARGET requires a dotted target name` (reproduces VERIFICATION.md).
6. `grep -n "SELECT CASE" …/PHASE8-DESIGN-ACTIONS.html` → line 753 carries `SELECT CASE REDEEMER` (LD-A4 supplemental sanction confirmed in the authority).
7. `grep -rn "USES " examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` + `grep -rln "IdentityDatumV1\|VestingDatumV1" src/ test/` → datum-module stand-in is the accepted campaign convention; no schema products resolve in-repo at base.
8. Header-convention census: read headers of CU-005/CU-017/CU-041/CU-029 (pilot, accepted) and CU-001 (w1)/CU-006/CU-007/CU-008 (w2) `.abas` — lowercase keys, key order, `reviewer: queued`, and `w<N>-cu-<NNN>-adabasic` lane ids all match this artifact.
9. CU-017 `.abas:40-70` read — the reject-all ladder precedent (ABA-22 DO) this artifact mirrors.
10. Tab/trailing-whitespace scan of the artifact (`grep` for `\t`, awk for trailing spaces) → clean.
11. Read of the pinned corpus repo's `LICENSE` → MIT License, Copyright (c) 2025 Cardano Foundation.
12. Every identity.ak line pin cited in the artifact banner and the adabasic LIMITATIONS section re-derived against the corpus file (all exact except F-1).

## What I did NOT check

- The other four languages' artifacts/sections of this unit (separate review cells); I read their LIMITATIONS/VERIFICATION sections only as unit-companion audit material.
- The controller's "120/120 provenance_ok" aggregate and staging gate files (controller bookkeeping; campaign ledgers are off-limits to me and were not touched).
- Semantic correctness of the locked surface's lowering (route behavior is not the legality test at this base; no builds/tests run — forbidden to this review and unnecessary for the verdict).
- The translator's self-report (bias control; not present in the repo, not requested).

## Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md). W3 review round 1
(campaign plan T-21). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
Reviewer is not the author lane; verdict formed from the artifact, the corpus source, the
style authorities, and the rubric only.
