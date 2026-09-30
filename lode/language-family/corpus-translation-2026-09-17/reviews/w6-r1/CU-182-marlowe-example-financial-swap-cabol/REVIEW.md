# REVIEW — CU-182-marlowe-example-financial-swap x cabol (W6 round 1)

**VERDICT: ACCEPT** (a6_confirmed = true; route rejects the locked surface, so the
artifact is eligible to be recorded **accepted-pending-route** per plan §8 A6 / rubric §5)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.cabol` (825 lines)
- sha256 `1a31567aab14542b9069f7b1290a4524c85678cf4d698e338b00b1e733fc4fc8` — verified equal to the ask (`shasum -a 256`, this session)
- Corpus source: `marlowe-cli/test/inline/role-based/cli/swap-of-ada-for-ada.yaml` @ `99f432d8ef9dbd1b52b7fa089254de15913b490f` (local snapshot dir `99f432d8ef9d`), read in full (187 lines);
  sha256 `01153ef6a1215633de66b4bc5c4b7d87e4ad8261e759afb805e9d2fb6382095b` — verified equal to the ask
- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution direction
  (CLAUDE.md "Fourth review-provider substitution"); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 1 (campaign plan T-21).
  Reviewer is not the author lane; the translator self-report was neither requested nor reconstructed.
  SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as claims under audit, credited as proof of nothing.

## 1. Fidelity (blocking) — PASS

The on-chain subject is the Initialize `source` contract tree (yaml 36-89) under the pinned
Marlowe V1 semantics — the W6 model-translation track named by the ask. Every policy-bearing
literal, branch, operator and state transition is traced or recorded:

- Offer `multiply: 1000000 times: 30` (yaml 40-42) → `WS-OFFER-AMT ... VALUE 30000000`
  (artifact :331); counter `times: 25` (yaml 53-55) → `WS-COUNTER-AMT ... VALUE 25000000`
  (:332). The multiply-out is exactly `evalValue` Constant/MulValue (Semantics.hs 465-475,
  verified in the pinned snapshot).
- Outer When timeout `1929587625000` (yaml 88) → `WS-OFFER-BY` (:334); inner `1961123625000`
  (yaml 86) → `WS-SWAP-BY` (:336). Correct stage attribution: stage 2 is past the consumed
  outer When, so only the inner fence stands (:649-651 uses WS-SWAP-BY in the stage-2 arm).
- Role parties `role_token: Ada provider` / `Other provider` (yaml 39/47/52/60/69/72/81/84) →
  `WS-ADA-ROLE PIC X(12) VALUE "Ada provider"` / `WS-OTHER-ROLE PIC X(14) VALUE "Other provider"`
  (:340-341; both literals exactly fill their PIC widths).
- Token `currency_symbol: '' / token_name: ''` (yaml 43-45 etc.) → `WS-ADA-POL/WS-ADA-NAME
  PIC X(1) VALUE x""` (:350-351).
- Deposit equality, all four fields per `applyAction` — verified in the snapshot:
  `accId1 == accId2 && party1 == party2 && tok1 == tok2 && amount == evalValue` (Semantics.hs
  683-693) — spelled leg for leg in both arms (account :531-544/:656-669, party :545-558/
  :670-683, token :559-572/:684-697, quantity :573-575/:698-700), with Address shapes
  explicitly rejected (`Constr 0` arms), matching `Party = Address | Role` (Types.hs 122-126).
- When fences, decision-exact against the snapshot: `endTime < timeout` → inputs applicable,
  `timeout <= startTime` → timeout continuation, else ambiguity error (Semantics.hs 620-630,
  read verbatim). Deposit arms require `WS-VALID-TO IS LESS THAN WS-OFFER-BY/WS-SWAP-BY`
  (:521-523, :649-651 — strict). Close arms require trimmed `startTime = max(low, minTime) >=
  timeout` as two `IS LESS THAN` legs on `tx-valid-from` and the datum minTime (:766-770,
  :788-792) — exactly `fixInterval`'s `newLow = max low curMinTime` (Semantics.hs 446-463,
  verified verbatim). I checked the boundary algebra: the two When branches are mutually
  exclusive (endTime ≥ startTime always after trim), so the two-leg spelling is decision-exact,
  and the ambiguous span and pre-timeout useless-transaction error (Semantics.hs 815-822,
  verified `TEUselessTransaction`) both reject here.
- `IntervalInPastError` (endTime < minTime, Semantics.hs 460-462, verified) → the pre-dispatch
  leg :451-454; `InvalidInterval` (high < low) honestly recorded as ledger-unvalidatable, no
  leg spent (banner :137-140).
- Pay legs (yaml 62-85) → combined payout sum `>= 55 ADA` at the role-payout address plus
  keyed fail-closed rejection (:740-754); both timeout closes → close arms with 0-continuation
  census; stage-2 refund (:794-822) keyed fail-closed. Grounding verified: continuation output
  exists only when accounts non-empty (Run.hs 1032-1044, verbatim), Party-role payouts carry
  `buildRoleDatum (rolesCurrency, role)` with `ensureMinUtxo` (Run.hs 1056-1059, Export.hs
  676-680, verbatim), role authorization via spent role tokens mirrors the CLI's input-party
  role extraction and `singleton rolesCurrency role 1` outputs (Run.hs 1069-1075, 1088-1094,
  verbatim).
- Off-chain scope (CreateWallet/Fund, role-token Mint, Initialize/AutoRun submissions,
  CheckBalance, Prepare windows, Withdraw — yaml 7-19, 21-27, 31-91, 95-185, 111-151, 165-185)
  dropped with an explicit dropped-not-silenced disclosure (banner :72-82) — correct per CBL-29:
  these are marlowe-cli driver choreography; `rolesCurrency` is a contract parameter
  (MarloweParams, Semantics.hs 427-430, verified) relocated per CBL-30(3) to `WS-ROLE-CURRENCY
  VALUE SPACES`.
- Model encodings (fused `Constr 0 (stage, minTime)` datum; flattened one-level input tags
  0/1/2 with the four deposit fields carried) are disclosed at length (banner :84-129), and
  the wire-numbering citation is accurate: `makeIsDataIndexed ''InputContent [('IDeposit,0),
  ('IChoice,1),('INotify,2)]` / `''Input [('NormalInput,0),('MerkleizedInput,1)]` (Types.hs
  1117-1120, read verbatim in the snapshot).
- Net acceptance relation (banner :278-301, LIMITATIONS :16): I re-derived it independently
  and agree — fences/census/restatement exact; two disclosed one-directional `>=` legs; the
  two settlement arms strictly stronger (reject); one disclosed weaker corner (an INotify
  input at a passed fence errors in the source via `ApplyNoMatchError`, Semantics.hs 736-741
  verified verbatim, but can pass the close arms here) — recorded in banner :255-271 and
  LIMITATIONS :13. The as-shipped placeholder behavior claim (SPACES → deposit arms and
  stage-2 close reject fail-closed, stage-1 close stays decision-exact) traces correctly
  through the probe semantics.

No silent simplification found; no purpose swap (A9: spending validator, TAG 1 boundary,
`* purpose: spending` in banner :8).

## 2. Surface legality (blocking) — PASS

Every construct individually checked against LOCK / FC00-FC07 / grammar / compiler catalogue
/ accepted prior-wave precedent:

- Locked tagged LINKAGE shape (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`, `02 TX-INFO ... TAG 0.`,
  FILLER+`*>` slots, `03 TIME-RANGE USAGE POSIX-TIME-RANGE.`, `02 REDEEMER USAGE DATA.`,
  `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` /
  `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.`) — identical to
  LOCK:10-37. No `SCRIPT-PURPOSE.` — correct for the tagged linkage per CBL-04.
