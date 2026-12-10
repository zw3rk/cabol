# LIMITATIONS — CU-084-transaction-level-minting

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-084-transaction-level-minting.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2107] at CU-084-transaction-level-minting.abas:21:5 ('SPENDING' is not a statement: assign with 'SPENDING = expr' or invoke a SUB with CALL SPENDING(...)).
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-20-function-ok.abas (ABA-20), ABA-20-minting-own.abas (ABA-20), ABA-20-spend-mint-watch.abas (ABA-20), ABA-20-value-predicate.abas (ABA-20).

## cabol

- validate_mint's redeemer-position check (redeemers[mint_redeemer_index].1st == Mint(mint_script_hash)) is not translated: no runtime positional indexing of a dynamic list, no ScriptPurpose value construction, no Data equality form on the locked surface (CBL-25).
- validate_mint's delegation to the higher-order mint_validator(redeemer, tokens) callback is not translatable: no parameterized subroutines (CBL-25); the arbitrary policy executes at the coupled minting endpoint, outside this single-entry artifact.
- validate_mint_minimal's dict.is_empty is expressed as outer-level key presence under the coupled policy (serializers emit no empty inner token maps); inner-map iteration is not expressible — PERFORM VARYING K,V IN <map-name> requires a declared MAP-OF item, not a loop-bound value (transform_perform.ml:558-560).
- mint_script_hash is instantiated as a WS constant: spending validators have no CURRENT-POLICY-ID binding (transform.ml:4830) and CBL-04 bans fabricated policy-id literals, so the artifact declares 05 WS-COUPLED-POLICY-ID PIC X(28) VALUE SPACES and the deployer substitutes the coupled policy's 28-byte hash for the FC04-style TO_BE_FILLED_BY_COMPILER placeholder at deployment. Pilot-r1 review (F2): the originally authored 24-byte placeholder literal against PIC X(28) was hard-rejected at CPS by the VALUE-width check (#151, d51586f8a, an ancestor of the campaign base pin 2c2700dcc); VALUE SPACES defers initialization while keeping the 28-byte policy-id width (CBL-22) — shrinking to PIC X(24) was explicitly rejected.
- MAP-OF data clause and PERFORM VARYING K,V IN <map-name> are sanctioned compiler surface — ruled by the pilot-r1 senior review (F4): implemented grammar (parser.mly:421,463-470; the iteration production at 1694-1700 contains no MAP keyword — 1712-1721 is the FOR EACH alias), golden-tested (test/golden/midnight/map_insert_abi), shipped parse-clean precedent (examples/complex/conway_treasury_propose.cabol:62,117), and compile-clean for this artifact's body shape (review scratch probes exit 0). They remain unexercised by LOCK/FC00-FC07; the W0 pilot note designates CU-084 as the map/list probe.
- Source prose says 'non-zero amount' while the code checks key presence (dict.is_empty); the artifact follows the code.
- purpose: spending — both source functions run inside the spending validator (source lines 18-20); the coupled minting endpoint is not part of this artifact, though campaign W0 classifies the corpus row's rung as minting.
- SPENDING-DATUM declared plain USAGE DATA (any Data, Nothing or Just) rather than LOCK's OPTIONAL TAG 0, because the pattern's spend logic carries and checks no datum (Aiken Spend(_, Option<Data>), unused).

Lane uncertainties for the reviewer: Parser/compiler not run by the authoring lane (interlock: controller verifies); lowering claims are from reading: parser.mly:421,463-470 (MAP-OF clause), parser.mly:1694-1700 (PERFORM VARYING K,V IN <map-name>; neither this production nor the FOR EACH alias at 1712-1721 contains a MAP keyword — citation corrected per pilot-r1 F5; the earlier '1712-1721 (PERFORM VARYING K,V IN MAP)' citation repeated loose doc prose), transform.ml:4202-4218 (map_fields recursion into subordinates), transform_perform.ml:536-560 (map iteration, accumulator threading), transform.ml:4830 (CURRENT-POLICY-ID bound only for Minting). Uncertain: (1) no dedicated decode-side check for a MAP-OF child of a tagged LINKAGE record found in transform_v3_helpers.ml — decode may treat position 4 as generic Data, iteration failing closed on non-maps (pilot-r1 review: remains genuinely open, untestable until the route speaks the locked surface); (2) equality of a MapBytestring loop key (PUnBData-unwrapped) with a PIC X(28) WS item is presumed bytestring PEq (FC05:79 precedent; pilot-r1 review compile probes of this shape exited 0); (3) resolved by pilot-r1 review (F2): the TO_BE_FILLED_BY_COMPILER VALUE-clause placeholder is a new use of the FC04 convention — no compiler recognition exists (ast.mli:456 stores the literal only; grep TO_BE_FILLED src/ → 0) — and a VALUE literal whose width differs from PIC X(N) is hard-rejected at CPS by the #151 VALUE-width check (d51586f8a, ancestor of the campaign base pin); the artifact now declares PIC X(28) VALUE SPACES and deployment must substitute the real 28-byte hash.

