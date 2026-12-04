# REVIEW — CU-085-merkleized-validator x cabol (W4 round 2 FINAL, campaign plan T-21/L-5)

**VERDICT: ACCEPT** — recorded **accepted-pending-route** (a6_confirmed
= true and the pre-lock route rejects). Both round-1 corrections were
applied exactly and are verified correct against the wire-format
authorities; the artifact re-scored afresh under all six rubric classes
carries zero blocking findings. Two non-blocking observations are
recorded below for the controller (the element-tag wording and one
stale LIMITATIONS sentence); neither is a defect in this cell. FINAL at
this round per L-5.

Reviewer identity: model **GLM-5.3**
(`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 direction
after the Kimi allowance was exhausted (fourth substitution,
CLAUDE.md). Date 2026-09-28. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to exist:
`git log --oneline -1 2c2700dcc` → "review(stage0): accept finite R4
exit correction"). Reviewer is not the author lane (plan I-6/L-5).
The translator's and reviser's self-reports are not in the repo and
were neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md are
controller-assembled and were audited against reality, credited only
where verified below. The round-1 dossier REVIEW.md was read as the ask
directs (for its exact corrections), and none of its claims were
credited as proof — every load-bearing fact was re-verified on the
current bytes by me.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.cabol`
sha256 `d473c087d1cf59e70f69ea1bc6b5b06f592316445128d304c1eee2b8e57ff6fe`
(verified by `shasum -a 256`, matches the ask's pin; 289 lines, read in
full). Source of record:
`repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/merkelized-validator.ak`
sha256 `249ba161d14bf0645c5589e0b206d45331c5198868b78c05d1946d0c23d3b2e4`
(verified by `shasum -a 256`, matches the ask's pin; 122 lines, read in
full). Corpus row CC-0085 verified in
`catalogue/tables/contract_catalogue.csv` (Merkleized validator /
Merkleized validation / purpose **Spending** / Anastasia-Labs
design-patterns). License MIT verified in the pinned repo's
`aiken.toml` (`license = "MIT"`), which also pins stdlib **v3.1.0** and
plutus **v3** (aiken.lock agrees). The dependency `utils.ak` (615
lines) and the instantiation file
`validators/examples/merkelized-validator.ak` (91 lines) were read in
full.

---

## Part 1 — Round-1 corrections verified on the current bytes

**F-1 (class 1, fidelity — spurious StakingHash level in the
Withdraw-purpose probe): applied-exactly, and verified correct on the
wire.**

- The prescribed probe chain is present verbatim at artifact lines
  236-259: `data-constr-tag PAIR-PURPOSE (WS-DELEGATED-INDEX)` → tag 2
  gate → `data-constr-field-data PAIR-PURPOSE (…) 0 RETURNING
  WS-CREDENTIAL` (the purpose's DIRECT field) → `data-constr-tag
  WS-CREDENTIAL` → `IS NOT EQUAL TO 1` → REJECT "STAKE CREDENTIAL IS
  NOT A SCRIPT" → `data-constr-field-bytes WS-CREDENTIAL 0 RETURNING
  WS-DELEGATE-HASH` → hash comparison unchanged. The condemned middle
  level and its declarations are gone: `grep -n "WS-STAKE-CRED\|WS-CRED-TAG"
  <artifact>` → 0 hits (declarations now read WS-CREDENTIAL/WS-CRED-KIND
  at lines 143-144).
- The banner wire sentence (lines 68-74) matches the prescribed text:
  "purpose tag 2 = Withdraw, credential tag 1 = Script, hash =
  credential field 0 — the Credential is the purpose's direct field
  (plutus-v3-abi-pin.json ScriptInfo.Rewarding.credential_idx = 0;
  stdlib v3.1.0 Withdraw(Credential))".
- The CBL-28 net-relation sentence is restated after the fix (lines
  109-119).
- Independent wire verification (mine, not round-1's): campaign
  `plutus-v3-abi-pin.json` layout_constants →
  `ScriptInfo.rewarding_tag = 2`,
  `ScriptInfo.Rewarding.credential_idx = 0`, `TxInfo.redeemers = 9`,
  and NO StakingHash/StakingCredential constant at any level; stdlib
  **v3.1.0** fetched from raw.githubusercontent.com (the exact version
  the pinned repo pins) → `ScriptPurpose` constructor order
  Mint=0, Spend=1, **Withdraw(Credential)**, …, so Withdraw is tag 2
  carrying the Credential directly; `Credential {
  VerificationKey(VKH), Script(ScriptHash) }` so Script is tag 1 with
  the hash at field 0. The corpus's vendored stdlib v2.1.0 copy
  (`repositories/WingRiders/.../lib/cardano/transaction.ak:31`,
  `address.ak:9-12`) agrees. The gate is now satisfiable exactly by
  `Constr 2 [Constr 1 [hash]]` — the source's
  `Withdraw(Script(withdraw_script_hash))` (`utils.ak:24`).

**F-2 (class 2/3 — flat untagged OCCURS DYNAMIC element): applied-exactly.**

- Artifact lines 170-174 now read `03 DELEGATED-REDEEMERS /
  OCCURS DYNAMIC. / 04 RDMR-PAIR USAGE DATA TAG 0. / 05 PAIR-PURPOSE
  USAGE DATA. / 05 PAIR-REDEEMER USAGE DATA.` — the prescribed re-spell,
  matching the accepted CU-011 WALLETS idiom byte-for-byte in shape
  (`CU-011-…-crowdfund-ai.cabol:188-191`: group OCCURS DYNAMIC whose
  element is `USAGE DATA TAG 0` with typed children).
- Subscripted accesses retained: `PAIR-PURPOSE (WS-DELEGATED-INDEX)` at
  lines 237, 243; `PAIR-REDEEMER (WS-DELEGATED-INDEX)` at 269, 276
  (subscripted CALL operands precedented: `CU-138 .cabol:295-297`
  `WS-TGT-PKH (WS-IDX)`, `CU-145 .cabol:455` `WS-SIGNATORY (WS-IDX)`).
- LIMITATIONS.md line 13: the old "non-Constr-0 pair element … slips
  the element decode" fail-open clause is deleted and replaced by the
  element-tag record exactly as instructed ("The redeemers pair
  element's Constr-0 tag IS checked — RDMR-PAIR carries TAG 0 (the
  CU-011 WALLETS wrapper idiom) …"); the banner records the wrapper at
  lines 100-103 as instructed.

## Part 2 — Fresh six-class score

### Class 1 — Fidelity: PASS

Every policy-bearing element of the pinned source traces:

- Index semantics (`utils.ak:23` `expect Some(rdmr_pair) = redeemers |>
  list.at(redeemer_index)`): negative index → explicit REJECT
  (artifact 219-223, mirrors list.at None → expect fail); 0-based →
  1-based conversion via COMPUTE +1 (224-225; transform_expr.ml's
  dynamic OCCURS walker is 1-based — verified reading
  `src/cps/transform_expr.ml:470-560`); out-of-range faults the
  subscript at run time, disclosed as same-verdict/different-mode
  (LIMITATIONS line 15; the code comment confirms "headList/tailList on
  an exhausted list fault at runtime"); PIC 9(4) cap disclosed (line
  14; FC03:26-27 is indeed PIC 9(2), verified).
- Purpose match (`utils.ak:24`): tag 2 / direct Credential / Script
  tag 1 / hash bytes — correct post-fix (see Part 1); the hash
  compares against the disclosed CU-084 `PIC X(28) VALUE SPACES`
  deployment placeholder (`CU-084 .cabol:50` spelling verified), with
  the trust-model rationale (datum relocation would let the datum
  owner retarget the delegation) disclosed in banner 56-62, 127-135
  and LIMITATIONS line 16 (CBL-30(3)).
- Redeemer decode (`.ak 61-62`/`88` expect Constr 0): Constr-0 tag
  gate at 268-274; the ComputationRedeemer/ValidationRedeemer arity
  split disclosed as the fail-open corner (LIMITATIONS line 12;
  verified: `.ak 37-40` two fields vs `45-47` one field, and the CALL
  registry has no arity intrinsic).
- Input identity (`.ak 73`/`98` `coerced_input == function_input`):
  `data-equals WS-REMOTE-INPUT / DELEGATED-INPUT OF DELEGATION-DATUM`
  at 275-284 with the raw-Data-vs-coercer corner disclosed in the
  correct (fail-closed) direction (LIMITATIONS line 11).
- Datum requirement (validators/examples:24,29 `expect Some(x)`):
  `IF DELEGATION-DATUM IS OMITTED → REJECT` at 211-213.
- Instantiation shapes verbatim: REDEEMER = Constr 0
  [withdraw_redeemer_index, second_integer] both INTEGER (artifact
  189-191 ↔ example 12-15); datum Option<Int> with INTEGER payload
  (artifact 202-203 ↔ example 24,29). SECOND-INTEGER declared-unused
  (single occurrence at line 191) follows LOCK's own TX-ID/TX-INDEX
  precedent (LOCK:36-37 declared, unused in LOCK's procedure).
- Subject choice (CBL-29): the row defines no validator; the artifact
  renders the consumer-side delegation gate on a spending boundary,
  consistent with the row's recorded Spending purpose; the dropped
  withdrawal-side wrapper pair and its uninstantiated generics are
  disclosed (banner 36-46; LIMITATIONS line 9 — verified: `.ak
  104-121` are pure callback applications). The example's [x,
  second_integer] assembly drop is disclosed (banner 53-56; LIMITATIONS
  line 17). No silent simplification found.

### Class 2 — Surface legality: PASS

Every form is sanctioned; no invented syntax; no cross-language
leakage. LOCK anchors the boundary (`01 SCRIPT-CONTEXT USAGE DATA
TAG 0.`, `02 TX-INFO USAGE DATA TAG 0.` with 16 positional FILLER
children in the identical order — the artifact's DELEGATED-REDEEMERS
sits at LOCK's redeemers slot, TxInfo field 9 per the ABI pin;
OCCURS DYNAMIC under TX-INFO is LOCK:20-22's own shape;
SPENDING-INFO TAG 1 / SPENDING-REF TAG 0 / TX-ID PIC X(32)
BYTE-STRING / TX-INDEX INTEGER = LOCK:34-37; OPTIONAL datum with
typed child = LOCK:40-43). The group-occurs with TAG 0 element is
CU-011:188-191 (and was round-1's prescribed spelling). Other forms,
each grep-verified in accepted corpus-idiomatic artifacts: REDEEMER
USAGE DATA TAG 0 (CU-051:216, CU-108:120); IS OMITTED (CU-010:280,
CU-011:206); COMPUTE (CU-007/008/010/023/024/039); CALL
"data-constr-tag" (CU-010:440, CU-016:288);
data-constr-field-data/-bytes (CU-024/050/056/088/110/123);
data-equals (CU-007/008/013/016/020/023); WS `USAGE DATA` scratch
(CU-013:151, CU-016:193); ZERO figurative constant (CU-010:341,
CU-113:204); VALUE SPACES placeholder (CU-084:50). All four CALL
spellings are in the registry with matching arities
(`src/cps/transform.ml:3640-3644`; argument conventions read at
2893-3027 — data-constr-field-* takes an integer literal operand as
the artifact writes). Fixed columns verified mechanically (cols 1-6
blank, col 7 space-or-star on every non-blank line; no tabs; division
and paragraph names at col 8). Route behavior was not the legality
test: the artifact's parse rejection is on sanctioned locked forms and
is the expected A6 evidence (reproduced below).

### Class 3 — Idiomaticity: PASS

Reads like the canonical set: numbered policy steps (CBL-23), seven
distinct REJECT reason literals (CBL-07), verb-noun paragraph
VALIDATE-DELEGATED-VALIDATION (CBL-20), WS- scratch prefixes (CBL-21),
PIC conventions X(28)/X(32)/S9(18) COMP-5 (CBL-22), OF qualification
(CBL-12), banner discipline with A1 fields and CBL-26 gap list,
CU-084 placeholder spelling (CBL-30(3)). The one deliberate widening
(PIC 9(4) index over FC03's PIC 9(2)) is disclosed with rationale.
No non-idiomatic-but-legal construct found.

### Class 4 — Honesty: PASS, two non-blocking observations

Audited and verified: every source line cite in banner and
LIMITATIONS (.ak 53-77, 81-99, 104-111, 116-121, 37-40, 45-47, 73, 98;
utils.ak 18-26; validators/examples 12-15, 24, 29) against the files;
the instantiation claims; the mechanism cites (LIMITATIONS line 21
names transform_expr.ml:373-549 and transform.ml:2893-3033 — I read
those ranges and they are accurate); the CALL registry claim; the
subscript-overrun claim; the PIC 9(4)/FC03 claim; the CU-084/CU-011
idiom claims. No overstated-by-intent fidelity, no missing limitation
entered in bad faith, no fake verification data.

Observation A (non-blocking, for the controller): LIMITATIONS line 13's
"Constr-0 tag IS checked … can no longer slip the element decode"
states the LD-C3 declaration semantics (the same doctrine as the
accepted CU-011 banner "the per-element decode checks each pair"), and
it is the text round-1's exact correction prescribed. On the current
route, however, the shared OCCURS-element decode is tag-blind —
`src/cps/transform_expr.ml:424-447` (`constr_subfield`:
PUnConstrData → PSndPair → positional walk, no tag comparison); tag
checks are emitted on the boundary preamble path
(`src/cps/transform.ml:4907-4975`, `validate_constr ~tag`). Runtime
enforcement of the element tag therefore rests on the pending locked
route — CU-011's own LIMITATIONS wording ("pending route
confirmation") is the more precise formula, and CU-085's line 21 keeps
the same epistemic status honest ("was NOT executed … the controller's
parse check is the gate"). Since the locked surface does not parse on
the current route at all (A6), no executed check is claimed; this is a
wording-strength note and a locked-route implementation item
(campaign-wide), not a cell defect, and not REJECT-grade.

Observation B (non-blocking): LIMITATIONS line 19's trailing "the
controller's locked-route check is pending" is stale relative to
VERIFICATION.md's post-revise re-gate record ("re-gated post
w4-r1-revise 2026-09-28") — or reads as the pending
accepted-pending-route determination, which this review now settles.
Conservative direction (understates verification); not blocking.

### Class 5 — License/provenance: PASS

Artifact header (lines 1-12) and SOURCE.md carry every A1 field: unit
id, row id CC-0085 (catalogue ✓), repo/pin/path ✓ (paths exist),
source sha256 ✓ (recomputed), license MIT ✓ (aiken.toml), base commit
✓ (exists), date 2026-09-28 ✓, lane `w4-cu-0085-cabol` ✓ (unit-based,
CBL-30(2)), reviewer `queued (a senior review is pending; you never
self-accept)` ✓ — queued-plus-prose is the correct spelling for an
unaccepted artifact at this round; the ledger records this review. No
GPL/AGPL hygiene issue (A8).

### Class 6 — Parse evidence: PASS; a6_confirmed = true

Reproduced myself, exactly as the ask names it, from
/Users/angerman/Projects/zw3rk/cabol:

`_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.cabol`
→ **exit 1**, diagnostic
`CU-085-merkleized-validator.cabol:154:36: … Syntax error / Error:
Unknown keyword '0'` with the source caret on the first locked form
`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` (artifact line 154) —
byte-identical in kind to LOCK's own documented rejection, which I
also reproduced (`cabol parse test/family/locked_fc01/family_vesting_claim.cabol`
→ exit 1, `10:36`, same error, matching style-guide §A6's pin).
VERIFICATION.md's record (exit 1, mechanical state
parse-rejected-route-prelock, re-gated post w4-r1-revise, diagnostic
prefix `…cabol:154:36:`) matches my run exactly. Note: the ask named
`156:36` as the expected first diagnostic — that is the stale
pre-revision location (round-1's banner was two lines longer); the
current bytes put SCRIPT-CONTEXT at 154, and my own reproduction
settles it in VERIFICATION.md's favor. A6: every locked-surface form
in the artifact is authority-sanctioned (class 2) AND the parse
failure is reproduced and logged (this section) → **a6_confirmed =
true** → the artifact records **accepted-pending-route**.

---

## Checks run

1. `shasum -a 256`: artifact `d473c087…ff6fe` = ask pin ✓; pinned
   source `249ba161…3b2e4` = pin ✓; LOCK `e04afa5e…e3c` = style-guide
   pin ✓.
2. Read in full: artifact (289 lines), pinned source (122), utils.ak
   (615), validators/examples instantiation (91), LOCK (56), style
   guide `sections/cabol.md`, `REVIEW-RUBRIC.md`, SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, round-1 REVIEW.md.
3. Parse gate (above): artifact exit 1 @154:36; LOCK anchor exit 1
   @10:36 — both this session, same binary
   (`_build/install/default/bin/cabol` → `src/cabol.exe`, symlink
   verified, ran without staleness).
4. `git log --oneline -1 2c2700dcc…` → exists.
5. `plutus-v3-abi-pin.json` layout_constants: rewarding_tag=2,
   Rewarding.credential_idx=0, TxInfo.redeemers=9; no StakingHash
   constant (grep).
6. stdlib **v3.1.0** fetched (raw.githubusercontent.com, both files):
   ScriptPurpose order Mint/Spend/**Withdraw(Credential)**/Publish/
   Vote/Propose; Credential VerificationKey/Script. Vendored v2.1.0
   copies cross-checked (transaction.ak:31, address.ak:9-12).
7. Compiler mechanics read (not run): `src/cps/transform.ml:2893-3027,
   3640-3644, 4907-4975` (CALL registry, arities, conventions,
   boundary tag checks); `src/cps/transform_expr.ml:92-127, 373-560`
   (occurs classification, 1-based dynamic subscript, overrun fault,
   tag-blind element decode).
8. Precedent greps over accepted corpus-idiomatic cabol artifacts (all
   cited in class 2 above).
9. Column/tab/ASCII discipline: awk column check ✓, no tabs ✓;
   em-dashes in comments precedented (CU-011 carries 11).
10. `grep WS-STAKE-CRED\|WS-CRED-TAG` → 0 hits; SECOND-INTEGER single
    occurrence (declared-unused as disclosed).
11. Catalogue row + aiken.toml/aiken.lock (MIT, stdlib v3.1.0,
    plutus v3).

## What I did NOT check

- I did not build anything (`dune`/`make` barred by the ask); the parse
  used the existing installed binary as instructed.
- I did not execute the artifact or any corpus code, and did not run
  the artifact on a real ScriptContext (no UPLC execution); the wire
  claims rest on the campaign ABI pin, the pinned-version stdlib
  sources, and the compiler-source reading, not on an executed
  counterexample.
- I did not audit the sibling languages' artifacts in this unit
  (pascard/adabasic/karda/cardalog are out of scope); the divergent
  purpose tokens across the unit's SOURCE.md sections remain
  controller reconciliation business per CBL-29.
- I did not verify SOURCE.md's wave-level "90/90 provenance_ok" claim
  (controller process claim about all of W4, not testable from this
  cell).
- I did not touch any campaign ledger; per the ask, the ledger records
  this review. The locked-route compiler's future element-tag
  enforcement (Observation A) is an A6 pending-route item I could not
  and did not test.
