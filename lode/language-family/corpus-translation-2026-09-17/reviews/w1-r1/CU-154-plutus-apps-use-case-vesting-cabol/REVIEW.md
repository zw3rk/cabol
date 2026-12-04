# REVIEW — CU-154-plutus-apps-use-case-vesting x cabol (W1 round 1)

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.cabol` (144 lines)
- Artifact sha256: `723622eb32656dd0e1b6e9225076d01ca29045224425041aee4d980880506416` — matches the ask's pin and the `coverage.jsonl` `artifact_sha256` for this cell (row read this session); re-verified with `shasum -a 256`. `git status --porcelain` on the unit directory is clean and `git diff 6697c680e -- <unit dir>` is empty; `git show 6697c680e:<artifact> | shasum -a 256` returns the same hash — the reviewed bytes are the committed W1-authoring bytes.
- Corpus row: CC-0154 (plutus-apps use case — Vesting), category `Vesting / timelock`, license Apache-2.0 — `units.jsonl`/`catalogue-map.jsonl` rows read this session (`contract_id: "CC-0154"`, `row_number: 154`, `"license": "Apache-2.0"`, `"wave": "W0-candidate"`, disposition `selected`); W1 membership per `waves/W1-selection.md:66` (row 11, "Non-W1 tag justified").
- Source of record: `IntersectMBO/plutus-apps` @ `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`, `plutus-use-cases/src/Plutus/Contracts/Vesting.hs`, sha256 `fd3fe01e7125ee757dbf1cf48f8fe6d029a5f88d731ca13015b3f152f7709577` — **verified this session** with `shasum -a 256` against the local corpus snapshot and **read in full** (234 lines). Checkout LICENSE read: "Apache License / Version 2.0, January 2004" (A8 clean, no GPL/AGPL).
- Campaign: corpus-idiomatic W1 review round 1 (T-14/T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git log -1` → 2026-09-18 "review(stage0): accept finite R4 exit correction").

Zero blocking findings in all six rubric classes. Seven non-blocking observations (OB-1..OB-7,
mostly controller-side document tokens) plus the three adjudications the cabol lane explicitly
queued for the reviewer (§7) are recorded below; none requires an artifact change, and per
rubric §2 ACCEPT stands ("the artifact stands as-is"). Disposition of the wave-wide lane/date
token mismatches follows the already-adjudicated campaign precedent: pilot-t17 **S-9**
(REVIEW.md:424-427, read this session: "verified as real, keep it at the integration gate") and
**STATUS.md:55** ("reconcile once at the wave integration gate"), matching the concurrent
round-1 sibling reviews (CU-030-cabol OB-1/OB-2; CU-144-cabol OB-1/OB-2).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22 (per the review-dispatch pin; this session executed 2026-09-23 host-local).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (plan T-14/T-21).
- Reviewer lane: `reviewer cu-154 x cabol`. Reviewer is not the author lane (`w1-cc-0154-cabol`, artifact :11 / `AUTHOR. "W1-CC-0154-CABOL".` :67).
- Bias control (plan §9): the translator's self-report is not in the repo (unit directory holds only the five language artifacts + SOURCE.md/LIMITATIONS.md/VERIFICATION.md — `ls` this session) and was not requested or reconstructed. SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as controller-assembled claims, audited against reality (§4/§5), and credited as nothing else.

## 1. Class 1 — Fidelity (blocking): PASS

Source policy (read in full; all `:n` refs are `Vesting.hs`):

- `validate :: VestingParams -> () -> () -> V2.ScriptContext -> Bool` (:130-147) — a Plutus **V2 spending** validator (`ValidatorTypes Vesting` instance :79-81 with `RedeemerType = ()`, `DatumType = ()`; `vestingScript = Scripts.validatorScript . typedValidator` :149-150; `V2.mkTypedValidatorParam` :152-157). Artifact: `* purpose: spending` (:8) plus the locked `TAG 1` SPENDING-INFO declaration (:99). **Purpose never swapped (A9).** No `SCRIPT-PURPOSE.` line — correct per CBL-04 on a tagged-linkage artifact (LOCK carries none).
- Policy body: `remainingActual `Value.geq` remainingExpected && V2.txSignedBy txInfo (unPaymentPubKeyHash vestingOwner)` (:140, :145).

