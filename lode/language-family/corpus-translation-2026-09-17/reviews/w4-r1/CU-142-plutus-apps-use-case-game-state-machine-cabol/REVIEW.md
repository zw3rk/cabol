# REVIEW — CU-142-plutus-apps-use-case-game-state-machine x cabol (W4 round 1, campaign plan T-21)

**VERDICT: ACCEPT** — zero blocking findings in any of the six rubric classes.
**a6_confirmed: true.** Recommended coverage state: **accepted-pending-route**
(the pre-lock route rejects at the artifact's first locked-surface form, the
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line — the same rejection class the
byte-locked fixture LOCK itself takes (`10:36`, `Unknown keyword '0'`); the
failure is reproduced and logged — §6, and every form the artifact uses is
authority-sanctioned — §2). Remaining notes are non-blocking observations
(O-1..O-4) and one controller-reconciliation note (C-1); none consumes a
revise round.

Reviewer identity: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28
fourth substitution direction (CLAUDE.md), after the Kimi allowance was
exhausted. Review date 2026-09-28; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W4 review round 1 (campaign plan
T-21). Reviewer is not the author lane (lane `w4-cu-0142-cabol`); no
translator self-report was requested, reconstructed, or consulted (bias
control, plan §9) — the unit companions (SOURCE.md / LIMITATIONS.md /
VERIFICATION.md) were audited as claims, never credited as proof.

Artifact reviewed (pinned bytes):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.cabol`
— sha256 re-computed this session:
`1601a59ebf73c7f5ca3bbdc0275b3b3795e5701eebf83358ab43e89c129dd59e` — matches
the review ask's pin (450 lines).

Source of record (read IN FULL this session, 274 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/GameStateMachine.hs`
— sha256 re-computed this session:
`379c88ce361535611754df4b6a45b824497a7956f9dd7b369a417cc1decfa12a` —
matches the corpus pin and the artifact header.

---

## 0. What this review is

