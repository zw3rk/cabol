# LIMITATIONS — CU-087-utxo-indexer

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- validation_logic (source :40,:117, caller-supplied fn) not rendered - no user-defined functions (CBL-25); CU-086 validator_function treatment
- outputs[out1] existence (:39,:114) not rendered - no by-index output access in the shipped probe registry (CU-061 recorded the same gap)
- i == in1 position match (:38) not rendered - needs input enumeration; same CU-061 gap
- one_to_one_with_redeemer (:68-132) not rendered: redeemer filtering by stake credential (:81-100), qualifying-redeemer-per-pair count (:109), inputs[in1] credential expect (:113-116) - dropped alternative disclosed (CBL-29)
- indices parameter relocated to the redeemer (deviation from CBL-30(3) datum default; disclosed - action payload, the repo example's own carrier)
- spending_script_hash pinned at compile time (CBL-41 SCRIPT-PARAMETERS): OWN-HASH from the CU-087-*.params.json sidecar decoded by the bridge CALL to WS-OWN-HASH (the CU-019 MARKER-POLICY idiom); Stage-A instance H87 = 87*28. The pre-3f VALUE SPACES posture (unresolved -> census 0, only empty-index accepts) is history — Wave-3f re-expression.
- source's single combined guard (i==in1 && in1>in0 && out1>out0, one message) restated as its two conjuncts sharing the source's literal; position conjunct gapped
- pair int fields assumed Data Integer via data-constr-field-int (runtime error otherwise) - matches source Pair<Int,Int>
- non-list redeemer root rejected implicitly (nil-tag check + HEAD-LIST runtime error), no explicit top-level tag check - CU-213 idiom
- Net acceptance relation: strictly weaker than source helper one_to_one_no_redeemer under any validation_logic instantiation — accepts a strict superset (count and ascent laws exact; validation_logic, outputs[out1] existence and i == in1 unchecked); no acceptance relation vs the library row itself (helper 2 not rendered — disclosed subject choice, CBL-29).
- Wave-3f Stage-A (PARTIAL, executed default and -O1, approved pluc): the 5-row battery passes on both levels (uplc shas in VERIFICATION.md): empty-index and ascending-pairs ACCEPT with the pinned instance, position-mismatch and missing-output ACCEPT where the source rejects (recorded gap rows bound to the i==in1 and outputs bullets), minting-purpose rejects.

Lane uncertainties for the reviewer: locked-surface forms used are all attested (LOCK, FC03/CU-011/CU-061/CU-213/CU-010/CU-050/CU-136/CU-040). Two spellings flagged in-banner as grammar-legal yet not canonical-set-exercised now execute end-to-end here: the variable-census PERFORM VARYING bound (ascending-pairs ACCEPTs) and MOVE REDEEMER TO WS-PAIRS. Probe semantics (census counts ScriptCredential inputs at a hash) execute against the pinned instance (the CU-040-F-1 basis CU-011 records). Sibling karda cell renders both helpers; cabol renders helper 1 only (helper 2 needs redeemer-list traversal/by-index input access, absent from the shipped CALL registry) - per-language capability difference for controller reconciliation. As deployed (OWN-HASH pinned) the count and ascent arms accept well-formed index lists; the three recorded gaps stay fail-open corners.


## pascard
- Datum stand-in: the source entry point reads no datum, so accept rows carry the stand-in datum Constr 0[]; the datum encoding is a harness stand-in the artifact never decodes.
- Lane w3f (PARTIAL, 2026-12-09): the unit ships a compiling artifact. one_to_one_no_redeemer over the indices (multi-utxo-indexer.ak:18-56) is rendered: a loop over the transaction inputs that gates on the Script(spending_script_hash) payment credential (:34), consumes one remaining pair per script input (rows rej-more-script-inputs-than-pairs, rej-script-input-without-any-pairs), checks i == in1 && in1 > in0 && out1 > out0 (:38; rows rej-input-index-wrong-position, rej-first-script-input-skipped, rej-input-index-negative, rej-pairs-listed-in-reverse, rej-output-indices-descending, rej-output-index-duplicate, rej-output-index-negative), requires the output to exist (:39; rows rej-output-index-out-of-range, rej-no-outputs) and rejects leftover pairs (:54; rows rej-more-pairs-than-script-inputs, rej-pairs-without-script-inputs, rej-other-script-credential, rej-key-credential-same-hash, rej-duplicate-input-index-pairs). Rows acc-single-script-input, acc-two-script-inputs-ascending, acc-three-script-inputs, acc-wallet-inputs-interleaved, acc-output-index-gap, acc-last-output, acc-no-script-inputs-no-pairs, acc-script-input-with-stake-credential and acc-output-count-exceeds-pairs accept.
- NOT rendered (recorded gap, no divergence rows): one_to_one_with_redeemer (:68-131) folds over the transaction redeemers map, collecting the redeemer of every Spend purpose whose coerced stake credential matches (:81-100); PasCard has no iterable or positional view of that map (only the keyed TxRedeemerOf), so the export has no rendering and the harness redeemer has no constructor for it. The missing construct is a Data-map view of the transaction redeemers (TxInfo field 9) usable with MapEntries.
- Harness, disclosed: the spending shell, the Constr 0 [] unit datum, the bare Pairs<Int, Int> indices redeemer, and the caller-supplied validation_logic fixed to accept (:23, :40) are harness; the in1/input/out1/output values handed to the callback are therefore unused. MapEntries lists the redeemer map in reverse, so the K-th pair is read at position N - 1 - K (rows with two and three pairs prove the order).
- Battery refs: r37-batteries/CU-087.json (29 rows: 9 accepts, 20 rejects; runner reports CLAIM-VERIFIED PARTIAL at default and -O1); script parameter in r37-batteries/CU-087.params.json.
- (retired form, superseded w3f) Lane l88 r27 (batch C5, verified centrally):
- (retired form, superseded w3f) RECORDED GAP (lane 88 r27, C5): the unit ships no artifact. The r22
  bare-accept shell was fail-OPEN at consumer level: it accepted spends with
  overspent index pairs and spends with a missing paired output, both rejected
  by the fail arm (multi-utxo-indexer.ak:36, :39). The consumer is built on
  one_to_one_no_redeemer — value-proven by r27 battery CU-087.prefail
  (reject rows mismatch at -O1: retired form accepted, consumer rejects).
- (retired form, superseded w3f) Every leg is inexpressible: the per-input walk with positional list.at [CAP:LOOPS] [CAP:INPUT-ENUM]
  lookups has no loop or collection access (PAS-15(6),(8)); the
  payment-credential/Script-hash equality reads address internals beyond
  the evidenced comparison (= and >=, CU-022/CU-058, with the shipped
  SpendingScript cast); ScriptPurpose inspection with
  Spend filtering has no surface; index arithmetic and ==/&& chains sit
  outside the operator surface (PAS-15(11)); the helpers' indices list,
  script-hash parameters and callbacks have no declarable form (PAS-15(7),
  PAS-04, PAS-15(9)).
- (retired form, superseded w3f) Honest guard: require(IndexPairsOrdered(ctx.TxInfo, ctx.Redeemer))
  spells the pairing discipline — indices strictly ascending against the
  previously processed pair with matching credential and callback
  (multi-utxo-indexer.ak:25-54; with-redeemer twin :68-132).
  IndexPairsOrdered has no surface predicate, so check/compile refuse
  located [PASC-EP-E008] naming it (the indices list and script hashes are
  parameters, none fabricated, A7).
- (retired form, superseded w3f) Net acceptance relation vs the source module: neither stronger nor weaker
  (the module defines no acceptance relation of its own); strictly weaker
  against any consumer spending validator built on these helpers. The
  recorded cost is the pairing check's liveness. Review sets the posture
  (PAS-19).

- (retired form, superseded w3f) No library/module form (PAS-15(1)): the two helper functions cannot ship as callables; rendered as one entry program, modular structure dropped.
- (retired form, superseded w3f) No function declarations or higher-order values (PAS-15(7)): validation_logic and the spend_redeemer_coercer/stake_credential_extractor callbacks are undeclarable; their per-pair policy legs dropped. [CAP:LOOPS]
- (retired form, superseded w3f) No loops, collection iteration, or tx inputs/outputs/redeemers accessor (PAS-15(6)): the per-input walk and list.at positional lookups (source :26-53, :101-129) dropped. [CAP:LOOPS] [CAP:INPUT-ENUM]
- (retired form, superseded w3f) Address/credential reads stay outside the evidenced forms (comparison covers >= and =, CU-022/CU-058, with the shipped SpendingScript cast): payment_credential == Script(spending_script_hash) (:34) and stake-credential equality (:91, :115-116) read address internals beyond those forms, dropped.
- (retired form, superseded w3f) ScriptPurpose inspection stays outside the surface: the Spend(_)-only redeemer filter (:87) dropped.
- (retired form, superseded w3f) No Option/Some partial lookups (PAS-15(8)): expect Some(x) = list.at(i) (:39, :113-114) dropped.
- (retired form, superseded w3f) No arithmetic/equality/boolean operator surface (PAS-15(11)): i+1, ==, && ascending-index discipline (:38, :112) dropped. [CAP:ARITH]
- (retired form, superseded w3f) Generic Pairs<Int,Int> index-plan parameter and generic type parameter a undeclarable (PAS-15(9), PAS-04); source declares no datum/redeemer, so PAS-21(3) relocation has nothing to relocate. [CAP:DATUM-ABSENT]
- (retired form, superseded w3f) Posture of the retired form (retired form): bare accept failed OPEN where both helpers reject; net acceptance strictly weaker (strict superset) vs any consumer spending validator; no acceptance relation vs the module itself; review sets posture (PAS-19).
- (retired form, superseded w3f) All five source abort messages dropped — no reject channel exists (PAS-15(4)).
- (retired form, superseded w3f) Parse gate not run by this lane (forbidden); controller owns parse verification.
- (retired form, superseded w3f) Fidelity for this unit is purpose preservation plus documented policy; semantic equivalence is out of scope for this record.

Lane uncertainties for the reviewer: Parse gate NOT run — the ask forbids builds/parsers; the controller owns `dune exec pascard -- parse`; the shell-4 clause order is byte-identical to parse-verified precedents CU-084:48-54 and CU-086:51-57. Purpose attribution: the module declares no validator; `purpose: spending` follows the helpers' documented use ("performing spending validation", Spend-redeemer traversal) and the CU-084/CU-086 precedent; the AdaBasic sibling artifact (landed mid-task, same subject and precedent) confirms PAS-20 cross-language consistency so far. A reviewer could instead read the row as contract-free under PAS-20, but the helpers' spending role is the module's only on-chain content. Reviewer queued; final posture (documented fail-open vs another rung) is the senior review's call per PAS-19.
- (retired form, superseded w3f) Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-087-utxo-indexer agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.
## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-087-utxo-indexer.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2107] at CU-087-utxo-indexer.abas:21:5 ('SPENDING' is not a statement: assign with 'SPENDING = expr' or invoke a SUB with CALL SPENDING(...)).
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-13-foreach-ok.abas (ABA-13), ABA-20-function-helper.abas (ABA-20), ABA-20-function-ok.abas (ABA-20), ABA-20-or-and.abas (ABA-20).

## karda

- Wave 3f (PARTIAL, 2026-12-09): the library declares no validator, so the verdict oracle is `one_to_one_no_redeemer` (multi-utxo-indexer.ak:18-56) instantiated as the datum-unread spending handler (`PlutusV3.spending[Idx; indexLogic]`) of the script that owns the UTxOs: the redeemer is `indices: Pairs<Int, Int>` (:19), the Data Map of Int pairs (`PlutusV3.map[`int;`int]`); `spending_script_hash` (:20) is the own script hash (`own`); `validation_logic` (:23) is the instance's continuing-output rule (the paired output at the input's address with at least its lovelace). Every other purpose rejects.
- The source's single walk (:26-53) is stated over the pairs, the same accept/reject relation, with three `PlutusV3.mapFold` passes: (1) the input indices and (2) the output indices ascend strictly above -1 (`i == in1` forces the k-th script input to be the k-th pair's input, out1 > out0 with out0 starting at -1, :38); (3) every pair names an input whose payment credential is Script(spending_script_hash) (:34) and passes the callback with an existing output (:39-44, an out-of-range or negative index fails the script as the expect does); and the pair count equals the number of script inputs (the exhausted-list leg :36 and the leftover leg :54).
- Surface hole (disclosed, fail-closed): `one_to_one_with_redeemer` (:68-131), the staking (withdraw-zero) coupling variant, folds the transaction's whole redeemers map (:81-100, keeping the Spend purposes whose coerced stake credential matches) and then pairs that ordered list with the indices (:101-130). The karda surface only reads `tx.redeemers @ purposeData` for a known purpose; it has no iteration over the map. Minimal failing snippet: `PlutusV3.mapFold[0; {[a;k;v] a + 1}; tx.redeemers]` is refused with KARD-E1022 expected a scalar value, got a redeemer lookup (use `tx.redeemers @ purpose`); decoding it, `RM $ tx.redeemers`, is refused with KARD-E1025. So a rewarding purpose has no handler and rejects, where the Aiken withdraw-zero instance accepts a valid transaction: the two diff-withdraw-variant rows are disclosed DIFFs (expect = original accept, artifact = reject), both fail-closed; two more withdraw rows are original rejects that the artifact also rejects.
- The index relation per-pair callback and the own-hash derivation are instantiation choices the library leaves to the caller.
- Net acceptance relation: 26-row original-shaped battery, 8 original accepts, 18 original rejects, 24 MATCH + 2 disclosed DIFFs. Claim: PARTIAL.