## cardalog

- No locked-surface relation exposes the tx-level redeemers list, so validate_mint's positional check (list.at index + ScriptPurpose == Mint(policy), tx-level-minter.ak:33,35) is unexpressible — dropped from the clause, recorded (CLG-15).
- No locked-surface relation exposes the tx mint field, so assets.tokens extraction (:37) and validate_mint_minimal's non-emptiness test (:45-47) are unexpressible — dropped, recorded (CLG-15).
- The higher-order mint_validator parameter (fn(Redeemer, Dict<AssetName,Int>) -> Bool, :29) has no Horn spelling (call/1 excluded, CLG-15) — the pattern is not instantiated with concrete mint-side logic.
- The minting-purpose head constructor (V3 Mint(PolicyId); would-be minting_script/1) is unattested — the minting-policy half of the coupled pattern is not translated; the entry covers the spending half only (CU-005 precedent).
- Semantics widening: the exported gate accepts every spending-purpose context, whereas the source additionally required the paired mint to execute — acceptance is strictly wider than source (recorded per A2, never silenced).
- Source is a parameterized library (no concrete policy hash, datum, redeemer payload, signer, or deadline): nothing fabricated (A7); mint_script_hash and mint_validator remain documented parameters, not source facts.
- CLG-02 skeleton omissions are intentional: no datum-module import (library is datum-agnostic; _Datum named ignore) and no traversal_bound (no signer enumeration; unused bounds are LD-D2 located errors).
- Entry arity is 1 (one ground context argument, LD-D1) versus the source function's arity 5 — nominal mapping; source args are carried by the context schema and documented parameters.
- Accepted-pending-route (A6): locked-surface forms; the cardalog check route was NOT run per lane rules (no parsers/compilers) — controller verifies.

Lane uncertainties for the reviewer: purpose token: chose minting+spending (CU-005 precedent) because the pattern IS the endpoint coupling; the exported entry is the spending half — a reviewer preferring bare 'spending' should flag it. The empty-body fact clause is my rendering of 'expressible subset = empty conjunction'; if the controller deems the gap disqualifying, the CLG-15 disposition record is controller-owned — the artifact still documents the boundary head. _Datum as a bare variable at the spending_script datum position has no direct fixture precedent (nearest: whole-field named ignores _Redeemer/_TxOutRef); it matches just/nothing and stays schema-checked (LD-D1). Whether the future cardano_plutus_v3 product names a minting purpose constructor minting_script/1 is unverified; I did not use or invent it. Check route not run (lane forbids parsers/compilers); accepted-pending-route per A6.

## karda

