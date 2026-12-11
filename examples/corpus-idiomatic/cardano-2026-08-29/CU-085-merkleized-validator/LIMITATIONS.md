# LIMITATIONS — CU-085-merkleized-validator

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Pure-library row with no script entrypoint: rendered as the consumer-side spending boundary (CBL-29); the withdrawal-side wrappers (.ak 104-121) are the disclosed dropped subject — their fn(a)->b parameters are uninstantiated generics.
- delegated_compute's returned result has no acceptance effect at the boundary and no value-returning function form exists (CBL-25); only its two expects are rendered.
- Higher-order coercers (fn(Data) -> a) render as the LINKAGE typed decode plus raw-Data comparison; data-equals is stronger than the source's post-coercion equality when a caller's coercer projects a subfield (fail-closed corner).
- Withdrawal-redeemer arity split (ComputationRedeemer 2 fields vs ValidationRedeemer 1) is not probeable on opaque Data (CBL-25); only the shared Constr 0 tag is checked — a short redeemer passes where the source's expect rejects (fail-open corner).
- Opaque Constr positions are arity-unchecked: an over-long purpose Constr passes the field-0 reads where the source's structural equality rejects (narrow fail-open corner); the deep purpose checks still gate. The redeemers pair element's Constr-0 tag IS checked — RDMR-PAIR carries TAG 0 (the CU-011 WALLETS wrapper idiom), so a non-Constr-0 pair element can no longer slip the element decode.
- WS-DELEGATED-INDEX PIC 9(4) caps the redeemer index at 9999 (source unbounded); higher indices truncate (extreme corner; deliberate widening of the FC03 PIC 9(2) exemplar, disclosed).
- Out-of-range indices fault the subscript at run time — same accept/reject verdict as the source's expect None, differing only in failure mode (runtime error vs expect).
- staking_validator relocates to a deployment-time VALUE SPACES placeholder rather than the datum: datum relocation would let the datum owner retarget the delegation (trust-model change) — CBL-30(3) alternative, CU-084 spelling. — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — exactly the retargeting case the channel is reserved for (datum relocation would let the datum owner retarget the delegation); STAKING-VALIDATOR as a declared leading Data binder with the staking script's hash applied from the sidecar; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- redeemer_index and function_input instantiate as spend-redeemer field and datum payload per the repo's example deployment; the example's [x, second_integer] list assembly has no locked construction form (no Data list builder, CBL-25), so the input is carried whole in the datum.
- The spend redeemer shape (ExampleSpendRedeemer = TAG 0, two INTEGERs) and the Option<Int>-shaped datum are instantiation shapes drawn from validators/examples/merkelized-validator.ak (same repo, same commit), not from the pinned file, which defines no spend boundary.
- Spend-redeemer Constr tag unchecked (decoding-strictness accepted class, lane 59): the LINKAGE `05 REDEEMER USAGE DATA TAG 0` read takes the two INTEGER fields positionally without comparing the Constr tag (CPS: unConstrData plus positional field reads, no tag equality) — a Constr 1 [index, second] redeemer decodes exactly like the example's Constr 0 shape, while non-Constr Data still faults. The tag feeds no signature, amount, recipient, address, token, deadline or state-selection check: the carried index must still pass the withdrawal-purpose, script-credential, delegate-hash and input-match gates. Net-relation sentence: accepts malformed encodings of data this translation does not read (the spend-redeemer Constr tag).
- Not parsed or compiled: the ask forbids parser/compiler runs; the artifact was verified by construction against the style guide, LOCK, Phase 8 LD-C3/LD-C4, and accepted prior-wave artifacts only — the controller's locked-route check is pending.