Trace of every policy-bearing element (artifact `:n` refs):

| Source element | Artifact treatment | Status |
|---|---|---|
| value leg `valueLockedBy txInfo (ownHash ctx) geq (remainingFrom t1 + remainingFrom t2)` (:134-140) | not spelled — no Value type / valueLockedBy / geq on the locked surface (CBL-25) | recorded: banner item 2 (:41-48), LIMITATIONS cabol 1; **gap law CBL-26 followed, not invented around** |
| `availableFrom`: `if Interval.from d `Interval.contains` range then v else zero` (:107-116) | `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER TRANCHE-{1,2}-DATE OF VESTING-DATUM` (:128-131) | **semantics independently verified this session against the pinned Plutus source** (see below) |
| signer leg `txSignedBy txInfo vestingOwner` (:145) | `VALIDATE SIGNATURE OF VESTING-OWNER OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (:137-138) | faithful (LOCK:48-49 form) |
| conjunction `&&` (:140-145) | sequential VALIDATE statements in one guarded branch (:128-138) | faithful — all must pass to reach `ACCEPT` (:139) |
| `VestingParams{tranche1, tranche2, owner}` makeLift validator parameters (:93-99, applied :152-157) | relocated into the spending datum `Constr 0 [POSIXTime d1, Value a1, POSIXTime d2, Value a2, PubKeyHash owner]` (:104-110) | recorded instance/trust-model change: banner item 1 (:31-40), LIMITATIONS cabol 3 — the CBL-30(3) default |
| `VestingTranche{date :: POSIXTime, amount :: Value}` (:84-87) | dates typed `USAGE POSIX-TIME` (:105, :107); amounts kept as opaque `04 FILLER USAGE DATA. *> tranche-n amount (Value)` (:106, :108) | recorded: banner item 4 (:60-63), LIMITATIONS cabol 4 — **no Integer narrowing fabricated** |
| datum `()` / redeemer `()` (:80-81) | datum now carries relocated params (guarded by `IF VESTING-DATUM IS NOT OMITTED` :119, else `REJECT BECAUSE "VESTING DATUM IS REQUIRED"` :141); redeemer opaque and unreferenced (`02 REDEEMER USAGE DATA.` :97) | boundary-shape change recorded (banner item 1, LIMITATIONS cabol 3) |
| helpers `totalAmount` (:101-105), `availableAt` (:118-122) — used only off-chain | not translated | recorded: LIMITATIONS cabol 5 |
| off-chain contract (:149-234: endpoints, liveness Alive/Dead, InsufficientFundsError, payIntoContract, mustValidateInTimeRange/mustBeSignedBy drivers) | not translated | recorded: banner (:28-29), LIMITATIONS cabol 5 — wallet-side tx assembly, no on-chain policy dropped |

**Interval mapping verified from pinned source** (the lane's own uncertainty #2, answered):
`repositories/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs`
(read this session): `from s = Interval (lowerBound s) (UpperBound PosInf True)` (:355-357) with
`lowerBound a = LowerBound (Finite a) True` (:298-299); `contains i1 i2 = l1 <= l2 && h2 <= h1`
with the empty-interval short-circuit (:402-411); and the decisive instance
`Ord (LowerBound a)` compares **inclusive views** (:277-279:
`b1 compare b2 = inclusiveLowerBound b1 compare inclusiveLowerBound b2`), with
`inclusiveLowerBound` = value if closed, `succ` if open finite, unchanged if infinite (:226-232).
Hence for every non-empty range: `contains (from d) range ⇔ F(range) ≥ d` where F is the
effective (inclusive) lower bound — **exactly** the artifact banner's claim (:44-48) and exactly
what `IS AT OR AFTER` spells (CBL-27's inclusive `F >= d` family; the opshin
`contains(make_from(d), r)` pin is a port of this same semantics, CU-112 r1-ACCEPT precedent).
The strict spelling `IS AFTER` would have been a one-tick fidelity break (it would reject
`F == d` spends the source accepts). Upper-bound containment is vacuous (`h2 ≤ PosInf`-closed
always). Edge cases: NegInf lower bound → source leg fails (nothing available) and the artifact
rejects — recorded, fail-closed (LIMITATIONS cabol 6); empty range → `contains` short-circuits
True (:404) so the source accepts owner-signed spends, while the artifact decides on the checked
lower-bound view — either identical or stronger, so the subset relation below holds for that
degenerate case too (real Cardano validity ranges are never empty).

**Posture adjudication (CBL-28).** The value leg is inexpressible, and accepting without it
would let an owner-signed spend drain unvested tranches — an unverified state transition — so
rung (b) fail-closed via *tightened VALIDATE* gates is the correct rung, exactly the form
CBL-28(b) sanctions. Net effect, independently derived: artifact accepts ⇔ decodable
params-datum ∧ F ≥ d1 ∧ F ≥ d2 ∧ owner-signed; in that region both tranches are released,
`remainingExpected = zero`, and the source's `geq` leg is vacuous, so every artifact-accepted
input is source-accepted (**never weaker**), while source-accepted partial withdrawals between
the tranche dates and pre-vest full re-locks reject here (**strictly stronger**). The required
net-acceptance-relation sentence is present and accurate ("strictly stronger (a subset of the
source)", banner :55-56; LIMITATIONS cabol 2). The banner's "accepts exactly … the fully
vested region" claim (:50-56) checks out against the source algebra. No silent simplification,
no unrecorded strengthening, no dropped branch found anywhere in the trace.

## 2. Class 2 — Surface legality (blocking): PASS

Judged by sanction, not by route acceptance (A6 law; the route at the base commit rejects the
locked fixture itself — SG `sections/cabol.md` "Surface-baseline caveat", verified 2026-09-22).
Form-by-form audit against LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`, sha256
`e04afa5e…` re-verified this session = SG pin), the FC canonical set, the style section, and
Phase 8 (sha256 `454ed2ab4878…f9bf4` re-verified = SG pin; LD-C3 text extracted: "One inline,
tagged LINKAGE record with ordered positional fields. Locked replacement"; FAM-2: "One typed
identity rule, with native syntax in each language"):

| Artifact line(s) | Form | Sanction |
|---|---|---|
| :1-63 | col-7 `*` provenance banner, one `key: value` per A1 field | CBL-03; SG A1 conventions |
| :65-68 | `IDENTIFICATION DIVISION.` / `CONTRACT-ID. CU-154-VESTING.` / `AUTHOR. "…".` / `DATE-WRITTEN. "…".` | CBL-01/03; FC01:1-4 |
| :70-72 | `ENVIRONMENT DIVISION.` / `CONFIGURATION SECTION.` / `COMPILER-TARGET. CARDANO-UPLC-V3.` | CBL-05; FC01:10-12; LOCK:3-5 |
| :74-75 | `DATA DIVISION.` / `LINKAGE SECTION.` (no TRANSACTION SECTION) | CBL-08; LD-C3 |
| :77-96 | `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / 03-level `FILLER USAGE DATA. *>` skips / `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` / `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` | **byte-identical to LOCK:10-29** (diffed this session); CBL-09 |
| :97 | `02 REDEEMER USAGE DATA.` | LOCK:31 |
| :99-102 | `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` | **byte-identical to LOCK:34-37**; TAG 1 is the sole purpose declaration (CBL-04/LD-C3) |
| :104 | `03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.` | LOCK:40; CU-041 (t17-r3 ACCEPT) same |
| :105, :107 | `04 TRANCHE-n-DATE USAGE POSIX-TIME.` | LOCK:43 pattern; CU-041 `04 LOCK-UNTIL USAGE POSIX-TIME.` (ACCEPT precedent) |
| :106, :108 | `04 FILLER USAGE DATA. *> tranche-n amount (Value)` | CBL-09 positional-skip pattern applied at datum level; 04-level typed datum fields attested in accepted CU-041; no new syntactic element |
| :109-110 | `04 VESTING-OWNER PIC X(28) USAGE PAYMENT-KEY-HASH.` | LOCK:41-42 pattern; CBL-22 |
| :112-113 | `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` / `VALIDATE-VESTING.` | LOCK:45; CBL-06; paragraph name is FC01:35 verbatim (CBL-20) |
| :119 | `IF VESTING-DATUM IS NOT OMITTED` | LOCK:47; CBL-13 |
| :128-131 | `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER <field> OF VESTING-DATUM` ×2 | LOCK:50-51 verbatim shape; CBL-18; CBL-27 inclusive family; two statements of an already-doubled LOCK branch = composition, not invention |
| :137-138 | `VALIDATE SIGNATURE OF VESTING-OWNER OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT` | LOCK:48-49 verbatim shape; CBL-17; CBL-12 `OF`-qualification |
| :139-142 | `ACCEPT` / `ELSE` / `REJECT BECAUSE "VESTING DATUM IS REQUIRED"` / `END-IF.` | LOCK:52-55; CBL-07/13; punctuation pattern (no periods until `END-IF.`) identical to LOCK |
| :144 | `END CONTRACT CU-154-VESTING.` | CBL-01; closes the CONTRACT-ID |

A `diff` of artifact :76-112 against LOCK :9-45 (run this session) shows the LINKAGE block is
LOCK verbatim except the datum field list (expected) and three cosmetic blank lines. Lines
before :77 are plain FC01-shape pre-lock forms. No invented syntax anywhere; no cross-language
leakage (no `==`/`&&`, no host-language paths in code; Haskell identifiers appear only inside
col-7 comments as source-mapping citations, which LOCK itself does, e.g. LOCK:9/:33); single
self-contained file, no COPY/imports/embedded UPLC (CBL-24, A7). Fixed-form columns hold
(CBL-02): divisions/level-01 at col 8, nested levels at LOCK's exact columns, all full-line
comments `*` at col 7 (awk/grep sweep this session), zero tabs, and >72-col lines exist only in
comments (see OB-5).

## 3. Class 3 — Idiomaticity (quality): PASS

Reads as the locked anchor itself: LOCK's clause order, punctuation and indentation reproduced;
verb-noun paragraph `VALIDATE-VESTING` (FC01:35); numbered policy-step comments (CBL-23, FC04
pattern) that cite the source lines they stand for; rejection literal in LOCK's register; naming
(`TIME-RANGE` per CBL-18's name-binding note, `TRANCHE-n-DATE`/`VESTING-OWNER` tracing the
source record fields); PIC/USAGE conventions per CBL-22. Gate order (time before signature)
differs from LOCK (signature first) but matches the source's leg order (:140 before :145) and is
acceptance-neutral — a composition choice, not an idiom defect. No rewrite suggestions.

## 4. Class 4 — Honesty (blocking): PASS (one inaccurate companion descriptor, OB-3, non-material)

Every testable companion claim was audited against reality; none overstates the artifact's
fidelity, no limitation is missing, and no verification data is fabricated:

- **SOURCE.md (cabol section):** row/repo/pin/path/sha256/license match `units.jsonl`,
  `catalogue-map.jsonl` and my own `shasum` of the local source file; "Purpose (source):
  spending … datum () and redeemer ()" is true (:79-81, :130-131); "vest/retrieve endpoints are
  off-chain wallet tx assembly" is true (:173-234). Nit: the cite "Vesting.hs:130-150" covers
  `validate` (:130-147) and `vestingScript` (:149-150) but `mkTypedValidatorParam` is at
  :152-157, just outside the quoted range (OB-4). "Provenance verified by lane: yes" is
  consistent with my independent hash check.
- **LIMITATIONS.md cabol entries 1-8:** each verified — (1) value-leg inexpressibility: true
  (no Value/valueLockedBy/geq constructs exist in LOCK, FC00-FC07, GRAMMAR-cited CBL-25 list);
  (2) net relation "strictly stronger (subset)": independently re-derived in §1, true;
  (3) parameter relocation + unit datum/redeemer: true (:79-81, :93-99); (4) opaque amounts:
  true (:106, :108); (5) off-chain endpoints untranslated: true; (6) infinite/malformed lower
  bounds reject, fail-closed direction: true against Interval.hs (NegInf never satisfies
  `F ≥ d`); (7) 87-column header line: **measured exactly 87 columns** (:6) — accurate;
  (8) locked forms expected to fail the pre-lock route: confirmed by my reproduction (§6).
- **VERIFICATION.md cabol section:** command, exit 1, state `parse-rejected-route-prelock`, and
  the recorded first diagnostic line `…cabol:77:36: …cabol:77:36: Syntax error` — **reproduced
  byte-identically this session** (§6); `coverage.jsonl` records the same exit/diagnostic/state/
  artifact_sha256 for this cell. No fake data anywhere.
- **OB-3 — inaccurate status descriptor (controller-side doc fix; not a class-4 REJECT
  trigger):** LIMITATIONS.md :30 says the 87-column line "match[es] the **accepted** CU-144
  sibling convention". CU-144 was not accepted when this was written and is not accepted in the
  ledgers now: it was committed in the *same* wave commit (`git log` on the CU-144 unit dir →
  only `6697c680e`, 2026-09-23), its `coverage.jsonl` review field reads `"queued (W1 round 1)"`,
  and `review-log.jsonl` (80 rows, scanned this session) contains no CU-144 row. The *substantive*
  claim is nonetheless true — CU-144's `.cabol:6` is the identical 87-column `source-sha256`
  banner line (measured this session) — and the >72-column comment convention is independently
  attested by the authority examples themselves (FC00:8,10,11 at 75-76 cols; FC04:22 at 91 cols;
  FC05:42 at 82 cols — all measured), so the disclosure does not rest on the bad token. This is
  not "overstated fidelity", not a "missing limitation" and not "fake verification data"
  (rubric §1 class 4 triggers); it is a mislabeled sibling review status in a controller-assembled
  companion. The same token recurs in this unit's adabasic section (:19, alongside genuinely
  accepted CU-032 — `pilot-r1-CU-032-…-cabol ACCEPT` row read this session) and cardalog
  sections (:36, :43, :47) — a wave-wide authoring-time perception to correct once at the unit
  doc level (§8, prescribed fix). A concurrent w1-r1 CU-144-cabol peer dossier recommending
  ACCEPT exists untracked in the tree, but it postdates the claim and is not ledger-recorded;
  my disposition does not rely on it.
- Lane's "no parser/build was run" statements are consistent with VERIFICATION.md being
  controller-run, and nothing in the artifacts/companions claims a run that did not happen.

## 5. Class 5 — License/provenance (blocking): PASS

Header banner (:1-12) carries every A1 field: unit-id, corpus-row CC-0154, source-repo
IntersectMBO/plutus-apps, source-commit `dbafa0ff…`, source-path, source-sha256 `fd3fe01e…`
(= my independent hash of the local pinned file), license Apache-2.0 (= units.jsonl/catalogue row
and the checkout's LICENSE text), purpose spending (A9), base-commit `2c2700dcc…` (= the ask's
pin; exists in history), date, lane, and reviewer `queued (a senior review is pending; you never
self-accept)` — correct for round 1 per CBL-30(1) and the ask's rule (no reviewer id
self-filled). LICENSE Apache-2.0 → A8 clean, no GPL/AGPL decision needed. Token mismatches
OB-1 (lane) and OB-2 (date) are wave-wide controller-side normalizations with an adjudicated
integration-gate disposition (pilot-t17 S-9; STATUS.md:55), not per-artifact REVISE material —
a REVISE here would burn an L-5 round on tokens the artifact lane does not own and would
desynchronize the wave (same disposition as the concurrent CU-030/CU-144 cabol reviews).

## 6. Class 6 — Parse evidence (blocking): PASS; A6 confirmed

Run this session from `/Users/angerman/Projects/zw3rk/cabol` (the ask's exact command):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.cabol
examples/…CU-154-plutus-apps-use-case-vesting.cabol:77:36: examples/…CU-154-plutus-apps-use-case-vesting.cabol:77:36: Syntax error

  77 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?
EXIT=1
```

- Exit 1; first diagnostic line matches VERIFICATION.md's recorded line and the ask's expected
  line verbatim (the record carries the flattened form of the same output, truncated at
  `Error: Unknown keywor`), and matches the SG A6 baseline signature for LOCK itself
  (`Unknown keyword '0'` on the tagged `01 SCRIPT-CONTEXT` line, LOCK 10:36 ↔ artifact 77:36 —
  same construct, banner-offset line number).
- The rejection stems **only** from the locked `USAGE DATA TAG 0` form at :77 — an
  authority-sanctioned construct (LOCK:10; CBL-09; Phase 8 LD-C3), not from any unsanctioned
  syntax. Everything before :77 is plain FC01-shape; everything after is LOCK-verbatim (§2).
- **A6 determination: a6_confirmed = true** — (a) every locked-surface form the artifact uses is
  sanctioned (§2 form-by-form, against LOCK/Phase 8/SG and accepted-artifact precedent), and
  (b) the parse failure is reproduced by me and logged in VERIFICATION.md. Recommended coverage
  state: `accepted-pending-route`. The artifact is not weakened toward the pre-lock route, per
  the A6 law.
- OB-6 (environment note): `_build/default/src/cabol.exe` mtime is Sep 14 08:54, predating the
  base pin (Sep 18) and the last commit touching `src/cabol.ml` (`b8b2ee569`, Sep 14 10:01).
  The command reported **no missing/stale executable**; dune tracks content digests rather than
  mtimes; and my diagnostic matches two independently recorded gates byte-for-byte on the first
  line (VERIFICATION.md 2026-09-23; SG baseline signature). A rebuild to settle mtime doubt is
  forbidden by this ask; recorded as an environment note, not a defect.

## 7. Lane-queued adjudications (LIMITATIONS "lane uncertainties" cabol, answered)

1. **Posture: CBL-28(b) hardened time gates vs CU-089-style reject-all.** CONFIRMED as the
   correct rung: the value leg is inexpressible and accepting without it would authorize
   draining unvested tranches; (b) explicitly sanctions "a tightened VALIDATE" for exactly this
   case, and the translation keeps the maximal source-faithful expressible subset rather than
   collapsing to reject-all. Net-relation sentence present as CBL-28 demands. Reject-all would
   also be conformant but strictly less informative; no change required.
2. **`Interval.from`-contains → `IS AT OR AFTER` per the CBL-27 opshin pin, with "no direct
   campaign precedent" for the Plutus helper.** CONFIRMED — and now grounded in pinned source
   rather than analogy: the Ord-on-inclusive-views instance (Interval.hs:277-279 with :226-232)
   makes `contains (from d) range ⇔ F ≥ d` exact for all non-empty ranges (§1). The inclusive
   spelling is the semantically correct one; `IS AFTER` would have been a fail-closed but real
   one-tick fidelity break at `F == d`. The lane's datum field order (d1,a1,d2,a2,owner) is a
   faithful flattening of the nested source record (:84-97) and is fully documented in the
   banner (:36-38) — acceptable constructor-shape choice for the relocated datum.
3. **Parse not run by the lane.** Correct per lane law; the controller-run gate is recorded and
   I reproduced it (§6). Nothing further owed by the cell.

Cross-language note for the controller (not a cabol finding): within this unit the recorded
postures diverge — cabol/karda/adabasic fail-closed (stronger), pascard records itself strictly
**weaker** (fail-open on the dropped value leg, LIMITATIONS :65-66), and cardalog rejects
everything. Each is individually disclosed with its net relation as CBL-28 requires; per-cell
surface differences justify different rungs, but unit-level posture reconciliation is
controller-owned and flagged here for visibility (OB-7).

## 8. Non-blocking observations (no artifact change required)

- **OB-1 (lane token; controller-side).** Header `lane: w1-cc-0154-cabol` (:11) and
  `AUTHOR. "W1-CC-0154-CABOL".` (:67) are CC-row-based; `coverage.jsonl` records
  `"lane": "w1-cu-154-cabol"` (unit-based), and CBL-30(2) retires row-based header ids.
  Wave-wide (all W1 cabol headers; sibling CU-144 identical at :11); adjudicated disposition:
  normalize once at the wave integration gate (pilot-t17 S-9; STATUS.md:55; concurrent CU-030/
  CU-144 cabol reviews OB-1).
- **OB-2 (date token; controller-side).** Header `date: 2026-09-22` / `DATE-WRITTEN.
  "2026-09-22"` (:10, :68) vs SOURCE.md "Translation date: 2026-09-23", VERIFICATION.md
  "date: 2026-09-23 (W1 authoring gate)" and coverage `"date": "2026-09-23"` (commit
  `6697c680e` landed 2026-09-23 13:03 +0900). Wave-wide, disclosed not concealed; same
  integration-gate disposition as OB-1.
- **OB-3 ("accepted CU-144" descriptor; controller-side doc fix).** See §4. Prescribed unit-doc
  correction at integration (LIMITATIONS.md :30, cabol entry 7): replace "matching the accepted
  CU-144 sibling convention" with "matching the CU-144 sibling convention (same W1 authoring
  commit; CU-144 review queued at time of writing) and the >72-col comment lines of the
  canonical FC set (FC00:8,10,11; FC04:22; FC05:42)". The same descriptor in this unit's
  adabasic (:19) and cardalog (:36, :43, :47) sections is for those cells' reviewers /
  the controller to disposition identically.
- **OB-4 (cite range nit).** SOURCE.md cabol "Vesting.hs:130-150" should read ":130-157" to
  cover `mkTypedValidatorParam` (:152-157). Cosmetic; controller-side.
- **OB-5 (>72-col comment lines).** Besides the disclosed 87-col :6, lines :12 (76 cols) and
  :106/:108 (73 cols) exceed the fixed-form Area B col-72 boundary. No style rule caps comment
  columns (CBL-02 pins only Area A/B and col-7 `*`), and the authority examples themselves ship
  such lines (FC00:8,10,11; FC04:22 at 91 cols — code; FC05:42 at 82 cols — code), as does the
  accepted sibling CU-144 (:6, :12). Recorded for completeness; no change demanded.
- **OB-6 (binary provenance note).** See §6.
- **OB-7 (catalogue text contradicted by verified reality; controller-side).** The
  `units.jsonl`/`catalogue-map.jsonl` CC-0154 selection reason asserts "POSIXTime-range +
  **value logic directly expressible**" — the value leg is verifiably inexpressible on the
  locked cabol surface (CBL-25; §1), as all five language cells of this unit independently
  found. The row text predates authoring; flagged so the controller can annotate the T-19
  record. The ledger was not touched (read-only). Also noted: cross-language posture divergence
  within the unit (§7) for controller reconciliation.

## 9. Checks run this session (commands)

1. `mkdir -p lode/…/reviews/w1-r1/CU-154-plutus-apps-use-case-vesting-cabol` (only writes: this
   REVIEW.md + SHA256SUMS).
2. `shasum -a 256` on the artifact (= ask pin = coverage row = committed blob), on the local
   `Vesting.hs` (= `fd3fe01e…` pin), on LOCK (`e04afa5e…` = SG pin), on the Phase 8 HTML
   (`454ed2ab…f9bf4` = SG pin); `wc -l` artifact (144) and source (234).
3. Read in full: artifact, `Vesting.hs`, SOURCE.md, LIMITATIONS.md, VERIFICATION.md,
   REVIEW-RUBRIC.md, SG `sections/cabol.md` (incl. v1.1 CBL-27..30), LOCK, `FC01/cabol/ref.cabol`.
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic quoted in §6 (the
   ask's named check, at the ask's scale, from the repo root).
5. `diff <(sed -n '76,112p' artifact) <(sed -n '9,45p' LOCK)` → LINKAGE block is LOCK-verbatim
   except datum fields/cosmetic blanks.
6. Column sweeps: `awk length>72` on artifact, CU-144, LOCK, FC00-FC07 (results §2/OB-5);
   col-7 `*` and Area-A greps (clean); tab grep (0 hits).
7. Pinned Plutus semantics: `find` + `sed`/`grep` on
   `…/repositories/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs`
   (:135-141 Closure, :226-232 inclusiveLowerBound, :244-282 Ord instances, :298-299 lowerBound,
   :355-357 from, :402-411 contains/isEmpty); LICENSE head (Apache 2.0).
8. Ledger reads (read-only, no writes): `coverage.jsonl` (CU-154 cabol row + CU-144 cabol row),
   `units.jsonl`/`catalogue-map.jsonl` CC-0154 rows, `review-log.jsonl` (80 rows; pilot cabol
   verdicts incl. CU-032/CU-112 ACCEPT a6-true; no CU-144/CU-154 rows), `STATUS.md:55`.
9. `git log`/`git show`/`git status`/`git diff` on the unit dir, CU-144 dir, `src/cabol.ml`,
   base commit `2c2700dcc…`, W1 commit `6697c680e`; `git show 6697c680e:…LIMITATIONS.md | grep
   CU-144` (claim was committed as written).
10. Phase 8 HTML text extraction (`python3` tag-strip) for LD-C3/FAM-2 action text.
11. Precedent reads: accepted CU-041 cabol artifact (datum/04-level forms), W1-selection.md:66/86,
    pilot-t17 REVIEW.md S-7/S-9 block, concurrent w1-r1 CU-144-cabol and CU-061-cabol peer
    dossiers (calibration only — treated as claims, underlying records re-verified myself).
12. SHA256SUMS generated with `shasum -a 256` over every file cited as evidence.

## 10. Not checked / out of scope

- No build, `make`, or `dune` invocation (forbidden by the ask); the prebuilt
  `_build/install/default/bin/cabol` was used as-is (OB-6 records the mtime caveat). I did not
  independently prove the exe's source tree equals base pin `2c2700dcc`; the byte-identical match
  with the controller-recorded 2026-09-23 gate is my parity evidence.
- Runtime/UPLC semantics of the locked forms (no compiler execution past `parse`; the route
  cannot parse the locked surface at base — that is the A6 posture).
- The other four languages' artifacts of this unit (each has its own reviewer); their
  LIMITATIONS sections were audited only for the CU-144 status token (OB-3) and posture
  divergence (OB-7). The other four parse routes were not run (the ask names the cabol route).
- The translator's self-report: not in the repo, not requested, not reconstructed (bias control).
- `Ledger.Interval`'s re-export hop inside plutus-apps (the module is absent from the sparse
  pinned checkout); I verified the semantics in the pinned `plutus` checkout's V1 Interval.hs
  instead — the same file the cardalog section cites.
- Corpus repository git metadata (the snapshot is a plain checkout; provenance rests on the
  path/commit-pin/sha256 triple, all matching).
