# REVIEW — CU-170-marlowe-example-escrow × cabol (W6 round 1)

VERDICT: REVISE — one blocking finding (F-1: false as-shipped fail-closed claim;
exact corrections below). Not REJECT: every mechanical evidence claim in the unit
verifies true (hashes, parse diagnostic, block-balance counts) and the
with-constants translation is decision-exact against the pinned Marlowe V1
semantics (verified leg by leg); the false sentence is repairable in one
paragraph, matching the campaign precedent for a false fail-closed claim
(pilot CU-017 round 1, CBL-28: the review "forced" the corrected net-relation
sentence — a revise, not a reject).

a6_confirmed: true — every locked-surface form the artifact uses is
authority-sanctioned (verified field-for-field against LOCK, the grammar, the
shipped CALL dispatch table at the base pin, and accepted CU-146 compositions)
and the parse failure is reproduced and logged identically (F-9 below).

Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction (CLAUDE.md); date 2026-09-30; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 1 (campaign plan
T-21). Reviewer is not the author lane; the translator self-report was not
available to me (plan §9 bias control) — SOURCE.md/LIMITATIONS.md claims were
audited against reality and credited as proof of nothing.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.cabol`
Corpus source of record: `marlowe-cli/test/inline/role-based/cli/escrow.yaml` at
marlowe-lang/marlowe-cardano `99f432d8ef9dbd1b52b7fa089254de15913b490f`
(corpus row CC-0170, Escrow, Apache-2.0), read in full this session.

## Six scored classes

| # | Class | Result |
|---|---|---|
| 1 | Fidelity (blocking) | PASS with constants substituted — every policy-bearing literal, branch, operator and state transition traced; the only weaker leg (one-directional locked value) is disclosed |
| 2 | Surface legality (blocking) | PASS — every form sanctioned (LOCK field-for-field, grammar, base-pin CALL table, CU-146 compositions) |
| 3 | Idiomaticity (quality) | PASS — one citation-imprecision nit (F-2), two first-use-in-wave notes (F-3, F-4), all disclosed/flagged |
| 4 | Honesty (blocking) | FAIL — F-1: the repeated "as shipped … every arm rejects / strictly stronger overall" claim is false for one arm |
| 5 | License/provenance (blocking) | PASS — complete header and SOURCE.md; `reviewer: queued` correct for round 1 |
| 6 | Parse evidence (blocking) | PASS — gate reproduced exactly (exit 1, same first diagnostic line, rejection on LOCK's own `USAGE DATA TAG 0` form) |

## Findings

### F-1 — BLOCKING (class 4 honesty / CBL-28 net-relation): "as shipped every arm
rejects" is false — the stage-1 timeout arm accepts vacuously

Claimed (three places):
- Artifact banner lines 134-136: "As shipped (SPACES) every census/value probe
  reads 0 and every arm rejects: the fail-closed shipping posture (CU-146 note)."
- Artifact banner lines 210-211: "Net acceptance relation (CBL-28): as shipped
  (placeholder SPACES) every arm rejects - strictly stronger overall."
- LIMITATIONS.md:13 (cabol): "as shipped every probe reads 0 and every arm
  rejects (fail-closed shipping posture)."

Reality, by trace of the artifact's own code: `CHECK-TIMEOUT-1`
(artifact 397-414) has exactly two legs — the real `tx-valid-from` fence
(406-409, placeholder-independent) and
`CALL "count-tx-outputs-at-script" USING WS-OWN-HASH … IF WS-OUT-COUNT IS NOT
EQUAL TO 0 REJECT` (410-414). Under the shipped `WS-OWN-HASH PIC X(28) VALUE
SPACES` (artifact 255) the census matches no real script and reads 0, so the
`IS EQUAL TO 0` check passes vacuously; the paragraph returns through
`CHECK-STAGE-1`'s `WHEN CONSTR 2 ()` arm (391-392) to `VALIDATE-ESCROW`, which
falls through to `ACCEPT.` (372). So as shipped, a tx with datum
`Constr 0 (1)` — the real initial state (banner 93-100: stage 1 = the outer
When, accounts empty) — redeemer `Constr 2 ()` and validity starting at/after
T1 (2031-02-23) is accepted with nothing real verified: that arm is *weaker*
than the source as shipped, not "strictly stronger overall". I traced all ten
arms: the other nine do reject as shipped (stage 1 `Constr 0` via
`CHECK-ROLE-BUYER`; stages 2-4 choices via their role legs; stage 2-4 timeouts
via the payout ADA leg of `CHECK-CLOSE-*`, which reads 0 under the SPACES
address and fails `IS LESS THAN WS-PRICE`).

Cross-sibling confirmation: the same-wave CU-169 cabol review
(`reviews/w6-r1/CU-169-marlowe-example-zero-coupon-bond-cabal/REVIEW.md`,
F-5) verified that CU-169's banner *explicitly disclosed* the identical
mechanism ("the count-zero leg, which reads 0 for a SPACES hash and passes —
exactly as the banner states"). CU-170 asserts the opposite of its own code.

Why REVISE and not REJECT: the parse evidence is genuine and reproduced (F-9);
every mechanical self-check claim in LIMITATIONS.md:15 verifies (F-8); the
with-constants translation is faithful on every expressed comparison (F-5);
and the campaign's own precedent for a false fail-closed claim is a forced
correction in a revise round (CBL-28, recording the pilot CU-017 round-1
outcome), not a rejection for fabricated evidence.

Exact corrections for the fresh revise lane (either (a) alone, or (a)+(b)):
(a) Restore the claimed posture with a faithful leg — insert into
`CHECK-TIMEOUT-1` before the outputs census (artifact 410) the CU-146 census
idiom the artifact already uses in `CHECK-STEP` (602-606), with the same
reason literal:
```
           CALL "count-tx-inputs-at-script"
              USING WS-OWN-HASH RETURNING WS-IN-COUNT
           IF WS-IN-COUNT IS NOT EQUAL TO 1
               REJECT BECAUSE "STATE INPUT NOT FOUND"
           END-IF