Senior review of one W4 wave cell (cabol) against
`lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`. Style
authorities used: `sections/cabol.md` (CBL-01..CBL-30), the locked exemplar
`test/family/locked_fc01/family_vesting_claim.cabol` (read in full), the
FC00–FC07 canonical set (FC05 and FC06 read in full; the others consulted via
the style guide's citations), the Phase 8 authority
(`phase8-action-ledger.json` LD-C3 read), and accepted prior-wave precedents
(CU-135 W2-r1 ACCEPT, CU-040 W1-r1 REVISE / W1-r2 ACCEPT — both review
dossiers read). All base-commit claims below were checked with
`git show 2c2700dcc…` (read-only); no builds, no corpus execution, no writes
outside this dossier.

---

## 1. Class-by-class scoring

### Class 1 — Fidelity: **PASS** (no finding)

The on-chain subject is correctly identified: the state-machine validator
(`mkValidator` 229-231 = `SM.mkValidator` over `machine` 223-227, built with
`SM.mkStateMachine Nothing` at source line 225). Every policy-bearing element
of the source's `transition` (191-219) plus the framework checks the compiled
validator actually enforces is either traced in the artifact or recorded in
LIMITATIONS.md:

- **State sum dispatch** — GameState declaration order (source 156-163:
  Initialised/Locked/Finished) → `WHEN CONSTR 0/1/2` with payload binds
  `(WS-MPH, WS-TN, WS-SECRET)` / `()` (artifact 280-315). Verified against
  `unstableMakeIsData` declaration-order ordinals (source 268-273; the same
  encoding CU-040 r1 verified against scalus's ToDataMacros, and standard
  PlutusTx).
- **Input sum dispatch** — GameInput (source 180-187: MintToken=0 with no
  fields; Guess=1 with `[Address, ClearString, HashedString, Value]`) →
  `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 (WS-RECIPIENT, WS-GUESS,
  WS-NEXT-SECRET, WS-TAKEN-OUT)` in exact field order (artifact 284-294,
  298-308). ✓
- **Undefined transitions reject** — source 219 `_ -> Nothing` = framework S6
  (`OnChain.hs:140` `Nothing -> trace "S6" … False`, verified at the pinned
  file) → the four REJECT arms "GUESS BEFORE LOCK…", "MINT AFTER LOCK…",
  "GAME IS ALREADY FINISHED", "GAME STATE NOT RECOGNISED" + the outer WHEN
  OTHER (artifact 289-314). ✓
- **MintToken leg** — `mustMintCurrency mph tn 1` (199) →
  `CALL "value-of-mint-asset" USING WS-MPH WS-TN … IS NOT EQUAL TO 1 → REJECT`
  (artifact 348-352); the V2 check is exact per-asset mint equality
  (`plutus-tx-constraints OnChain/V2.hs:105-107`:
  `Value.valueOf (txInfoMint …) (mpsSymbol mps) tn == v` — read at the pinned
  repo). Continuation `Locked mph tn s` with unchanged value (200-205) →
  output census ≥1 + inline-datum field reads 0/1/2 compared against the
  datum-bound (mph, tn, s) (artifact 353-376) + output lovelace ≥ input
  lovelace (377-385; the framework's own own-output/MustPayToAddress check is
  `>=` — `V2.hs:123-124` `vl leq valuePaidTo`). The two inexpressible tails
  (continuation GameState tag; non-ada value components) fail closed keyed to
  the gap (386-387) — exactly the CU-040-r2 / CU-135 accepted posture
  (CBL-28(b) after the full expressible prefix, per the CU-040 r1 F-1 ruling).
- **Guess leg** — `checkGuess` (176-177, applied 207) → `CALL "sha256"`
  + `FUNCTION EQUALS-BYTES` against the bound 32-byte digest (artifact
  414-418); the base-pin lowering chain verified end-to-end: dispatch-table
  row `("sha256", unary_primop PSha256 …)` (`src/cps/transform.ml:3514` at
  2c2700dcc) → `PSha256 -> Sha2_256` (`src/uplc/codegen_textual.ml:137`) and
  `| PSha256 -> fprintf fmt "sha2_256"` (`src/cps/cps_pp.ml:55`) — exactly
  the source's `sha2_256`. `mustMintCurrency mph tn 0` (209) → mint-quantity
  `IS NOT EQUAL TO 0 → REJECT` (419-423). Token delivery
  `mustPayToAddress recipient (token mph tn)` (208, singleton 1 at 152-153) →
  credential dispatch (PubKey → `value-paid-to-pubkey (pkh, mph, tn) >= 1`;
  Script → REJECT, disclosed strengthening; malformed → REJECT)
  (424-445). The Finished-vs-Locked branch selection on the ada part of
  `oldValue - takenOut` (210-215) is inexpressible (takenOut is a redeemer
  Value no probe decomposes) and fails closed keyed to that gap (446-447),
  with the S3 whole-value-zero tail (`OnChain.hs:130`, verified) and the
  Locked-branch continuation legs recorded as riding on it (LIMITATIONS
  lines 11-12). ✓
- **S1/S2 no-op legs** — S1 is the always-true default
  (`OnChain.hs:94` `smCheck = \_ _ _ -> True`, verified); S2 is the Nothing
  thread-token pass-through (`ThreadToken.hs:95` `checkThreadToken Nothing _ _
  _ = True`, verified; machine built with Nothing at 225). Neither yields a
  leg — the banner says exactly this and it is correct. ✓
- **GameParam** — source 189-190 documents it parameterizes the script
  address only; the transition binds it `_` (193). No leg, nothing relocated,
  nothing fabricated — recorded (banner 64-68). ✓
- **Purpose** — the module's `mintingPolicy` (240-241) is the framework's
  forwarding policy with no authored conjunct; the artifact declares purpose
  spending in the header banner, states that every policy leg the forwarder
  gates is enforced inside the spending validation (the L9 mint equalities),
  and that non-spending invocations reject at the TAG 1 boundary (LD-C3).
  Dual-purpose handling is honest and follows the CU-084 forwarder ruling —
  judged as a recording, it is complete (see C-1 for the cross-language
  reconciliation note).
- **Off-chain scope** — contract/lock/guess endpoints, schema, error types,
  covIdx dropped per the campaign's on-chain subject rule, disclosed not
  silenced (banner 154-159; LIMITATIONS line 20). The `Eq GameState`
  instance (167-172) is SM-runner machinery, not validator policy — not
  itemized, correctly not a leg.
- **No silent simplification found.** The net acceptance relation stated
  ("accepts nothing where the source conditionally accepts — strictly
  stronger", banner 170-175) is structurally true: both PERFORMed paragraphs
  end in an unconditional REJECT (386-387, 446-447) and every other arm
  rejects directly; the post-END-EVALUATE `ACCEPT` (316) is unreachable
  (REJECT/ACCEPT are terminal halts at the base pin —
  `AcceptStmt -> THalt` in `src/cps/transform.ml` at 2c2700dcc) — the same
  accepted structure as CU-135:258.

### Class 2 — Surface legality: **PASS** (every form used is authority-sanctioned)

- Locked tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` /
  `02 TX-INFO USAGE DATA TAG 0.` / `03 FILLER USAGE DATA. *> …` /
  `02 REDEEMER USAGE DATA.` / `02 SPENDING-INFO USAGE DATA TAG 1.` with
  `03 SPENDING-REF USAGE DATA TAG 0.`, `04 TX-ID PIC X(32) USAGE
  BYTE-STRING.`, `04 TX-INDEX USAGE INTEGER.` (artifact 234-263) — line-for-
  line the LOCK fixture's shapes (LOCK:10-37) under CBL-09. `03 GAME-STATE
  USAGE DATA OPTIONAL.` without TAG = the accepted CU-135:218 spelling
  (payload is itself a sum; EVALUATE MATCHING dispatches).
- No `SCRIPT-PURPOSE.` paragraph on the tagged-linkage artifact — correct
  under CBL-04/LD-C3 (the only occurrence of the string is the banner
  comment at line 38 explaining the absence; verified by grep). Purpose is
  stated in the A1 banner (`* purpose: spending`, line 8).
- EVALUATE MATCHING with `WHEN CONSTR n (binds)` / `WHEN OTHER` /
  `END-EVALUATE` = FC05:68-88 (CBL-15); nested EVALUATE inside WHEN branches,
  EVALUATE MATCHING on the LINKAGE `REDEEMER`, EVALUATE MATCHING on
  WORKING-STORAGE bind targets (`WS-RECIPIENT`, `WS-CRED`), and empty bind
  lists `()` — all present in accepted CU-135 (240, 233-249, 424-445 there).
- Every CALL name exists in the base-pin dispatch table with matching arity
  (`git show 2c2700dcc…:src/cps/transform.ml`): sha256 (unary, :3514),
  value-of-mint-asset (2 + RETURNING, :2676-2681), value-paid-to-pubkey
  (3 + RETURNING, :2741-2752), count-tx-inputs-at-script (1, :2755-2768),
  count-tx-outputs-at-script (1, :1397ff), sum-input/output-value-at-script
  (3, :1503/:1512/:1535), read-output-datum-field-bytes/data (2 with integer
  literal index, :3329-3375), data-equals (2, :2970-2982). `FUNCTION
  EQUALS-BYTES` sanctioned (`transform_expr.ml:877` at the base pin; grammar
  doc line 210; used by 16 accepted corpus artifacts).
- Hygiene: no tabs, no trailing whitespace, division/section/01/paragraph
  names all start at column 8 (Area A), sentences at column 12+ (Area B),
  comments at column 7 — checked mechanically (see §6). One comment line >80
  chars (line 6, the source-sha256) — same convention as accepted CU-135 and
  CU-040 (each also exactly one). No `PROGRAM-ID`/`REMARKS`/`FILE SECTION`/
  `TRANSACTION SECTION`/`GO TO`/`GOBACK`/`STOP RUN`, no host-language
  spellings, no minting-shell FC04 forms (this is a plain spending artifact;
  the W4 minting-route composition hazard does not arise), no embedded UPLC,
  no pseudo-imports.

### Class 3 — Idiomaticity: **PASS** (non-blocking notes O-1..O-3 below)

Reads like the FC05/CU-135 family: named verb-noun paragraphs
(`VALIDATE-GAME-STATE-MACHINE`, `VALIDATE-MINT-TOKEN`, `VALIDATE-GUESS`,
CBL-20), `WS-` scratch groups (CBL-21), `PIC X(28)`/`X(32)`/`S9(18) COMP-5`
typing (CBL-22), numbered policy-step comments (CBL-23), distinct REJECT
reason literals per branch (CBL-07; 22 REJECT BECAUSE literals, all
distinct), EVALUATE with WHEN OTHER totality (CBL-14/15), `PIC X(1) VALUE
x""` ADA-selector idiom and the `WS-OWN-HASH PIC X(28) VALUE SPACES`
disclosed placeholder exactly as accepted CU-135:152/161-162 and CU-040
(CBL-30(3)).

### Class 4 — Honesty: **PASS** (no finding)

Every auditable claim in SOURCE.md / LIMITATIONS.md / the banner was tested:

- All source line citations in the banner verified against the pinned file
  (19-22, 72-77, 82-87, 145-146, 152-153, 156-165, 167-172, 176-177,
  180-187, 189-190, 191-219, 198-205, 206-218, 223-227, 229-231, 240-241,
  246-263, 265-266, 268-273 — all exact).
- All framework citations verified at the pinned repo:
  `OnChain.hs` 94/98-100/118/129-130/132-139/140 (grep-pinned exact line
  numbers), `ThreadToken.hs` 94-95, `V2.hs` 63-73/105-107/109-125.
- The inexpressibility claims were re-derived against the base-pin probe
  catalogue: no probe returns an output's whole datum (only indexed
  field reads), no probe enumerates a Value's asset map (only per-
  (policy,name) sums/counts), and nothing decomposes a redeemer-supplied
  Value — so the three recorded fail-closed gaps are true gaps, not skipped
  expressible legs (the CU-040 r1 F-1 failure mode does not recur here).
- The one internal tension — banner says the bind-unwrap/no-truncation
  semantics hold "at the base pin" while LIMITATIONS discloses the lane
  verified them at HEAD — was adjudicated by verifying at the base pin
  myself: `transform_evaluate_matching` at 2c2700dcc
  (`src/cps/transform.ml:3912-4000`) binds each field via `PHeadList` +
  `unwrap_for_bind` (PIC X/A → `PUnBData`, 9 → `PUnIData`, no PIC → raw
  Data + `mark_data_bound`) and binds the FULL value with no truncation
  anywhere; the PIC only selects the unwrap op. The banner's claim is TRUE
  at the base pin; the LIMITATIONS under-claims (honest in the cautious
  direction). No overstatement.
- VERIFICATION.md's recorded diagnostic is a truncated prefix of the actual
  first diagnostic line but carries the exact location; my reproduction
  matches it precisely (§6). No fabricated data found anywhere.

### Class 5 — License/provenance: **PASS** (no finding)

Header block (artifact lines 1-12) carries every A1 field: unit-id,
corpus-row CC-0142, source-repo IntersectMBO/plutus-apps, source-commit
dbafa0ffdc1b…, source-path, source-sha256 (matches my re-computation),
license Apache-2.0 (permissive — no GPL/AGPL hygiene issue, A8), purpose,
base-commit 2c2700dcc…, date 2026-09-28, lane `w4-cu-0142-cabol` (same
convention as accepted CU-135's `w2-cu-135-cabol`, CBL-30(2)), reviewer
`queued (…)` — correct for a round-1 artifact (the queued-plus-reviewer-id
form is only for artifacts already through an earlier round).
IDENTIFICATION carries CONTRACT-ID/AUTHOR/DATE-WRITTEN (CBL-03); four
divisions in order, closed by `END CONTRACT CU-142-GAME-STATE-MACHINE.`
(CBL-01); ENVIRONMENT carries COMPILER-TARGET CARDANO-UPLC-V3 (CBL-05).
Wave membership confirmed: `waves/W4-selection.md` lists row 142 /
CU-142 (line 76).

### Class 6 — Parse evidence: **PASS** (reproduced)

VERIFICATION.md records command, exit, mechanical state
(`parse-rejected-route-prelock`) and the first diagnostic line for the cabol
cell. I reproduced the gate myself (command and output in §6): exit 1,
location `234:36`, `Error: Unknown keyword '0'` — the artifact's first
locked-surface line (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`), i.e. the same
rejection class the style guide's A6 caveat documents for LOCK itself
(`10:36`). This is evidence, not a defect.

---

## 2. A6 determination

`a6_confirmed: true` — (a) every locked-surface form the artifact uses is
authority-sanctioned (LOCK / FC05 / FC06 / Phase 8 LD-C3 / style guide /
accepted CU-135+CU-040 precedents / base-pin CALL table — §1 class 2), and
(b) the parse failure is reproduced (by me, this session — §6) and logged in
VERIFICATION.md by the controller's mechanical gate.

---

## 3. Non-blocking observations

- **O-1 (citation drift, banner line 97).** The banner cites
  "cps_pp.ml 55, codegen_textual.ml 141" for the sha256 lowering. At the
  base pin, `cps_pp.ml:55` is exact but `PSha256 -> Sha2_256` sits at
  `src/uplc/codegen_textual.ml:137` (line 141 lands in the Keccak/
  verify-signature region). Substance verified TRUE at both files; only the
  second line number drifted (~4 lines). No policy content depends on it.
- **O-2 (nominal PIC X(64) guess width, artifact 220).** Disclosed in the
  banner and flagged in LIMITATIONS. I verified at the base pin that the
  WHEN CONSTR bind applies `PUnBData` to the whole field with no truncation
  (transform.ml:3912-4000 at 2c2700dcc), so the hashed guess is the full
  bytestring — faithful to `sha2_256 (C.pack guess)`. Same accepted posture
  as CU-135's disclosed WS-level `USAGE INTEGER` composition.
- **O-3 (unreachable ACCEPT, artifact 316).** Structurally identical to
  accepted CU-135:258; both PERFORMed paragraphs end in unconditional REJECT
  and REJECT is terminal, so the ACCEPT is dead code that keeps the FC05
  every-path-ends-in-ACCEPT shape (CBL-07). The stated net relation
  ("accepts nothing") is accurate because of this, not despite it.
- **O-4 (Address/credential shape claims, banner 56-59).** Plutus
  `Address = Constr 0 [credential, Maybe staking]`, `PubKeyCredential =
  Constr 0 [pkh]`, `ScriptCredential = Constr 1 [sh]` are not verifiable
  from the pinned corpus repo (plutus-ledger-api is a dependency, not
  vendored in plutus-apps). The claims match the standard PlutusTx
  declaration-order encoding and the same reading appears in accepted
  CU-135's banner ("full Plutus Address datums (nested constructor
  records)"); and the direction is safe — a wrong shape falls to
  `WHEN OTHER → REJECT`, a strengthening, never a weakening.