- No exported entry: the source declares no validator (lib/ module) and the locked surface sanctions only the spendingValidator combinator (KRD-15.2), so no combinator application or exportValidator registration exists - a forced deviation from the fixture's four-part skeleton (KRD-01/KRD-03), not a purpose swap.
- purpose: spending records this file's own endpoint (both exports are spending-validator helpers, source line 18); the corpus row's 'Minting' label covers the pattern's coordination endpoint whose body is the mint_validator callback parameter (source line 29), not in this file - sibling lanes disagree (pascard/adabasic spending, cardalog minting+spending); controller reconciles.
- validate_mint (source lines 24-40) translated as contract-in-comments only: ScriptPurpose value construction, positional redeemer-list indexing with expect-failure, and pair projection (.1st/.2nd) are unattested locked-surface forms (KRD-13, KRD-15 items 5/6).
- No membership surrogate was substituted for validate_mint's positional index check - it would state a weaker rule than the source; recorded, not silenced.
- tx`mint / redeemers TxInfo views are unsanctioned (KRD-15 item 6), so the spending-side caller of these helpers cannot be instantiated on this surface.
- validate_mint_minimal signature deviation: (mint_script_hash; mint) collapse to a single amounts parameter because assets.tokens (Value-to-token-map traversal, KRD-15 items 5/13) is unattested; the policy-id parameter has no remaining role.
- dict.is_empty negation mapped to the threshold-reduction idiom movedCount:+/0<>amounts; mintedOrBurnt:movedCount>=1 (KRD-08); vectorized 0<> generalizes the authority's attested 0< mask - no dict primitives exist at artifact level.
- Aiken parameter types (PolicyId, Value, Pairs<ScriptPurpose,Redeemer>, Dict<AssetName,Int>) have no karda counterpart; parameters are untyped.
- Source use-imports (aiken/collection/dict, aiken/collection/list, cardano/assets, cardano/transaction, source lines 13-16) and pub visibility have no counterparts; no imports: line because no PlutusV3 adapter symbol is referenced.
- The single-execution guarantee (source lines 2-3, 10-11) is a redeemer-mechanism property carried in the header narrative; no enforceable form exists on this surface.
- Parse gate not run by this lane (L-4); at the campaign base commit the karda route is pre-lock and rejects locked forms (style guide Verification note), so A6 accepted-pending-route treatment is expected.

Lane uncertainties for the reviewer: Purpose token: chose spending because both exports are spending-validator helpers (source line 18) and the minting body is the mint_validator callback parameter (line 29) not in this file; the catalogue row's 'Minting' labels the pattern. Sibling lanes for this unit disagree (pascard/adabasic: spending; cardalog: minting+spending) - controller should reconcile at T-17. Whether an artifact with no combinator/export satisfies the campaign's parse-gate expectations is the controller's call: no sanctioned combinator exists for a library (that half still queued), while the minting entry has its combinator since KRD-27 (R3-MK lane, merged 2026-10-08) — the no-export posture stands as the register's own DO for this row (KRD-17 names CU-084 karda); fabricating a datum-less spendingValidator would invent structure the source lacks. 0<> as a vectorized not-equal mask generalizes the attested 0< fragment; if the reviewer reads 'comparisons' narrowly there is no attested negation fallback. Parse check not run per lane law L-4 (controller verifies).

## pascard
- Datum stand-in: the source entry point reads no datum (validate_mint_minimal takes the mint value only, tx-level-minter.ak:45-47), so accept rows carry the stand-in datum Constr 0[]; the datum encoding is a harness stand-in the artifact never decodes.
- Lane w3f (PARTIAL, 2026-12-09): the unit ships a compiling artifact. validate_mint_minimal over the mint tokens (tx-level-minter.ak:45-47) is rendered as a scan of the flattened mint field for an entry of MintScriptHash (rows acc-minimal-mint-one-token, acc-minimal-burn, acc-minimal-two-tokens, acc-minimal-policy-among-others, rej-minimal-empty-mint, rej-minimal-other-policy-only, rej-minimal-near-policy). validate_mint (:24-40) requires a redeemer entry keyed Mint(mint_script_hash) through TxRedeemerOf (:33-35; rows acc-mint-redeemer-at-index-0, acc-mint-redeemer-at-index-1, rej-mint-wrong-policy-purpose, rej-mint-spend-purpose-only, rej-mint-rewarding-purpose-of-same-hash, rej-mint-no-redeemers).
- Disclosed divergence (accept-more): the positional list.at(redeemers, mint_redeemer_index) (:110) has no PasCard rendering, because the transaction redeemers map is reachable only through the keyed TxRedeemerOf. The index is decoded and not honoured, so a wrong, negative or out-of-range index that the source rejects (:110-112) is accepted when the Mint(mint_script_hash) entry exists elsewhere: rows div-mint-index-points-at-spend, div-mint-index-out-of-range, div-mint-index-negative, div-mint-index-at-other-policy (SOURCE REJECTS, artifact accepts). The missing construct is a positional (map-entries) view of the transaction redeemers map.
- Harness, disclosed: the spending shell, the Constr 0 [] unit datum, the redeemer-selected export, and the caller-supplied mint_validator fixed to accept (:106, :116) are harness; the tokens handed to the callback are therefore unused. Zero-quantity mint entries are not exercised (the ledger does not produce them).
- Battery refs: r37-batteries/CU-084.json (23 rows, 8 original accepts, 15 original rejects of which 4 are div- rows; runner reports CLAIM-VERIFIED PARTIAL at default and -O1); script parameter in r37-batteries/CU-084.params.json.
- (retired form, superseded w3f) Lane l88 r27 (batch C5, verified centrally):
- (retired form, superseded w3f) RECORDED GAP (lane 88 r27, C5): the unit ships no artifact. The r22
  bare-accept shell was fail-OPEN at consumer level: it accepted spends with
  an empty mint and spends minting under a foreign policy only, both rejected
  by a consumer built on validate_mint_minimal's mint-tokens gate
  (tx-level-minter.ak:45-47) — value-proven by r27 battery
  CU-084.prefail (reject rows mismatch at -O1:
  retired form accepted, consumer rejects).
- (retired form, superseded w3f) Every leg is inexpressible: the mint-field token lookup and non-emptiness [CAP:MINT]
  check need negation and Value operations (PAS-15(11)/(12); PAS-11 bars
  invented mint accessors); the positional redeemer lookup needs collection
  access and Option partial lookups (PAS-15(6)/(8)); ScriptPurpose
  construction/equality has no form (PAS-15(11)); the callback is a
  function over generic types (PAS-15(7)/(9)).
- Honest guard: require(OwnPolicyMintPresent(ctx.TxInfo, ctx.Redeemer))
  spells the minimal helper's gate over the mint tokens (tx-level-minter.ak:45-47);
  a non-zero amount minted/burnt (retired form, superseded w3f). OwnPolicyMintPresent has no
  surface predicate, so check/compile refuse located [PASC-EP-E008] naming
  it (mint_script_hash is a parameter, none fabricated, A7; the
  mint-adjacent MintsExactlyOne form would overconstrain the source and is
  not reused).
- (retired form, superseded w3f) Net acceptance relation vs the source module: neither stronger nor weaker
  (the module defines no acceptance relation of its own); strictly weaker
  against any consumer spending validator built on these helpers. The
  recorded cost is the mint-coupling check's liveness. Review sets the
  posture (PAS-19).

- (retired form, superseded w3f) Bare-accept body failed OPEN (retired form) where the source spend validator rejects when the mint check fails — recorded deviation, not a silence.
- (retired form, superseded w3f) Mint-field token lookup and non-emptiness check (validate_mint_minimal, !dict.is_empty) unexpressible: PAS-15(11) negation, (12) Value ops; PAS-11 forbids invented mint accessors like Context.Tx.Mint reads.
- (retired form, superseded w3f) Positional redeemer lookup expect Some(rdmr_pair) = redeemers |> list.at(mint_redeemer_index) unexpressible: PAS-15(8) Option/Some partial lookups, (6) collection access.
- (retired form, superseded w3f) ScriptPurpose construction and equality Mint(hash) / rdmr_pair.1st == mint_purpose: purpose inspection and equality spell through the purpose cast with = (purpose-cast and CU-022/CU-058 precedents); the Mint-purpose leg is not instantiated on this spending arm.
- (retired form, superseded w3f) Callback mint_validator: fn(Redeemer, Dict<AssetName, Int>) -> Bool stays unrendered: function declarations are PAS-15(7), and Dict/generic-Pairs sit outside the PAS-15(9) type register (lists only).
- (retired form, superseded w3f) No minting-purpose artifact written: the pattern's policy logic is a user callback whose body is not in the source file; writing one would fabricate it.
- (retired form, superseded w3f) No policy id preserved: the source is fully parameterized (mint_script_hash); none fabricated.
- (retired form, superseded w3f) FC04 mint forms (MintsExactlyOne, AuthoritySpent) not reused under spending: evidenced only under the minting purpose, and MintsExactlyOne would overconstrain (source allows any non-zero mint or burn; one endpoint execution is not one token).
- (retired form, superseded w3f) Parse gate not run by this lane (ask forbids parsers/builds); expected to parse via route-register forms only — controller verifies.

Lane uncertainties for the reviewer: The source is a library, so its 'actual script purpose' is a judgment call: spending follows the exports' documented use; a minting reading would require inventing the callback body, which is not in the file. The artifact uses only route-register forms (FC00 shell; clause order copied from gate-evidenced sibling CU-041) and is expected to parse, but the parse gate (dune exec pascard -- parse) was NOT run by this lane — the ask forbids running parsers; the controller verifies. Reviewer is queued; no self-acceptance.
- (retired form, superseded w3f) Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-084-transaction-level-minting agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.
## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: a pattern LIBRARY whose coordination endpoint is the MINTING purpose (the coupled endpoint's body is the mint_validator callback parameter, not in this file): a minting combinator is sanctioned (KRD-27, R3-MK lane merged 2026-10-08 — the KRD-15(2) minting-half bar is retired), and a spendingValidator registration would fabricate an entry and a required-Just datum the source does not declare.
- Unblocks at: nothing further — the R3-purposes blocker retired with KRD-27 (R3-MK lane, merged 2026-10-08) and the no-export posture is the register's own DO for this row (KRD-17 names CU-084 karda), so the recorded-gap posture stands by design.
- Net acceptance relation: no entry is registered — the artifact deploys nothing; it accepts nothing and rejects nothing.
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.


## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - cabol #2: delegation to the higher-order mint_validator(redeemer, tokens) callback not translatable (CBL-25).
  - pascard #5,#6: Callback mint_validator fn(Redeemer, Dict<AssetName, Int>) -> Bool unexpressible; the pattern's policy logic is a user callback whose body is not in the source file.
  - adabasic #1,#7: library of two functions; the higher-order mint_validator callback cannot exist (ABA-20).
  - cardalog #3: mint_validator parameter fn(...) -> Bool, no Horn spelling (CLG-15).

The class closes as a RECORDED RE-DERIVATION POSTURE; the terminal state is
the goal's own law: "Higher-order callbacks close by recorded posture (CC-0238) — do not invent interpreter surfaces" (RESIDUAL-CLOSURE-2026-10-05.goal:131-132).

Why no locked surface can carry the shape: every blocked form above is a
FUNCTION-TYPED value — a caller-supplied callback or a source-defined
subroutine. No language in the family has a function-typed datum field, a
function literal, or a function-declaration form on the locked surface
(cabol CBL-25 — "no user-defined FUNCTION/PROCEDURE definition"; pascard
PAS-15(7); adabasic ABA-20 FUNCTION row; karda KRD-15 sanctions q lambdas
only as local binders, never function-valued parameters; cardalog CLG-15
excludes call/1 and closure forms), and the landed R4-P1 deployment-sidecar
parameter channel cannot host one — "Parameter values are DATA ONLY: the
channel must not carry functions (CC-0238 posture)" (SUB-PARAM-1,
STYLE-GUIDE.md). No interpreter surface exists or will be invented to
evaluate a stored function (goal law above).

Closest sanctioned spelling (what re-derivation does today, per language
carrying (b) bullets in this unit):

  - cabol — inline the callee body as named paragraphs under PERFORM (passes nothing, CBL-25) plus CALL builtin probes for the intrinsic parts (LD-C4 catalogue); what cannot inline records the gap (CBL-26, citing CBL-25).
  - pascard — flat legs in the PAS-17 shell (guard comparisons; no function declarations, PAS-15(7)); the callback's per-case policy restates flat or drops disclosed (PAS-19 posture rungs).
  - adabasic — flat legs of one SPENDING validator with the delegated policy carried as owed-policy comments (ABA-20 FUNCTION row; no iteration, ABA-13; posture rungs ABA-22).
  - cardalog — clause-based helpers — one ground clause per case under the export_validator/1 entry (CLG-03/CLG-08/CLG-09); no meta-call, no closure forms (CLG-15).

The karda cell records the same subject from the purpose side (the coordination endpoint's body is the mint_validator callback parameter, not in this file) but blocks additionally on the minting-combinator gap (KRD-15(2)); its strict-mesh (b) bullet set is empty because the named blocker there is the purpose/view class.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## R4-MO map-operations posture (2026-10-13, lane R4MO)

- The inner-map iteration residual STANDS: `PERFORM VARYING K,V IN
  <map-name>` requires a declared MAP-OF item, not a loop-bound value —
  transform_perform.ml:558-560 (the exact refusing path), unchanged by
  this lane.
- The keyed-read substitute LANDED (R4-MO ship): for known keys,
  `map-value-of-key` reads a loop-bound inner map as a raw Data operand
  and `map-entry-count` censuses it — the inner-map census corner of the
  `dict.is_empty` law is now keyed-read surface
  (`test_mo_mint_shape_accepts_single_token_policy` reads exactly an inner
  token map reached as a raw Data value).
- Enumeration over a loop-bound map stays the named residual: the
  unblocking form is a loop-bound map iteration statement (PERFORM VARYING
  over a map-valued expression) — a future statement-form campaign's work.
- No artifact byte change — correct posture (accepted row byte-frozen).

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=5 accepts=1/1 rejects=1/4 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-084-transaction-level-minting_battery.py.
- Disclosure: paired-mint widening disclosed (rows 1-4); mint_validator callback fixed to const-True.

## r32 (lane 94, review r31 B2)
- Class: PARTIAL, rows=5 accepts=0/1 rejects=4/4 dflt_o1_agree=True.
- Rewrite: the spend gate is dropped (no validate_mint/1 clause, CLG-17(b) reject-all) — the paired-mint redeemer entry plus True-callback coupling (:24-40) and the minimal token-map non-emptiness (:45-47) are inexpressible (no locked-surface relation reads the tx-level redeemers list, the mint field, or a higher-order callback), and the r31 subset clause accepted 3 rows the source rejects (rows 2-4). Row 1 (source ACCEPT under the disclosed const-True callback instantiation) is a disclosed under-accept; rows 2-5 reject on both sides.