- `03 SWAP-STATE USAGE DATA OPTIONAL.` untagged — CU-017:109 and CU-142:268 spelling
  (accepted artifacts).
- `EVALUATE MATCHING` with `WHEN CONSTR n (binds)` — FC05:68-83. Nullary `WHEN CONSTR 2 ()`
  — CU-005:119/129/133 (pilot r1-ACCEPT) and CU-017:121/123. All 9 EVALUATE MATCHING
  statements carry `WHEN OTHER` (mechanically counted: 9/9) — CBL-14/15.
- `EVALUATE MATCHING REDEEMER` and on WORKING-STORAGE `USAGE DATA` bind targets — CU-142:284,
  :424, :426; CU-146:224. Nested EVALUATE inside WHEN arms and `PERFORM` inside arms —
  CU-142:284-296.
- All eight CALL probes exist in the compiler dispatch with matching arities:
  `tx-valid-from`/`tx-valid-to` (no USING; transform.ml:2733-2755 at HEAD),
  `value-spent-of-asset (policy,name)` (:2758-2774), `count-tx-inputs-at-script (hash)`
  (:2799-2814), `count-tx-outputs-at-script (hash)` (:3082-3097),
  `sum-output-value-at-script (hash,policy,name)` (:1512-1543),
  `sum-output-value-at-address (address,policy,name)` (:1544-1546, :3174-3210),
  `read-output-datum-field-int (hash,idx)` (:3230-3253). Presence at the base pin
  `2c2700dc` confirmed via `git show` (read-only).
