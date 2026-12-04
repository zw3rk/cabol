# REVIEW — CU-174-marlowe-example-escrow-with-collateral × cabol (W6 round 1)

- **Verdict: ACCEPT** (a6_confirmed = true → accepted-pending-route conferment per rubric §5: the
  route rejection is on a sanctioned locked-surface form and is reproduced and logged)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); date 2026-09-30; W6 review round 1 (campaign plan T-21).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present:
  `git rev-parse --verify 2c2700dcc...^{commit}` → ok; `git log --oneline -1` →
  "2c2700dcc review(stage0): accept finite R4 exit correction").
- **Artifact reviewed (final bytes on disk):**
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.cabol`
  — `shasum -a 256` → `41fbaebd27e1bbdc8eb4b81f055af270694da4febeb6c690b5a17899c39de56a`
  (equals the digest given for review, i.e. the post-controller-fix bytes).
- **Corpus source:** `…/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/escrow-with-collateral.yaml`
  — read IN FULL (328 lines); `shasum -a 256` →
  `4d704e58647e96ab1e0b69cc321d65aedc48df2c75fd29149f4c707809c809fe` (equals the expected pin).
  Corpus tree touched read-only only; no corpus code executed.

## Verdict header line

`CU-174-marlowe-example-escrow-with-collateral | cabol | ACCEPT | a6_confirmed=true | reviewer=GLM-5.3 | 2026-09-30 | w6-r1`

## 1. Fidelity (blocking) — PASS

Subject selection (CBL-29) is the yaml `Initialize` `source:` contract (yaml 39-149), the row's
only on-chain subject; the wallet/Mint/Prepare/AutoRun/CheckBalance/Withdraw choreography and the
role-currency minting policy are dropped and disclosed in the artifact banner (lines 93-103) and
LIMITATIONS ("Off-chain scope… dropped, disclosed (CBL-29)"). This matches the unit's other four
languages (all render the Marlowe term as the on-chain subject) — one policy story, and the W6
model-translation framing the ask prescribes.

Every policy-bearing literal and branch of the term is traceable, with the source line cites in
the artifact checked against the yaml I read:

- Collaterals 10000000 (yaml 43, 54), price 50000000 (yaml 65), dispute pays 10000000 + 10000000
  to the mediator party (yaml 120, 130) → `WS-SELLER-COLL`/`WS-BUYER-COLL`/`WS-PRICE`/
  `WS-MEDIATOR-FEE` all VALUE 10000000/10000000/50000000/10000000 (artifact 386-393); dispute
  delivery total `WS-MEDIATOR-FEE + WS-MEDIATOR-FEE + WS-PRICE` (artifact 1236).
- Five fences in correct nesting order — T1 1929587625000 (yaml 148, outermost), T2 1961123625000
  (yaml 146), T3 1992659625000 (yaml 144), T4 2024195625000 (yaml 142), T5 2055731625000
  (yaml 140, innermost) → `WS-T1..WS-T5` (artifact 398-407); each arm's window uses the fence of
  its own When (CHECK-SELLER-COLLATERAL→T1 at 758, BUYER→T2 at 854, PRICE→T3 at 941,
  ALRIGHT/REPORT→T4 at 1033/1100, CONFIRM/DISPUTE→T5 at 1152/1205).
- Four choices: names/owners/bounds "Everything is alright" Buyer [0..0] (yaml 73-81),
  "Report problem" Buyer [1..1] (yaml 82-89), "Confirm problem" Seller [1..1] (yaml 102-109),
  "Dispute problem" Seller [0..0] (yaml 111-118) → `WS-*-NAME/NUM` (artifact 394-397, 416-419)
  and the CHECK-CH-* equality paragraphs (1432-1551). PIC widths equal the byte lengths
  (14/15/17 role names, 21/14/15/15 choice names — counted myself).
- Deposit structure: seller-coll (account=party=SellerRoleToken), buyer-coll
  (account=party=BuyerRoleToken), price (account SellerRoleToken yaml 66-67, party BuyerRoleToken
  yaml 63-64) — the artifact checks account and party separately and authorizes the price by the
  BUYER token (the depositor), matching `Run.hs` roles extraction (verified: Run.hs 1069-1076
  `IDeposit _ (Role role)` / `IChoice (ChoiceId _ (Role role))`, 1090-1093
  `singleton rolesCurrency role 1`).
- Token `Token "" ""` everywhere → `WS-ADA-POL/NAME PIC X(1) VALUE x""` compared in every
  deposit arm (e.g. 794-806) — exact accepted spelling (CU-007:127-128, CU-008:146).
- Refund totals per close state: S1 none, S2 10000000, S3 20000000, S4/S5/alright/confirm
  70000000, dispute 20000000-to-mediator + 50000000-to-buyer = 70000000 — each matches the
  accounts arithmetic of the term (seller 60/buyer 10 after price; seller 10/buyer 60 after
  report) spelled at artifact 1054-1058, 1165-1168, 1198-1200, 1409-1410.

Pinned-semantics mapping verified at the row pin (read-only corpus copies), every cite accurate:

- `Semantics.hs:618-630` — endTime < timeout → NotReduced; timeout <= startTime → timeout
  continuation; else AmbiguousTimeIntervalReductionError. The artifact spells the input window
  `IF WS-TO IS NOT LESS THAN WS-T<n> REJECT` (endTime < timeout strictly) and the close fence as
  the complement of `timeout <= startTime` with startTime = max(from, minTime): reject only when
  BOTH `WS-FROM < T` and `WS-MIN-TIME < T` (1266-1270 etc.) — exactly
  `fixInterval`'s `newLow = max low curMinTime` (verified `Semantics.hs:447-463`), and in the
  ambiguous span both fences reject, matching the error. The state-level
  `IF WS-TO IS LESS THAN WS-MIN-TIME REJECT` guards mirror `IntervalInPastError`
  (`high < curMinTime`), present in all five state arms.
- Effective-endpoint decision-exactness: `tx-valid-from`/`tx-valid-to` return the effective
  inclusive endpoint — verified in `src/cps/transform_v3_helpers.ml:2129-2141`
  (`bound_effective_endpoint`: closed → raw value, strict lower → +1 (dir 1, PAdd), strict upper
  → −1 (dir −1, PSub)) and runtime error on infinite bounds (`transform.ml:2733-2741` doc
  comment). Marlowe's TimeInterval "inclusive of both endpoints" verified at
  `Types.hs:154-155`. So `WS-TO`/`WS-FROM` are exactly Marlowe's endTime/startTime — the banner's
  "decision-exact with no one-millisecond caveat" claim is correct.
- `applyAction` deposit equality (account ∧ party ∧ token ∧ amount) verified
  `Semantics.hs:683-693` (AccountId = Party at `Types.hs:140`); IChoice equality + inBounds
  (`num >= l && num <= u`, `Types.hs:494-495`) verified `Semantics.hs:694-704` with Map.insert;
  singleton bounds degenerate to equality as spelled.
- giveMoney Party-vs-Account (`Semantics.hs:574-582`), refundOne (594-601), applyAllInputs
  reduces-until-quiescent (758-790), TEUselessTransaction for the non-reducing empty-input tx
  (818-824) — all verified, and each is load-bearing for the artifact's close/dispute arms
  (external Party pays leave in the same reduction; pre-timeout empty-input close rejects).
- Role payouts to the role-payout validator with datum (rolesCurrency, role): verified
  `Run.hs:763, 775-781, 1045-1047`; roles needed to authorize inputs: `Run.hs:1069-1076,
  1090-1093`. Precompiled validator blob: verified `Scripts.hs:9-10`
  (`$(readPlutusScript "scripts/marlowe-semantics.plutus")`).
- ToData indices relied on by the dispatches: Party Address 0 / Role 1, ChoiceId 0, Token 0,
  State 0, InputContent IDeposit/IChoice/INotify 0/1/2, Input Normal/Merkleized 0/1 — all
  verified at `Types.hs:1055-1062, 1115-1120`; the redeemer tag flattening is disclosed as the
  model's own ABI (banner 152-167), as the W6 track allows.

Inexpressible legs follow the CBL-28 ladder with nothing silent: the continuation state tag is
fail-closed after a full expressed prefix (every advancing paragraph ends
`REJECT BECAUSE "CONTINUATION STATE TAG NOT EXPRESSIBLE"` — 844, 931, 1022, 1141); the payout
delivery legs are the expressed rung (a) with residuals recorded (datum pin, per-payee split,
`>=` direction). The multi-input collapse's soundness argument ("any source-accepted
multi-input must contain a deposit or report, landing in a keyed-reject arm") I checked by
enumerating the term's apply sequences — it holds. Net-relation paragraph present in the banner
(335-355); the as-shipped sentence ("every arm rejects except the stage-1 timeout close, which
is decision-exact") I traced arm-by-arm against the SPACES placeholders and it is accurate.

## 2. Surface legality (blocking) — PASS (A3 by sanction; route rejection is evidence, A6)

- Locked tagged LINKAGE is byte-pattern identical to LOCK:10-43 and accepted CU-142:234-266:
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` with the 17 positional
  slots as `FILLER USAGE DATA. *> …`, `03 TIME-RANGE USAGE POSIX-TIME-RANGE.`, `02 REDEEMER
  USAGE DATA.`, `02 SPENDING-INFO USAGE DATA TAG 1.` / `SPENDING-REF TAG 0` / `TX-ID PIC X(32)
  USAGE BYTE-STRING` / `TX-INDEX USAGE INTEGER`, and the sum-typed datum as
  `03 ESCROW-STATE USAGE DATA OPTIONAL.` with EVALUATE MATCHING dispatch — CU-142's GAME-STATE
  shape exactly. No `SCRIPT-PURPOSE.` on the tagged linkage (CBL-04 locked rule); purpose stated
  in the A1 banner (`* purpose: spending`, line 8).
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE` everywhere
  (CBL-14/15; FC05:68-88), nested inside WHEN branches and on WORKING-STORAGE bind targets —
  accepted CU-142:424/426 precedent; nullary `WHEN CONSTR 7 ()` — CU-142:280 and CU-146:222
  precedent.
- Every CALL name exists in the dispatch table with matching arity
  (`transform.ml:3608-3640`): tx-valid-from/to (3614-3615), value-spent-of-asset (3612),
  count-tx-inputs/-outputs-at-script, sum-input/-output-value-at-script ([hash; policy; name]
  guards at 1503/1535), sum-output-value-at-address ([address; policy; name] guard at 1544,
  dispatch 3623), read-output-datum-field-int (3279: [hash; literal index]). Usage shapes equal
  accepted artifacts: CU-010:301-305 (`USING WS-POOL-HASH 0 RETURNING …`), CU-035:176-179, and
  CU-132:514 for the address fold. `FUNCTION EQUALS-BYTES` is in the intrinsic catalogue
  (`transform_expr.ml:1150` → PEqualsByteString).
- Word relationals only (CBL-13): IS OMITTED (CU-010:280 precedent), IS NOT LESS THAN / IS LESS
  THAN / IS NOT EQUAL TO; `COMPUTE … = a + b` (broad accepted precedent, e.g. CU-010 ×35,
  CU-132 ×9); `VALUE x""` on PIC X(1) (CU-007:127-128 exact); `IF … IS OMITTED … REJECT BECAUSE
  "SPENDING DATUM IS REQUIRED"` mirrors CU-142's omission guard inverted.
- Structure: four divisions in order, `END CONTRACT CU-174-MARLOWE-ESCROW-WITH-COLLATERAL.`
  (CBL-01); Area A/B columns and column-7 `*` comments maintained throughout (CBL-02/23); named
  verb-noun paragraphs (CBL-20); WS- prefixed scratch (CBL-21); PIC conventions per CBL-22;
  every path ACCEPT or REJECT with distinct reason literals (CBL-07); single self-contained file,
  no imports/COPY/embedded UPLC (CBL-24/A7).
- No cross-language leakage and no invented syntax found. The one security-relevant semantics
  claim — nominal PIC widths on bytestring binds keep the full bytestring ("the PIC selects the
  unwrap only") — is verified in the compiler: `transform_evaluate_matching`'s `unwrap_for_bind`
  picks PUnBData by PIC and binds the whole value with no truncation
  (`transform.ml:3964-3976, 3997-4004`), so the EQUALS-BYTES legs compare full bytestrings.

## 3. Idiomaticity (quality) — PASS

Reads like the campaign's canonical state-machine shape (accepted CU-142): banner-documented
Constr tags and model encodings (CBL-15), numbered policy-step comments per paragraph (FC04
style), shared CHECK-CONTINUATION / CHECK-ROLE-* paragraphs (FC03 PERFORM shape), fence-probe
idiom per CU-089/CU-136, `AUTHOR. "W6-CU-0174-CABOL".` and `lane: w6-cu-0174-cabol` matching the
accepted wave convention (checked: `w4-cu-0142-cabol`, `w5-cu-0143-cabal`-style ids across
W1-W5). No non-idiomatic-but-legal construct rises to a REVISE. Two non-blocking notes for the
controller:

- **N1 (CBL-28 letter):** the cabol LIMITATIONS section states the net acceptance relation in
  the as-shipped form ("every arm rejects except the stage-1 timeout close, which is
  decision-exact"); the full with-constants relation lives in the artifact banner (335-355).
  Substance is present in both places; I do not read this as a break, but a one-line
  with-constants net sentence in LIMITATIONS would match CBL-28's letter as the pilot forced
  into CU-017.
- **N2 (unit reconciliation, disclosed by the lane):** the expressed `>=` delivery legs diverge
  from sibling cells CU-169/CU-171's keyed fail-closed stance. I verified the divergence rests
  on a real capability (`sum-output-value-at-address`, transform.ml:1544/3623; accepted
  CU-132:514 precedent) and is the higher CBL-28 rung with residuals recorded — the correct
  choice, and CBL-29's cross-language consistency requirement concerns subject selection, which
  is consistent across this unit's five languages. Recorded for the controller's unit-level
  reconciliation; not a defect of this artifact.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md (cabol row and shared fields)
was audited; none overstated, none missing, no fabricated data:

- "sum-output-value-at-address exists in the CALL table (transform.ml:3623 dispatch, 1544-1562
  guard)" — verified by grep and read (guard pattern at 1544-1565, dispatch at 3623).
- "no by-address datum read in the CALL table" — verified against the full dispatch table
  (3608-3640): address-keyed probes are value sums and lovelace-at-least counts only.
- "no probe returns an output's whole inline datum" — verified: `read-output-datum-field-*`
  navigates into the inner Constr's fields (transform.ml:3273-3279 doc, lookup consumes the
  Constr wrapper), so the continuation's state tag is genuinely unreachable; the keyed
  fail-closed legs are honest, not theatrical.
- "the unwrap keeps the full bytestring; the PIC selects the unwrap only" — verified
  (transform.ml:3997-4004).
- "as shipped … every arm rejects except the stage-1 timeout close" — traced: SPACES own-hash →
  advancing arms reject "STATE INPUT NOT FOUND" (count 0 ≠ 1); funded closes reject on the
  payout sums (0 < expected); S1 close has no delivery leg and passes its fence+census only.
- All pinned-source line cites re-verified at 99f432d8 (listed in §1) — none misquoted.
- The banner's "Reviewer note" honestly flags its own divergence from the siblings and asks for
  review reconciliation — the opposite of overstatement.
- LIMITATIONS completeness: every gap I independently identified while reading (continuation
  tag, payout datum pin, ADA split, `>=` direction, multi-input collapse, lovelace-only probes,
  no mediator paragraph, off-chain scope/min-ADA overhead) has a corresponding entry.

## 5. License/provenance (blocking) — PASS

Header (artifact lines 1-12) carries every A1 field: unit-id, corpus-row CC-0174, source-repo,
source-commit, source-path, source-sha256, license Apache-2.0, purpose spending, base-commit
2c2700dcc…, date 2026-09-30, lane w6-cu-0174-cabol, reviewer `queued` (correct for a first
round — this artifact has not been through an earlier review round). Cross-checked against the
units.jsonl of record (`corpus-idiomatic/cardano-2026-08-29/units.jsonl`, CC-0174 row): repo,
commit, path, sha256, license, wave W6, category Escrow all equal. Apache-2.0 is permissive —
no A8 hygiene issue.

**Controller gate-fix audit (disclosed join of wrapped header pins):** the joined lines 5-6 now
carry the complete values
`marlowe-cli/test/inline/role-based/cli/escrow-with-collateral.yaml` and
`4d704e58…c809fe`, byte-equal to the units.jsonl record and to my own shasum of the corpus
source. The join is header-only and masked nothing: the parse diagnostic still points mid-file
(line 509), the rejection mode is the sanctioned locked-surface form (below), and the on-disk
digest equals the disclosed post-fix digest. No finding introduced or masked by the edit. (The
ask's mention of a coverage-row `controller_fix` field could not be verified: no CC-0174 row
exists in coverage.jsonl yet — expected for an in-flight r1 cell.)

## 6. Parse evidence (blocking) — PASS (reproduced)

- VERIFICATION.md (cabol section) records the command (`dune exec cabol -- parse`, via
  `_build/install/default/bin/cabol`), exit 1, mechanical state
  `parse-rejected-route-prelock (controller re-gate 2026-09-30)`, and the first diagnostic line
  `error: [CABOL-SYNTAX-ERROR] /Users/…/CU-174-marlowe-example-escrow-with-collatera`
  (truncated, as the ask's own expectation states).
- My reproduction, run from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/cabol parse <artifact>` → **exit 1**, first line
  `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-174-marlowe-example-escrow-with-collateral/CU-174-marlowe-example-escrow-with-collateral.cabol:509:36`,
  cause `Error: Unknown keyword '0'` at `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — the identical
  rejection mode the style guide documents for LOCK (A6 caveat: locked forms are expected to be
  rejected by today's pre-lock route; evidence, not defect).
- **A6 determination:** every locked-surface form the artifact uses is authority-sanctioned
  (LOCK + accepted W1-W5 precedent + compiler catalogue, per §2) AND the parse failure is
  reproduced and logged → **a6_confirmed = true**.

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact → matches the reviewed digest.
2. `shasum -a 256` on the pinned corpus yaml → matches the row pin; yaml read in full.
3. Parse gate reproduction (command and output in §6).
4. `git rev-parse --verify 2c2700dcc…^{commit}` + `git log --oneline -1` (read-only).
5. units.jsonl CC-0174 row read and diffed against the artifact header; coverage.jsonl searched
   for CC-0174 (absent).
6. CALL-name/arity verification against `src/cps/transform.ml` dispatch table and guards
   (1503, 1512, 1535, 1544, 3260-3310, 3608-3640); `EQUALS-BYTES` in
   `src/cps/transform_expr.ml:1150`.
7. Compiler-semantics verification: effective endpoints and infinite-bound error
   (`transform_v3_helpers.ml:2107-2141, 2144-2230`; `transform.ml:2733-2741`); EVALUATE MATCHING
   PIC-unwrap (`transform.ml:3936-4040`).
8. Pinned-source citation verification at 99f432d8 (read-only): Semantics.hs 418-463, 570-604,
   618-630, 680-706, 755-795, 818-824; Types.hs 138-172, 310-317, 374-379, 492-497, 1055-1122;
   Run.hs 758-782, 1043-1095; Scripts.hs 1-14.
9. Precedent verification in accepted artifacts: CU-142 (locked LINKAGE, nested EVALUATE
   MATCHING on WS binds, USAGE DATA binds, census probes, `WHEN CONSTR 0 ()`), CU-146
   (nullary), CU-007/008 (`VALUE x""`), CU-010 (read-output-datum-field-int shape, `IS
   OMITTED`), CU-035 (value-spent-of-asset shape), CU-132:514 (sum-output-value-at-address),
   CU-089/CU-136 (fence-probe idiom), AUTHOR/lane-id conventions across W1-W5 headers.
10. Arm-by-arm as-shipped acceptance trace (SPACES placeholders) against the artifact's
    net-relation claims.

## What I did NOT check

- I did not compile or execute the artifact or any corpus code (forbidden by the ask); no dune
  build/make was run — the parse used the pre-existing `_build/install/default/bin/cabol`.
- The unit's four sibling artifacts (.pascard/.abas/.karda/.clog) and their LIMITATIONS sections
  were read only as cross-reference context for the cabol row; they are not scored here (this
  review is the cabol cell). Their lanes' internal claims (e.g. adabasic's "no 'Marlowe' in
  test/family") were not re-verified.
- The controller's "5/5 provenance_ok" record is not present in the repo and was not verifiable;
  each lane's provenance was instead audited via the header↔units.jsonl↔shasum triangle.
- The coverage.jsonl `controller_fix` field for CC-0174 (row not yet present).
- The other four languages' parse gates were not run (only the cabol gate the ask names).