## 4. Controller-reconciliation note (not a cabol finding)

- **C-1 (cross-language purpose tokens).** The unit's five cells record
  different purpose tokens (cabol/karda: spending; pascard/adabasic:
  spending/minting dual; cardalog: minting+spending) for the same source.
  Each cell individually discloses its choice and its basis (the cabol cell
  follows the CU-084 forwarder ruling, as does karda's). CBL-29 assigns
  unit-level subject consistency to the controller — flagging for that
  reconciliation only.

---

## 5. What I did NOT check

- The controller's "90/90 provenance_ok" census (SOURCE.md) — campaign
  ledgers are outside this review's write scope and the claim is controller
  provenance; the per-unit provenance was independently re-verified instead.
- Cross-language artifact bodies (.pascard/.abas/.karda/.clog) — outside
  this cell's scope; only their recorded purpose tokens were read for C-1.
- No dune build / make / route beyond the named `parse` gate (forbidden by
  the ask; the installed `_build/install/default/bin/cabol` binary was used
  as-is and was current enough to reproduce the recorded gate exactly).
- No corpus code executed (hard law).
- The reviewer field was left `queued` — filling it is the controller's A12
  action, not mine.

## 6. Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` → `1601a59e…dd59e` (matches ask pin).
2. `shasum -a 256 <corpus GameStateMachine.hs>` → `379c88ce…fa12a` (matches
   corpus pin, artifact header, SOURCE.md).
3. Parse gate: `_build/install/default/bin/cabol parse
   examples/corpus-idiomatic/cardano-2026-08-29/CU-142-plutus-apps-use-case-game-state-machine/CU-142-plutus-apps-use-case-game-state-machine.cabol`
   → **exit 1**; first diagnostic line
   `…CU-142-…cabol:234:36: examples/corpus-idiomatic/…` with
   `Error: Unknown keyword '0'` pointing at
   `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` col 36 — matches
   VERIFICATION.md (exit 1, `234:36`, parse-rejected-route-prelock).
4. `git show 2c2700dcc…:src/cps/transform.ml` — CALL dispatch table
   (all ten spellings present) + builder arities (value-of-mint-asset 2,
   value-paid-to-pubkey 3, count/sum probes 1/3, read-output-datum-field-*
   2 with integer-literal index, data-equals 2) +
   `transform_evaluate_matching` unwrap semantics (PIC selects unwrap only;
   no truncation) + `AcceptStmt -> THalt` terminality.
5. `git show 2c2700dcc…:src/cps/transform_expr.ml` — `EQUALS-BYTES`
   (:877) and SHA-256 (:840-841) FUNCTION spellings;
   `src/uplc/codegen_textual.ml:137` and `src/cps/cps_pp.ml:55` —
   PSha256 → Sha2_256/sha2_256 lowering.
6. Pinned-repo reads: `GameStateMachine.hs` (full), `StateMachine/OnChain.hs`
   (S1/S5/S6 line-pinned), `StateMachine/ThreadToken.hs:88-101`,
   `plutus-tx-constraints OnChain/V2.hs:104-124` (L9 exact mint equality;
   La valuePaidTo ≥).
7. Precedent verification: CU-135 cabol (W2-r1 review dossier: VERDICT
   ACCEPT, a6_confirmed true) and CU-040 cabol (W1-r1 REVISE F-1 ruling;
   W1-r2 ACCEPT) read; artifact bodies of CU-135/CU-020 grep-compared for
   the probe spellings.
8. Style authorities: rubric, `sections/cabol.md`, LOCK fixture (full),
   FC05 + FC06 ref.cabol (full), `phase8-action-ledger.json` LD-C3 entry,
   `waves/W4-selection.md` (row 142 present).
9. Mechanical hygiene (python): no tabs, no trailing whitespace, Area A/B
   column discipline, one >80-col line (the sha256 comment — precedent-
   consistent), 22 distinct REJECT literals; grep: no SCRIPT-PURPOSE usage
   (banner comment only), no FC04 minting-shell forms, no banned paragraphs.

---

Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), 2026-09-28.
