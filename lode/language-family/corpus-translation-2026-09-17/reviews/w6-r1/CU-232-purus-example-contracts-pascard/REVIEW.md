# Senior review — CU-232-purus-example-contracts x pascard (W6 round 1)

**VERDICT: ACCEPT** (a6_confirmed = true; the route accepts — exit 0, parsed-clean —
so this is a plain ACCEPT, not accepted-pending-route)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Campaign plan T-21, W6 review round 1. Reviewer is not the author lane.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.pascard`
- Corpus source of record: `tests/purus/passing/CoreFn/Validator/Validator.purs`
  @ mlabs-haskell/purus f4d50126ecccb92cf4d939f0c0a18dc5294c4692 (CC-0232, BSD-3-Clause).

## Rubric scoring — six classes

### 1. Fidelity (blocking) — PASS

Source policy (read in full, 54 lines, sha verified): the whole on-chain policy is
one signer-membership leg — `validateIfSignedBy pkh _ _ cxtData = anyList (equalsPKH
pkh) signatories` (Validator.purs:42-48) with `pkh = PubKeyHash (Builtin.encodeUtf8
"woop")` (purs:53) and `equalsPKH` comparing the underlying ByteStrings (purs:39-40);
datum and redeemer are `_ _` (purs:43) and `validate` is the 3-positional-BuiltinData
entry (purs:50-51). The artifact renders exactly that membership predicate as
`require Context.Tx.SignedBy(owner);` + bare `accept` (artifact:76-77), the same
"some tx signatory equals the pinned key" predicate (FC01-claim:8 idiom).

- The pinned key is honestly handled: `"woop"` is 4 bytes `776f6f70` (verified:
  `printf 'woop' | xxd -p` → `776f6f70`), not a 28-byte key hash; Phase 8 LD-P3
  ("Typed identities", PHASE8-DESIGN-ACTIONS.html:674-681 — "The constructor
  validates all 56 hexadecimal digits... a plain Pascal string [is] not [an]
  identit[y]") leaves it unspellable. The artifact uses the PAS-21(3) disclosed
  56-zero typed const placeholder (artifact:74), states in the header that it is
  "an instantiation placeholder, NOT a source value; no key hash is invented; the
  source's own bytes (776f6f70) are recorded here" (artifact:42-44), and records
  why the alternative (datum relocation, CU-032/CU-148) would change the policy
  (the source ignores the datum). Both cited precedents verified real: CU-032
  `type SimpleWalletDatum record owner:PaymentKeyHash` (CU-032 pascard:43,
  header:16) and CU-148 `Context.Datum.owner` relocation (CU-148 pascard:4-12).
- No silent simplification: the named-helper gap (equalsPKH/validateIfSignedBy/
  validate, purs:39-53) is recorded as PAS-15(7); constructor-pattern
  destructuring (ScriptContext/TxInfo/info.signatories, purs:45-48) and anyList
  are recorded as subsumed by `Context.Tx.SignedBy` (LIMITATIONS pascard section,
  lines 20-21); the commented-out sketch block (purs:6-38 — read it: `--` line
  comments 6-16 and the `{- -}` block 18-38, inactive) is recorded untranslated.
  I confirmed those lines are inside comments in the source.
- Purpose: `spending` inferred from the 3-positional-BuiltinData validator shape
  and disclosed in both header (artifact:32-34, "CU-148 posture") and LIMITATIONS
  (line 26). The inference is sound (spending is the 3-arg Plutus script purpose)
  and the source names no purpose explicitly — the recording is honest.
- Net acceptance relation (PAS-19) stated in both header (artifact:61-68,
  "neither weaker nor stronger modulo the disclosed placeholder key") and
  LIMITATIONS (line 22). Every accepting path is guarded by the signature
  require — no source leg dropped, no leg inverted.

### 2. Surface legality (blocking) — PASS (A3/A7)

Every form is sanctioned by the two registers + Phase 8:

- Shell: exactly PAS-17(2) "params-before-purpose, no era clause" —
  `program PurusExampleContracts;` / `params Context` / `purpose spending` /
  typed `const` / `begin … accept end.` (artifact:71-78). Verified clause-by-
  clause identical to the accepted pilot/W1/W6 precedents CU-019
  (.pascard:37-45), CU-039 (.pascard:64-70) and CU-169 (.pascard:108-121).
  No era clause, no `uses`, no hybridization.
- `const owner: PaymentKeyHash = "<56 hex>";` — the FC02 route-register form
  (`examples/family/contracts/FC02-hello-owner/pascard/port.pascard:3`), literal
  verified 56 hex chars (extracted the quoted literal from artifact line 74:
  56 characters). LD-P3 typed-identity compliant.
- `require Context.Tx.SignedBy(owner);` — FC01-claim:8 / FC02:5 form (PAS-08).
- Final bare `accept`, `end.` — PAS-07; no `reject(`, no `if`, no loops, no
  compound conditions, no dossier-only forms, no cross-language leakage
  (no Aiken/PlutusTx/Haskell shapes anywhere in the file — read in full).
- Header `(** … *)` block comment — PAS-02 campaign form (FC05/FC06 style).

### 3. Idiomaticity (quality) — PASS (A4)

Reads like the canonical minimal signer-guard example (FC02/FC07 register):
program name derived from the unit slug in PascalCase (`CU-232-purus-example-
contracts` → `PurusExampleContracts`, PAS-14; same convention as CU-169 →
`MarloweExampleZeroCouponBond`); lowercase typed const `owner` per the campaign's
allowed-spender convention (CU-019:40 and CU-039:66 — both verified to be exactly
that const line); one `require` per line ending `;`, final bare `accept`. No
non-idiomatic-but-legal constructs found; no rewrite suggestions.

### 4. Honesty (blocking) — PASS (A2/A10)

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header audited:

- Source sha256: ran `shasum -a 256` on the pinned source myself →
  `c11d93549ec4e9e9…` — exactly `c11d93549ec4e9e8d35df314b1d9a4bbf4b228f703a44e1f4e35dea84ab80b7d`
  (matches header artifact:7 and SOURCE.md:9).
- Artifact sha256 → `e11c13838f36418a95e4bddf994a78a85576d651995ac0ceb9774d94a43a331b`
  (matches the ask's expected hash).
- "woop" = 4 bytes 776f6f70 → verified (`printf 'woop' | xxd -p`).
- "the sibling output/ directory holds the test's compiled products"
  (artifact:18-19) → verified: `ls …/CoreFn/Validator/output/` shows `Validator`
  and `package.json`.
- LD-P3 cited accurately (56-hex validation) → verified in the Phase 8 authority.
- CU-019:40 / CU-039:66 const-name citations → verified exact.
- CU-169/CU-175 same-wave sibling claims → verified (`lane: w6-cu-169-pascard`,
  `lane: w6-cu-175-pascard`).
- The LIMITATIONS pascard section honestly states the lane did NOT run the parse
  gate (line 24) and VERIFICATION.md records the controller's run — which my own
  reproduction matches exactly (exit 0, `name: PurusExampleContracts`). No
  fabricated verification data; no overstated fidelity (the placeholder
  deviation is the header's most prominent disclosure).

### 5. License/provenance (blocking) — PASS (A1/A8)

Header (artifact:2-13) carries every A1 field: unit-id, corpus-row CC-0232,
source-repo, pinned commit, source-path, source-sha256, license BSD-3-Clause,
purpose spending, base-commit 2c2700dcc…, date 2026-09-30, lane
`w6-cu-232-pascard`, reviewer `queued` — correct for a first review round per the
ask (queued-plus-reviewer-id is only for artifacts already through an earlier
round). BSD-3-Clause is permissive — no A8 GPL/AGPL issue. W6-selection.md:43
confirms row 232 = CC-0232 Purus example contracts, BSD-3-Clause. Lane id
`w6-cu-232-pascard` matches the same-wave sibling form (CU-169/CU-175, verified)
and the W1 form (`w1-cu-0039-pascard`, verified) — consistent campaign
convention, disclosed in LIMITATIONS (line 26); not a finding.

### 6. Parse evidence (blocking) — PASS (A5/A6)

VERIFICATION.md (pascard section) records: command `dune exec pascard -- parse`
(executed via `_build/install/default/bin/pascard`), exit 0, mechanical state
parsed-clean, diagnostic `name: PurusExampleContracts`. I reproduced it with the
ask's exact command:

```
$ _build/install/default/bin/pascard parse \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.pascard
name: PurusExampleContracts
params: [Context]
body: [require; accept]
EXIT=0
```

Exit 0; first diagnostic line exactly `name: PurusExampleContracts`, matching
VERIFICATION.md. Per the rubric's A6 caveat the route accepting is not itself
the legality test — judged A3 by sanction above (all forms are PAS-17(2)/PAS-08/
PAS-02 forms that the route register expects to parse, per the style guide's
parse-gate note). a6_confirmed: every locked-surface form used is
authority-sanctioned AND the parse result is reproduced and logged (success case).

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` → `e11c13838f36418a95e4bddf994a78a85576d651995ac0ceb9774d94a43a331b` (matches expected).
2. `shasum -a 256 <corpus source>` → `c11d93549ec4e9e8d35df314b1d9a4bbf4b228f703a44e1f4e35dea84ab80b7d` (matches pinned).
3. Read the corpus source in full (54 lines, Validator.purs) — policy audit above.
4. Read the artifact in full (78 lines) — shell/legality/idiomaticity audit above.
5. `_build/install/default/bin/pascard parse <artifact>` → exit 0, `name: PurusExampleContracts` (gate reproduced).
6. `printf 'woop' | xxd -p` → `776f6f70`; const literal length check → 56 hex chars.
7. `grep -n 'LD-P3' PHASE8-DESIGN-ACTIONS.html` + read :670-681 — LD-P3 claim accurate.
8. Read CU-019, CU-039 (:60-70), CU-148 (:1-20), CU-032 (grep), CU-169 (header + clause lines), CU-175 (lane line) pascard artifacts — every precedent citation in the header/SOURCE/LIMITATIONS verified.
9. Read the locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard` and `FC02-hello-owner/pascard/port.pascard` — register check.
10. `ls …/CoreFn/Validator/output/` — sibling-products claim verified.
11. `grep 'CC-0232\|purus' waves/W6-selection.md` → line 43 confirms row/license.

## What I did NOT check

- The four sibling-language artifacts (.cabol/.abas/.karda/.clog) — out of scope
  for this per-artifact review; only their shared-companion claims touching the
  pascard section were audited.
- `coverage.jsonl`, `review-log.jsonl`, `units.jsonl`, `catalogue-map.jsonl`,
  `campaign.lock.json`, STATUS.md — campaign ledgers, barred to me; the
  lane-id/matching-ledger question was settled from the disclosed sibling
  artifacts directly instead.
- The translator's self-report — not in the repo, not requested, not
  reconstructed (plan §9 bias control). SOURCE.md/LIMITATIONS.md claims were
  audited against reality and none was credited as proof.
- No dune build / make was run (barred); the existing `_build/install/default/bin/pascard`
  binary sufficed for the named gate.
- Corpus code was never executed; the corpus tree was only read.
- I did not verify the Marlowe-semantics pinning hooks (Semantics.hs reads) —
  those belong to the CU-169/CU-175 Marlowe rows, not this Purus row; the W6
  note in the ask about Marlowe V1 semantics does not apply to CC-0232, whose
  source is a Purus CoreFn validator test (the row's declared subject here is the
  pinned Validator.purs itself, which contains on-chain policy directly).

## Findings

None blocking; none quality. One non-blocking observation, recorded for the
controller only: the pascard lane chose the 56-zero placeholder const (PAS-21(3))
while sibling lanes adabasic/karda relocated the key into the datum and cardalog
used its own 56-zero placeholder — the unit's posture split is itself disclosed
in the LIMITATIONS pascard/cardalog sections ("controller reconciles per unit"),
and PAS-21(3) makes the placeholder the sanctioned default exactly where datum
relocation would change the policy (true here: the source ignores the datum), so
no action is required for this artifact.

**Verdict: ACCEPT** — zero findings across all six rubric classes; may be recorded
accepted (A12) with the coverage row set (A11).