- `FUNCTION EQUALS-BYTES` — grammar §6 function catalogue (Formal Grammar :210); `NOT
  <condition>` — grammar §6 condition production; accepted precedent CU-007/CU-040/CU-142.
  `COMPUTE x = a + b` — grammar §5 (:143); accepted precedent CU-007/CU-008/CU-010/CU-023/
  CU-039/CU-056. `VALUE x""` on `PIC X(1)` — CU-142:192-193 verbatim spelling. VALUE
  continuation lines (:334/:336) — CU-029/CU-131/CU-205 precedent. `VALUE SPACES`
  placeholders — CBL-30(3) CU-084 convention.
- PIC widths nominal for bytestrings (`X(12)/X(14)/X(28)/X(57)`) — same class as CU-142's
  `X(28)/X(1)`; and I verified in the compiler that the bind does not truncate:
  `unwrap_for_bind` (transform.ml:3964-3982) selects `PUnBData` by PIC *type* only and binds
  the full bytestring, so a longer attacker role-name still fails `EQUALS-BYTES` against the
  exact-width literal — the banner's no-truncation claim (:313-316) is true.
- Fixed columns (CBL-02): divisions/paragraphs at col 8, sentences col 11+, comments `*` col 7,
  no tabs (grep: 0), no sequence-area content. No invented syntax, no host-language paths, no
  imports, no embedded UPLC (A7). Route behavior is not the legality test; the rejection at
  393:36 is the sanctioned locked `TAG 0` form (see class 6).

## 3. Idiomaticity (quality) — PASS (no revise findings)

Verb-noun paragraphs (VALIDATE-SWAP, CHECK-OFFER-STAGE, PLAY-OFFER-DEPOSIT,
CLOSE-OFFER-TIMEOUT, ...), `WS-` scratch groups (CBL-21), numbered policy-step comments
(FC04:49-70 convention), banner-documented datum shapes (FC05:6-32 convention), single
`ACCEPT.` exit (:467) with `REJECT BECAUSE` on every failure path (CBL-07). Reason literals
are distinct per leg within each paragraph; cross-arm repetition of the same leg's literal
("CLOSE MUST NOT LEAVE A CONTINUATION" ×3, "STATE INPUT NOT FOUND" ×2) matches the accepted
CU-145/CU-146 convention (CU-145: 24 literals / 7 distinct). Seven lines exceed col 72 —
disclosed in LIMITATIONS with exact classes, and I verified there are exactly 7 (:5,:6 pinned
header keys, :19,:404 banner comments, :661,:675,:710 reason literals); FC00/FC04/FC05 and
accepted CU-142 exceed 72 likewise, so this is consistent campaign convention, not a
deviation.

## 4. Honesty (blocking) — PASS

Every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim I audited verified against
reality (none credited as proof beforehand):