Lane uncertainties for the reviewer: The pinned file is a generic library, so every datum/redeemer shape in the artifact is an instantiation choice — pinned to the repo's own validators/examples/merkelized-validator.ak at the same commit and disclosed in the banner. Parser acceptance of the wrapped `03 DELEGATED-REDEEMERS / OCCURS DYNAMIC.` entry and of a subscripted LINKAGE child whose OCCURS group sits under TX-INFO is grounded in attested forms (LOCK:20-22, CU-011 WALLETS group-occurs, CU-138/CU-032 subscripts-in-CALL) but was NOT executed — the ask forbids parser/compiler runs; the controller's parse check is the gate. Boundary-decode semantics for the OCCURS element follow the accepted CU-011 WALLETS spelling (RDMR-PAIR TAG 0 wrapper pins the pair's Constr-0 tag; the two pair fields remain opaque DATA positions). Mechanism grounding: transform_expr.ml:373-549 (find_occurs_parent direct-child requirement, 1-based dynamic subscript, overrun fault) and transform.ml:2893-3033 (data-constr-*/data-equals CALL signatures) were read, not run.


## pascard
- FAITHFUL (Wave 4c, lane w4c-trees-ho): delegated_compute (:53-77) and
  delegated_validation (:81-99) fetch the redeemer pair positionally
  (MapAt over TxInfo.Redeemers in ledger order, utils.ak:18-26), check
  the Withdraw(Script(staking_validator)) purpose, decode the redeemer
  record and compare the coerced input; the input/output data coercers
  (:58-59, :86) are static fn(...) parameters specialized to the harness
  identity. The staking half runs computation_withdrawal_wrapper
  (:104-111) with the source's summation example (:26-35) and
  validation_withdrawal_wrapper (:116-121) with the harness accepting
  validation, both as fn(...) parameters. Every battery row matches the
  source verdict at default and -O1 under the pinned pluc
  (r37-batteries/CU-085.json, 36 rows: 9 accepts, 27 rejects).
- Index fidelity: rows rej-compute-index-points-at-spend,
  rej-compute-index-out-of-range, rej-compute-index-negative,
  rej-validation-index-points-at-spend and rej-validation-index-negative
  reject on the redeemer index alone (utils.ak:23), while in-range rows
  accept (acc-compute-matching-input, acc-compute-redeemer-at-index-1,
  acc-validation-matching-input). Input equality is order-sensitive
  (rej-compute-input-order, :73).
- Datum encoding (disclosed): the harness datum is a stand-in datum Constr 0 [] (0-field); the source library declares no datum type (merkelized-validator.ak:53-77), a consumed-subset stand-in per review r31 B2(a).
- Harness, disclosed: the spending shell, the Constr 0 [] unit datum (the
  source declares none), the redeemer-selected export, the identity
  coercers, the summation function and the accepting validation. Earlier
  PARTIAL history is in git history.


## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-085-merkleized-validator.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2107] at CU-085-merkleized-validator.abas:21:5 ('SPENDING' is not a statement: assign with 'SPENDING = expr' or invoke a SUB with CALL SPENDING(...)).
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-08-redeemer-key-view.abas (ABA-08), ABA-13-foreach-ok.abas (ABA-13), ABA-20-function-ok.abas (ABA-20), ABA-20-infile-type.abas (ABA-20), ABA-20-minting-own.abas (ABA-20), ABA-20-rewarding.abas (ABA-20), ABA-20-sha2-ok.abas (ABA-20).

## karda

- Wave 3f (PARTIAL, 2026-12-09): `PlutusV3.rewarding[Comp; logic]` renders the withdrawal half of the library. computation_withdrawal_wrapper (merkelized-validator.ak:104-111) computes function(input_arg) and requires it to equal result; the function is sum_of_squares (utils.ak:311-313) as in the repository's summation_staking_script (validators/examples/merkelized-validator.ak). The redeemer is ComputationRedeemer<List<Int>, Int> Constr 0 [input_arg, result] (:37-40); the list must hold integers only and the result must be an Int. The own credential and the transaction are not read. A non-rewarding purpose has no handler and rejects.
- Not rendered: the spending half. delegated_compute (:53-77) and delegated_validation (:81-99) read the transaction redeemers by position (list.at, utils.ak:23) and require the pair purpose to be Withdraw(Script(staking_validator)) (utils.ak:24); `tx.redeemers` is indexed only by purpose and a count of it fails KARD-E1024 (`#` (count) needs a ledger vector ... got a redeemer lookup). Missing construct: indexable or foldable tx redeemers (for example `tx.redeemers @ i` with an integer index, or a Data list of pairs for `PlutusV3.forRange` / `PlutusV3.mapFold`). The callbacks (input_data_coercer, output_data_coercer) are function-valued parameters. validation_withdrawal_wrapper (:116-121) belongs to a second staking script (forty_two_staking_script) and is not instantiated.
- The repository example spending_example passes one shared withdraw_redeemer_index to both delegated_compute and delegated_validation (validators/examples/merkelized-validator.ak), so a single redeemer pair would have to match two Withdraw credentials; it is not used as an oracle here.
- Net acceptance relation: 14-row original-shaped battery, 4 original accepts, 10 original rejects, 14 MATCH + 0 disclosed DIFFs. Claim: PARTIAL (the unrendered spending half).
- (retired form, superseded w3f) the earlier KARD-E1060 refusal record and the library-module artifact without an entry are withdrawn.

## cardalog

- Wave 3f open-world re-expression (PARTIAL): the pinned file is a pattern library with no validator (four generic helpers, :53-121). Rendered: the withdrawal half computation_withdrawal_wrapper (:104-111) instantiated as a rewarding validator over ComputationRedeemer(input_arg, result) (:37-40) with the summation function of the file's own doc example (:26-35): the bounded fold sum(input_arg) must equal result, inputs decode strictly as List<Int> and result as Int. 19-row battery: 5 of 5 accepts and 14 of 14 rejects matched (the doc example [1,2,3,4,5] -> 15, empty/negative/singleton/large sums, off-by-one results, wrong element/result/input shapes, wrong constructor, and the five non-rewarding purposes). No params sidecar: the instantiation needs no deployment binding.
- Not rendered: the spending half delegated_compute (:53-77) and delegated_validation (:81-99). They fetch the withdrawal redeemer pair POSITIONALLY through get_withdraw_scripts_redeemer_at (utils.ak, a sibling file outside the pin, imported at :20) and apply caller-supplied coercer callbacks (:58-59, :69-76); the CardaLog surface reads redeemers only by purpose key (tx_redeemer_lookup/3), a different relation, and a positional redeemers collection in the backend IR is outside src/cardalog, so no weaker rendering ships. validation_withdrawal_wrapper (:116-121) is also not instantiated: its callback has no consumer in the pinned file. The summation function itself is the doc-comment example (:26-35), not a pinned consumer; a deployment with a different function is a different instantiation of the same wrapper shape.
- Net acceptance relation: equal to the instantiated rewarding wrapper on every battery row; the spending-half helpers and the validation wrapper have no accepting counterpart here (fail-closed by absence).

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: a LIBRARY-ONLY module (the source declares no validator or script purpose of its own): the locked four-part module form requires exactly one purpose combinator and an explicit export (KRD-03, KRD-05), so any registration would fabricate an entry the source does not have.
- Unblocks at: a queued controller decision — a sanctioned library-module form (a recognized no-endpoint module kind), not any current stage.
- Net acceptance relation: no entry is registered — the artifact admits nothing on-chain; it accepts nothing and rejects nothing.
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.


## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - cabol #1,#2: dropped wrappers' fn(a)->b parameters; no value-returning function form (CBL-25).
  - pascard #7: caller-supplied coercer/computation/validation callbacks undeclarable (PAS-15(7)).
  - adabasic #5: delegated computation, coercers, validations caller-supplied (ABA-20).
  - karda #4,#5: first-class function parameters unspellable; wrapper body is pure callback application.
  - cardalog #3,#5: coercer/validation callbacks inexpressible (CLG-15); withdrawal half is callback applications.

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

This is the family's purest first-class-function row: coercers, computation and validation all arrive as function values. The karda row's ledger note is refreshed via R4P3-dispositions.json (controller applies).

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.