```
With constants this is faithful (the timeout reduction consumes the single
state UTxO — the same scoping `CHECK-STEP` already asserts for steps); as
shipped the SPACES hash reads 0 and the arm rejects, making the banner and
LIMITATIONS sentences true.
(b) Alternatively (weaker fix), keep the code and correct the two banner
sentences (134-136, 210-211) and the LIMITATIONS.md:13 mirror to the accurate
relation, in CU-169's disclosure form: as shipped every arm rejects except the
stage-1 timeout, whose count-zero census passes vacuously. (a) is preferred.
The controller must mirror whichever correction into LIMITATIONS.md:13.

### F-2 — non-blocking nit (class 3): transform.ml citation range is a
HEAD-tree range labelled "at the base pin"

Banner lines 141-143: "the shipped V3 ScriptContext probe CALL table
(src/cps/transform.ml dispatch table at the base pin, 3609-3640)". At the base
commit `2c2700dcc4` the probe entries sit at ~3571-3583 and the table ends at
~3614 (`git show 2c2700dcc4…:src/cps/transform.ml`); 3609-3640 are the
working-tree numbers (probes at 3612-3626). The substantive claim is true — I
verified all eight CALL names used by the artifact ship in the base-pin table
— but the range should cite the base-pin numbers or drop "at the base pin".

### F-3 — non-blocking note (class 3): `MOVE` first corpus use this wave

`MOVE 2/3/4 TO WS-EXPECTED-NEXT` (389, 442, 480) is grammar-sanctioned
(`docs/CABOL - Formal Grammar Specification.md:140`,
`<move-statement> ::= MOVE <operand> TO <identifier>`) and is consumed by a
shared `PERFORM` paragraph (CBL-16), but no FC00-FC07 example and no accepted
prior-wave cabol artifact uses `MOVE` (CU-146/CU-138: zero hits; wave-internal
CU-174 uses it once). The banner flags the composition for review (238-240)
citing "the FC03 set-then-PERFORM shape" — FC03 actually sets via
`PERFORM VARYING`, so the analogy is loose; the components are nonetheless
sanctioned. No change required; recording for convention tracking.

### F-4 — non-blocking note (class 3): `PIC X(57)` payout-address placeholder
is a W6-internal convention

`WS-PAYOUT-ADDR PIC X(57) VALUE SPACES` (257) has no prior-wave precedent
(`grep -rl "PIC X(57)"` hits only the W6 Marlowe units CU-170/172/174/175/182);
CBL-22 pins widths only for key hashes (28) and tx ids (32). The sizing is
derived and disclosed in the banner (132-133: "full address bytes; X(57)
covers both payment-credential forms") and is wave-consistent. No change
required.

### F-5 — Fidelity trace (class 1, PASS with constants)

Source term (escrow.yaml 41-136) vs artifact, decision for decision:

- Four fences: WS-T1..T4 = 1929587625000 / 1961123625000 / 1992659625000 /
  2024195625000 (artifact 260-267) = yaml 135 / 133 / 131 / 129 exactly.
  Banner's date glosses 2031-02-23 / 2032-02-23 / 2033-02-22 / 2034-02-22
  verified by conversion (python3 `datetime.fromtimestamp`, UTC).
- Fence directions match pinned Semantics.hs `When` reduction (620-631, read):
  case arms require endTime < timeout (`IF WS-VALID-TO IS NOT LESS THAN WS-Tx
  REJECT` → accept iff valid-to < T, artifact 381-383 etc. = NotReduced
  applicability); timeout arms require timeout <= startTime (`IF WS-VALID-FROM
  IS LESS THAN WS-Tx REJECT`, 406-408 etc.); a straddling interval satisfies
  neither arm and rejects — matching `AmbiguousTimeIntervalReductionError`.
- Deposit: amount equality (`DEP-AMOUNT IS NOT EQUAL TO WS-PRICE REJECT`,
  386-388) = Semantics.hs:684-685 `amount == evalValue env state val` on the
  only deposit case (yaml 42-50, 50000000); party/account/token fixed by the
  term and disclosed as carried-in-the-encoding (banner 105-108).
- Six choices: id table (banner 111-118) matches yaml exactly — 1 "Everything
  is alright" Buyer [0..0] (yaml 53-61), 2 "Report problem" Buyer [1..1]
  (62-69), 3 "Confirm problem" Seller [1..1] (82-89), 4 "Dispute problem"
  Seller [0..0] (91-98), 5 "Dismiss claim" Mediator [0..0] (101-108),
  6 "Confirm problem" Mediator [1..1] (120-127); artifact CH-NUM checks
  0/1/1/0/0/1 respectively (431, 438, 469, 476, 507, 514) — exact singleton
  bounds; per-stage applicability (stage 2: ids 1-2; stage 3: 3-4; stage 4:
  5-6; others `REJECT`) matches NotAppliedAction for non-listed cases.
- Role authorization per acting party: CHECK-ROLE-BUYER/SELLER/MEDIATOR
  (565-591) via `value-spent-of-asset(role policy, role token) >= 1` — buyer
  for the deposit and choices 1-2, seller for 3-4, mediator for 5-6 — matching
  each `choice_owner`/`input_from_party` role token; timeout arms carry no
  role leg (faithful: a timeout reduction needs no authorization; banner
  216-218 discloses this deliberately). The spend-vs-minted caveat is
  disclosed (banner 145-154).
- Report pay (yaml 70-79) is internal (to an Account) → artifact `CHECK-STEP`
  re-lock leg `sum-output-value-at-script >= 50000000` (612-617) + successor
  stage 3 — faithful (giveMoney Account, Semantics.hs:576+ read);
  Dismiss pay (yaml 110-118) is external (to a Party) → `CHECK-CLOSE-SELLER`
  payout legs (636-647). Closes refund the owning account: alright→seller,
  confirm/dispute-timeouts→buyer (625-670) — matches refundOne semantics
  (527-539) and each account's contents per stage; stage-1 timeout close has
  empty accounts and only the no-continuation census (397-414) — correct.
- Continuation leg: `count-tx-outputs-at-script >= 1` +
  `read-output-datum-field-int(hash, 0) = expected next stage` (607-622) —
  the CU-146 census strengthening plus the readable Constr-0 stage payload;
  literal field index `0` is the implementation-required spelling
  (transform.ml:3279-3291, `OpInteger` only) with accepted precedents
  CU-008:314-315 and CU-213:482-483/669-670.
- Net relation with constants, as the banner states (212-225): exact on every
  expressed comparison; strictly stronger on batched multi-input txs (one
  input per redeemer, disclosed banner 199-202 and LIMITATIONS:10); weaker
  only on the one-directional (>=) locked-value leg, disclosed (banner
  186-192, LIMITATIONS:9) with the honest ground that the source's chain-level
  comparison lives in the compiled aiken blobs (`marlowe/scripts/*.plutus`
  exist as compiled artifacts; `Scripts.hs:13` reads
  `marlowe-rolepayout.plutus` — banner citation exact).
- Subject selection (CBL-29): the on-chain subject is the Initialize contract
  term; the wallet/Mint/CheckBalance/Prepare/AutoRun/Withdraw driver
  choreography is dropped with an explicit scope note (banner 227-232) — the
  row is a Marlowe contract definition, judged per the W6 rule against the
  pinned V1 semantics, not against a Plutus-port shape. Consistent with the
  unit's other languages (SOURCE.md) and the CU-169 sibling.

### F-6 — Surface legality (class 2, PASS)

- Locked LINKAGE mirrors LOCK field-for-field: `01 SCRIPT-CONTEXT USAGE DATA
  TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` with all sixteen TxInfo slots in
  LOCK's order (inputs…treasury donation), `03 TIME-RANGE USAGE
  POSIX-TIME-RANGE.`, `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE DATA
  TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE
  BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` (artifact 303-332 vs LOCK
  10-37); the unused signatories slot is `FILLER USAGE DATA. *> signatories
  (roles, not keys)` — CBL-09 skip form. No `SCRIPT-PURPOSE.` (correct for the
  tagged LINKAGE, CBL-04; purpose stated in banner line 8 `* purpose:
  spending`).
- `03 ESCROW-STATE USAGE DATA OPTIONAL.` — the untagged-OPTIONAL spelling,
  CU-146:205 exact; guarded by `IF ESCROW-STATE IS OMITTED` (LOCK:47's
  predicate) and dispatched by `EVALUATE MATCHING … WHEN CONSTR 0 (WS-STAGE)
  … WHEN OTHER` (CBL-15/FC05; the OPTIONAL+MATCHING and nested
  `EVALUATE MATCHING REDEEMER` compositions are CU-146:221-225 exact,
  including nullary `WHEN CONSTR 2 ()`).
- All eight CALL names ship in the base-pin dispatch table (verified via
  `git show 2c2700dcc4…:src/cps/transform.ml`): value-spent-of-asset,
  tx-valid-from, tx-valid-to, count-tx-inputs-at-script,
  count-tx-outputs-at-script, sum-output-value-at-script,
  sum-output-value-at-address, read-output-datum-field-int; every arity
  matches the implementation requirements (no-USING validity probes; 2-arg
  asset probe; 1-arg censuses; 3-arg sums; 2-arg datum-field read with
  integer-literal index).
- Word relationals only (`IS NOT LESS THAN`, `IS EQUAL TO`, …); `REJECT
  BECAUSE` with distinct literals; `ACCEPT.` last in the main paragraph;
  named verb-noun paragraphs; `END CONTRACT CU-170-MARLOWE-ESCROW.`;
  WORKING-STORAGE `WS-` scratch; `PIC S9(18) USAGE COMP-5` for times/amounts;
  `VALUE x""` ADA spelling (CU-146:163-164 exact); `VALUE SPACES` placeholder
  posture (CBL-30(3)/CU-084); four divisions in order; COBOL fixed columns
  match the LOCK/CU-146 scheme (col 8 headers/01s, col 11 sub-levels, col 12+
  sentences; max line 87 = the sha256 banner line, the accepted-wave
  convention — CU-146/CU-138/CU-135 all max 87).

### F-7 — Provenance (class 5, PASS)

Header (artifact 1-12) carries every A1 field: unit id, corpus row, repo, pin,
path, source sha256, license Apache-2.0 (permissive — no A8 issue), purpose,
base commit (matches the campaign pin), date, lane `w6-cu-0170-cabol`
(matches the accepted wave convention `w4-cu-0146-cabol` / `w2-cu-0138-cabol`
read this session), reviewer `queued` — correct: this artifact has not been
through an earlier round. SOURCE.md mirrors all fields; W6-selection.md:34
confirms row 170 = CU-170 CC-0170 Apache-2.0. Both sha256 pins verified (F-8).

### F-8 — Honesty audit of testable claims (class 4) — all verified except F-1

- Artifact sha256 `7e606da256e3edc960af965aaa631b1c7e08c47aa7f5a007852b77d658e2eb6d`
  and source sha256 `5efa64317554370e4d55758ca2d91406f2fa074d123978d5fa42541067cfdcfc`
  both reproduced by me (`shasum -a 256`).
- LIMITATIONS.md:15 mechanical claims all reproduced: 40/40 IF/END-IF, 5/5
  EVALUATE/END-EVALUATE, `WHEN OTHER` on all 5, 39/39 `REJECT BECAUSE`
  single-line literals, no forbidden constructs outside banner prose (my
  greps), column/layout clean against LOCK+CU-146 (my awk column census).
- Banner Semantics.hs citations all exact: When 620 (clause at 620-631),
  applyAction 684 (IDeposit equality arm) / 695 (IChoice bounds arm),
  giveMoney 576, refundOne 527, totalBalance 885, MarloweParams
  rolesCurrency 430, Scripts.hs:13 rolepayout — each read in the pinned tree.
- LIMITATIONS cabol entries 1-5 each map onto real code and real disclosures
  (>= locked-value leg at 615; one-input redeemer encoding at 379-395/425/463/501;
  min-ADA non-assertion; choice-id table; placeholder posture — the last only
  as falsified by F-1).
- SOURCE.md purpose sentence matches the artifact as read.

### F-9 — Parse evidence (class 6, PASS)

Command run from `/Users/angerman/Projects/zw3rk/cabol`:
`_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.cabol`
→ exit 1; first diagnostic
`error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.cabol:304:36`
— byte-identical to VERIFICATION.md's record (same command path, exit,
mechanical state, diagnostic). The rejection is on line 304
`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — LOCK's own line-10 form,
rejected by the pre-lock route exactly as the style guide's A6 caveat
documents for LOCK (`Unknown keyword '0'` at 10:36). Mechanical state
`parse-rejected-route-prelock` is correct; the failure is evidence of the
locked surface, not of an invented construct.

## Checks run (all executed this session)

1. `shasum -a 256` artifact and corpus source — both match the pins.
2. `_build/install/default/bin/cabol parse <artifact>` — exit 1, diagnostic
   above (reproduced VERIFICATION.md exactly).
3. Full read of `escrow.yaml`; literal-by-literal trace against the artifact
   (timeouts, price, six choices with owners/bounds, three role token names,
   ADA token, close continuations, pay directions).
4. Read of pinned `Semantics.hs` sections (519-540, 570-590, 615-635,
   683-710, 883-890, 427-432) and `Scripts.hs:10-17`; existence check of
   `marlowe/scripts/*.plutus`.
5. `git show 2c2700dcc4…:src/cps/transform.ml` (dispatch table + probe
   implementations) and working-tree reads of every probe implementation
   (arities verified); `git show` used read-only.
6. Full read of LOCK `test/family/locked_fc01/family_vesting_claim.cabol`;
   targeted reads of accepted precedents CU-146 (205, 221-230, 296-330),
   CU-138, CU-135, CU-035, CU-008:314-315, CU-213 (grep hits); grep sweeps for
   MOVE / PIC X(57) / lane-id / line-length conventions across the accepted
   waves.
7. Mechanical artifact checks: line lengths, IF/END-IF, EVALUATE/END-EVALUATE,
   WHEN OTHER, REJECT BECAUSE counts, forbidden-construct sweep, Area A/B
   column census.
8. As-shipped arm-by-arm trace of all ten arms under SPACES placeholders
   (basis of F-1); comparison with the CU-169 sibling review's treatment of
   the same mechanism.
9. Timestamp→date conversions (python3) for the four fences.
10. `shasum -a 256` of the Phase 8 AUTH html (prefix `454ed2ab…` matches the
    style-guide pin).

## What I did NOT check

- I did not run dune or make (per the ask); the prebuilt
  `_build/install/default/bin/cabol` was used as-is. No other route (karda/
  cardalog `check`, pascard/adabasic `parse`) was run — those siblings have
  their own reviews.
- I did not read all eight FC00-FC07 `ref.cabol` files end-to-end; I relied
  on the style guide's verbatim FC quotes (with line numbers) plus direct
  full reads of LOCK and the cited CU-146/CU-138 sections.
- I did not decode the compiled aiken blobs (`marlowe/scripts/*.plutus`) to
  verify the Marlowe chain-level role-coverage/locked-value comparisons; the
  banner's "not readable in this pin" ground was accepted as a disclosure and
  the artifact's legs were judged only against the readable `Semantics.hs` —
  exactly the basis the banner claims.
- Marlowe's own role-authorization subtleties (whether the chain check
  credits minted as well as spent role tokens) could not be settled from the
  readable pin; the artifact's spend-side reading is the conservative one and
  the divergence window is disclosed in the banner (145-154).
- The translator's self-report was not available and was not requested;
  LIMITATIONS.md "lane uncertainties" text was treated as claims to audit,
  not as proof.