- Both sha256s re-hashed by me (see header). Twin-row claim verified in the registry
  (read-only): units.jsonl rows 111 (CC-0172/CU-172) and 115 (CC-0182/CU-182) both pin source
  sha256 `01153ef6…` at commit `99f432d8…`, and row 115's notes name `open-swap-for-ada.yaml`
  as the secondary variant exactly as the banner states (:49-56).
- Semantics/Types/Run/Export citations spot-checked verbatim in the pinned snapshot — all
  exact: When fence (Semantics.hs ~621-630), fixInterval (446-463), applyAction (683-693),
  MarloweData/MarloweParams (421-430), evalValue (465-475), refundOne (527-537), giveMoney
  (576-581), ApplyNoMatchError (736-741), applyAllInputs (758-790), TEUselessTransaction
  (815-822), TimeInterval inclusive (Types.hs 154-155), input encodings (Types.hs 1117-1120),
  Run.hs 1032-1044/1053-1059/1069-1075/1088-1094, Export.hs 676-680.
- "Seven lines exceed col 72" — verified exactly 7 with the stated classes (see class 3).
- Probe-catalogue claims verified against transform.ml (see class 2), including the negative
  claim: the enumerated CALL catalogue (27 spellings via their `requires` error strings) has
  no address-keyed datum reader, and `read-output-datum-field-int` "finds the first output at
  [script-hash]" (transform.ml:3230-3253 doc, verbatim) — instance-blind, so two-payee payout
  attribution is genuinely inexpressible and the keyed fail-closed legs rest on a real gap.
- Parse-gate record reproduced identically (see class 6).
- No overstated fidelity: the net-acceptance paragraph claims *less* fidelity than the arms
  deliver on the exact legs, and every weaker corner (INotify corner, `>=` one-directional
  legs, instance-blind census, ADA-only probes, stage-datum relocation) appears in both banner
  and LIMITATIONS.

## 5. License/provenance (blocking) — PASS