## cardalog

- Wave 3f open-world re-expression (PARTIAL): one_to_one_no_redeemer (multi-utxo-indexer.ak:18-56) is rendered as a spending consumer with spending_script_hash = the own script hash and validation_logic = constant true. The foldl4 walk is rendered as its logical condition: equal count of own-script inputs and plan pairs, every pair at an own-script input position with an existing non-negative output position, strict ascent of both components against the previous pair. 19-row battery (7 accept / 12 reject), all matched live at default and -O1; the oracle is a literal port of the original walk.
- Instantiated, not library policy: validation_logic (:23, :40) has no Horn spelling; the artifact pins the constant-true callback.
- Not rendered: one_to_one_with_redeemer (:68-132) needs an iterable tx-redeemers view (Spend-purpose filter through a caller coercer callback); the surface has only the first-match tx_redeemer_lookup/3 and the backend IR has no redeemers collection.
- The index plan is carried as IndexPlan(Pairs) = Constr 0 [Map] because a bare Pairs redeemer cannot be destructured on this surface; the library takes indices as a plain argument, so the carrier is a consumer choice. aiken_scott_utils.list.foldl4 is not part of the pinned file; the walk is read as a left fold that fails early.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- (retired form, superseded w3f) this earlier karda record described the retired surface and is withdrawn; see the `## karda` section above.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- (retired form, superseded w3f) this earlier karda record described the retired surface and is withdrawn; see the `## karda` section above.

## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - cabol #1,#4: validation_logic (caller-supplied fn) not rendered (CBL-25); one_to_one_with_redeemer helper not rendered.
  - pascard #1,#2: helper functions cannot ship as callables (PAS-15(1)); validation_logic and the coercer/extractor callbacks undeclarable (PAS-15(7)).
  - adabasic #3: functions and higher-order callbacks are gaps (ABA-20).
  - karda #6: function-valued parameters outside the locked set.
  - cardalog #4,#8: higher-order callbacks, no Horn spelling (CLG-15); parameter list names the coercer and validation_logic.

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
  - karda — the KRD-08 fused reductions — a callback-driven fold re-derives as fused `+/`/`&/` reductions over an explicit vector (q lambdas as local binders only, KRD-15); where the walked collection itself needs an unsanctioned TxInfo view, the leg stays contract comments (KRD-17 posture ladder).
  - cardalog — clause-based helpers — one ground clause per case under the export_validator/1 entry (CLG-03/CLG-08/CLG-09); no meta-call, no closure forms (CLG-15).

The karda row's ledger note keeps its R4P2K refresh unchanged: the
coverage.jsonl note already names the class ("its helpers take caller
callbacks and fold walks — the higher-order-callbacks class … the (b)
callback posture stays with the R4-P3 posture lane") — this section is that
posture. CU-087 is not in R4P3-dispositions.json: the WO names CU-083/
085/088 only (the controller applies those), so no further refresh of this
row is implied by this lane. The unit's karda fold-walk bullet
(list_extra.foldl4) blocks on iteration/control flow (its own census
class); the KRD-08 fused-reduction spelling is the re-derivation route
once the walked collection is available.

cabol #4 sits on the mesh edge, counted IN on wrapper-subject grounds: its
subject one_to_one_with_redeemer is itself the function-shaped form — the
second source helper, whose body consumes the caller-supplied
validation_logic callback — while its named blockers are data-shape
(redeemer filtering by stake credential, the qualifying-redeemer-per-pair
count, the inputs[in1] credential expect) and its in-file citation is the
subject-selection law CBL-29, not CBL-25; cabol #1 carries this unit's
CBL-25 function-form blocker. The mirror adjudications apply the same rule
to their texts: CU-084 karda #3 OUT (subject is the minting endpoint's
purpose wiring, not a function form; named blocker the minting combinator — retired by KRD-27 (R3-MK lane, merged 2026-10-08); the purpose-wiring ground stands)
and CU-086 cabol #4 OUT (named blocker output introspection; the (b)
subject carried by its #6/#8).

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.