Header banner (:1-12) carries all A1 fields — unit-id, corpus-row CC-0182, repo
marlowe-lang/marlowe-cardano, pin 99f432d8… (full 40-char), source path, source sha256
(matches my hash), license Apache-2.0 (matches catalogue row CC-0182), base commit 2c2700dc…,
date 2026-09-30, lane `w6-cu-0182-cabol` (unit-based, CBL-30(2)). `reviewer: queued` is
correct — this is the artifact's first review round. Apache-2.0 is permissive; no GPL/AGPL
hygiene issue (A8). SOURCE.md repeats the block consistently.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cabol section) records command (`dune exec cabol -- parse <artifact>`,
executed via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced the gate myself
from the repo root with the exact binary the ask named:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.cabol
error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-182-marlowe-example-financial-swap/CU-182-marlowe-example-financial-swap.cabol:393:36
... Error: Unknown keyword '0'   (pointing at the TAG 0 token of line 393)
EXIT=1
```

Same exit code, same file:line:col (393:36), same error class as the recorded diagnostic
(the path spells relative because I passed a relative argument; VERIFICATION.md's absolute
spelling corresponds to the absolute-argument form). Line 393 is `01 SCRIPT-CONTEXT USAGE
DATA TAG 0.` — the same locked form whose rejection the style guide documents for LOCK
itself (`Unknown keyword '0'`, A6 caveat). The failure therefore stems from a sanctioned
locked-surface form, reproduced and logged — evidence, not a defect.

## A6 determination

**a6_confirmed = true**: (a) every locked-surface form the artifact uses is
authority-sanctioned (verified form-by-form in class 2), and (b) the parse failure is
reproduced by me and logged in VERIFICATION.md. Per the verdict law, the artifact may be
recorded **accepted-pending-route**.

## Recorded observations (non-blocking; no revise round demanded)

1. **transform.ml citation numbering** — banner :142-144 cites "transform.ml 2733-2737, read
   at the base pin" for the time-probe behavior. At the base pin `2c2700dc` that content sits
   at transform.ml:2690-2695 (verified via `git show`; 2733-2737 at the base pin is the
   `value-paid-to-pubkey` doc). 2733 is the *current-tree* numbering. The cited content
   ("return the ... Finite bound as an integer ... Errors at runtime if the bound is
   NegInf/PosInf") is verbatim-identical at both revisions, so the pointer error cannot
   mislead the policy audit; still, the number/pin pairing is wrong and the controller may
   want the banner line corrected when reconciling the wave (same class likely recurs in the
   CU-172 twin).
2. **Payout-gap justification wording** — banner :225-230 justifies the keyed fail-closed
   legs with "no probe in the V3 table reads an output datum at a non-own script address".
   The sharper, load-bearing reason (verified in class 4) is that `read-output-datum-*` is
   keyed by script hash — which *could* name the payout script — but reads only the *first*
   output at that script, so attribution across the two settlement payout outputs is
   inexpressible. The artifact does disclose the instance-blindness separately (:249-253),
   and the disclosed consequence ("a tx paying all 55 ADA under one role's payout datum
   passes the value legs" — then hits the keyed reject) is accurate, so the posture and its
   disclosure are sound; only the sentence-level reason is looser than it could be.

## Checks run (this session, by me)

1. `shasum -a 256` on the artifact and the pinned corpus yaml — both match the ask (see header).
2. Read the corpus yaml in full (187 lines); traced every policy literal into the artifact.
3. `_build/install/default/bin/cabol parse <artifact>` from repo root → exit 1, diagnostic
   `...cabol:393:36` `Unknown keyword '0'` (reproduction, class 6).
4. Read LOCK, REVIEW-RUBRIC.md, sections/cabol.md in full; grammar §5/§6 productions;
   transform.ml probe dispatch, `unwrap_for_bind`, `read_output_datum_field_int`;
   catalogue enumeration via `requires` error strings; `git show 2c2700dc:src/cps/transform.ml`
   probes (base-pin presence + line drift).
5. Snapshot verification reads: Semantics.hs (421-430, 446-463, 463-476, 525-538, 574-600,
   615-635, 680-695, 735-742, 757-796, 813-823), Types.hs (150-158, 1114-1122),
   marlowe-cli Run.hs (1030-1094), Export.hs (676-680).
6. Precedent greps across accepted pre-W6 artifacts: nullary `WHEN CONSTR n ()` (CU-005,
   CU-017), untagged `USAGE DATA OPTIONAL` (CU-017:109, CU-142:268), `EVALUATE MATCHING
   REDEEMER`/on WS targets (CU-142, CU-146, CU-138), `VALUE x""` (CU-142:192-193, CU-146),
   `COMPUTE` (CU-007/008/010/023/027/028/039/053/056), VALUE continuations (CU-029/131/
   132/205/210/213), `NOT FUNCTION EQUALS-BYTES` (CU-007/040/142 et al.), reason-literal
   repetition calibration (CU-142 1:1, CU-145 24:7, CU-146 13:5, CU-182 48:22).
7. Mechanical structure checks: 9/9 EVALUATE MATCHING with WHEN OTHER and END-EVALUATE; 0
   tabs; column starts (col 8 divisions/paragraphs, col 7 comments); exactly 7 lines >72
   chars with classes; line 393 identity.
8. Registry reads (read-only): units.jsonl rows 111/115, catalogue-map.jsonl CC-0182.

## Not checked (stated)

- No `dune build` / `make` (forbidden by the ask); the `_build/install/default/bin/cabol`
  binary was used as found and was not rebuilt.
- No UPLC compilation or execution of the artifact (impossible on the pre-lock route by
  design; the parse gate is the mechanical evidence per A5/A6).
- Run.hs/Export.hs/Semantics.hs citations beyond the regions listed in check 5 were accepted
  on the accuracy pattern of the verified regions, not individually re-read.
- The unit's other four language artifacts (.pascard/.abas/.karda/.clog) and their
  SOURCE/LIMITATIONS sections — out of scope for this one-artifact review.
- review-log.jsonl / coverage.jsonl current contents (campaign ledgers, read-only law; not
  needed for the verdict).
- Whether the CU-172 twin cell (same pinned source) receives a consistent policy story is a
  controller-level reconciliation (CBL-29) recorded in the banner, not decidable from this
  cell alone.
