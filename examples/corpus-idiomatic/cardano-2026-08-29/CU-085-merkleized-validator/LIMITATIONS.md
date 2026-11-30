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
- Lane l88 r27 (batch C5, verified centrally):
- RECORDED GAP (lane 88 r27, C5): the unit ships no artifact. The r22
  bare-accept shell was fail-OPEN at consumer level: it accepted spends with
  no withdrawals entry and spends whose withdrawals entry carries a key
  credential, both rejected by a consumer built on the delegation helpers
  (merkelized-validator.ak:53-77, purpose match via utils.ak:24) —
  value-proven by r27 battery CU-085.prefail (reject rows mismatch at -O1:
  retired form accepted, consumer rejects).
- Every leg is inexpressible: the positional redeemer-table lookup behind [CAP:LOOPS] [CAP:DATUM-NESTED]
  expect Some needs collection access and Option partial lookups
  (PAS-15(6)/(8)); the Withdraw(Script(..)) purpose match needs
  purpose-inspection, construction and equality (the '=' comparison form
  ships, CU-058 precedent, but purpose-construction values stay out of
  its reach, PAS-15(11)); the generic redeemer records are undeclarable (PAS-04,
  PAS-15(3)/(10)); callbacks and coercers are function declarations
  (PAS-15(7)); the input-identity and result checks need equality
  (PAS-15(11)).
- Honest guard: require(DelegatedResultMatches(ctx.TxInfo, ctx.Redeemer))
  spells the withdrawal side's gate — the claimed result equals the
  computed result (computation_withdrawal_wrapper,
  merkelized-validator.ak:104-111; validation variant :116-121).
  DelegatedResultMatches has no surface predicate, so check/compile refuse
  located [PASC-EP-E008] naming it (the redeemer stands in as the shape
  placeholder for the generic ComputationRedeemer/ValidationRedeemer; no
  amount, hash literal, or mint logic is fabricated, A7).
- Net acceptance relation vs the source module: neither stronger nor weaker
  (the module defines no acceptance relation of its own); strictly weaker
  against any consumer validator built on these helpers. The recorded cost
  is the delegation check's liveness. Review sets the posture (PAS-19).

- Source is a lib/ module with no validator: rendered as one bare-accept entry program skeleton (no module form, PAS-15(1)); exactly one file authored, so the pattern's spending+withdrawal two-script coupling is not rendered as two artifacts.
- Purpose clause: source leaves purpose undeclared; the delegated-to script is withdrawal/rewarding, so the artifact carries the purpose in the header only (CU-085 device, PAS-15(13)); dropped alternative `purpose spending` (CU-084/086 reading, taken by the sibling AdaBasic lane) disclosed in header — controller reconciles (PAS-20).
- Generic redeemer records ComputationRedeemer<a,b>/ValidationRedeemer<a> not declared — generics barred (PAS-04), concrete field types would be fabricated (PAS-15(3),(10)); no redeemer ABI carried (CU-086 precedent).
- Positional redeemer-table lookup list.at(redeemer_index) under expect Some (utils.ak:23) inexpressible (PAS-15(6),(8)). [CAP:LOOPS]
- ScriptPurpose construction/equality Withdraw(Script(withdraw_script_hash)) == rdmr_pair.1st (utils.ak:24) stays outside the evidenced forms; comparison over arithmetic operands evidences >= only (PAS-15(11)).
- Pairs<ScriptPurpose, Redeemer> argument type not declarable (PAS-15(9)).
- Caller-supplied coercer/computation/validation callbacks (fn(Data) -> a, fn(a) -> b) undeclarable (PAS-15(7)); the wrapped function/validation bodies are callback parameters not present in the source file.
- Input-identity and result checks (source :73, :98, :110) need an equality operator — the '=' comparison form ships (CU-058 precedent); the input-identity side (tx-input resolution) stays unmapped [CAP:INPUT-ENUM] (PAS-15(11)).
- Posture of the refused pre-conversion body: bare accept, documented fail-open (PAS-19(c), CU-084 precedent; evidenced by r27-batteries/CU-085.prefail.json rows accept-delegated-result, reject-no-delegation, reject-key-credential-side); no artifact ships; net relation: neither stronger nor weaker vs the module itself (it defines no acceptance relation), strictly weaker (accepts a strict superset) vs any consumer validator.
- utils.ak dependency's fuzzers/off-chain test scaffolding lie outside the pinned source path and are not translated; its get_withdraw_scripts_redeemer_at lookup legs are covered in the header analysis.
- Doc-comment summation example ([1,2,3,4,5] -> 15, source :26-36) is illustrative prose, not policy — not translated.
- Parse gate not run (lane law bars parsers/compilers); route-register shell 1 expected to parse per the style guide — controller verifies.
- Source carries zero signers, deadlines, amounts, hash literals, or mint logic; the artifact adds none (A7).

Lane uncertainties for the reviewer: Purpose/subject judgment: the source declares no validator or purpose; I followed the CU-089 same-repo precedent (purpose none, clauseless shell) because exports split 2/2 between consumer-side helpers (characteristically spending validators) and withdrawal-side wrappers, and `rewarding` is unspellable (PAS-15(13)). The parallel AdaBasic lane's sibling artifact (CU-085-merkleized-validator.abas, written during this ask, not touched by me) chose `purpose spending` with the same no-policy body — both readings are precedented (CU-084/086 vs CU-089); per PAS-20 the controller reconciles subjects per unit, and my header records the dropped spending alternative with its reason. Parse gate not run (lane law: no parsers/compilers in this lane); shell-1 forms are route-register and expected to parse.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-085-merkleized-validator agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2279] at line 84 of the .abas. Needs source guard per line-1 comment.
- Diagnostic-vs-capability: the [ABAS-E2279] diagnostic is a shape/type refusal on the DIM projection line, not a capability predicate; the gap is Withdraw-purpose redeemer lookup (delegated validation) per the header.
- Source is a lib module, not a validator: artifact renders the spending-side integration point as vehicle — source states no script purpose of its own (disclosed in header purpose token and comment block)
- Withdrawal ("computation staking") half of the coupling has no boundary: WITH Ctx.SCRIPT AS SPENDING is sanctioned, but the purpose-specific branches (withdrawals list, ScriptPurpose values, redeemers-list access) are inexpressible (ABA-08), so computation_withdrawal_wrapper/validation_withdrawal_wrapper endpoints are unwritable
- No redeemers-list access or indexed pair lookup: get_withdraw_scripts_redeemer_at (utils.ak:18-26), including its expect-Some index-range failure, is inexpressible (locked context exposes no redeemers, ABA-08)
- No script-purpose value or equality test and no Withdraw(Script(hash)) spelling (probe ABA-20-rewarding.abas): the purpose-match leg of the pattern is inexpressible
- No higher-order callbacks: the delegated computation, input/output coercers and validations are caller-supplied and unrepresentable (named FUNCTIONs exist but cannot receive caller-supplied logic; ABA-20 FUNCTION row)
- No generic types: ComputationRedeemer<a,b> (:37-40) and ValidationRedeemer<a> (:45-47) are unrepresentable (simple in-file TYPEs spell, probe ABA-20-infile-type.abas,
but not parameterised ones); the parameterised declarations are a locked-surface
gap (ABA-20)
- Record-typed redeemer access beyond bare SELECT CASE REDEEMER is unspellable in this SPENDING CONTEXT shape
(record fields bind only under MATCH Ctx.REDEEMER WHEN AS, probe ABA-20-sha2-ok.abas reads preimage that way; scalar key/time views spell in REQUIRE positions, probe
ABA-08-redeemer-key-view.abas), so input_arg/result payloads are unreadable here; no SELECT CASE was fabricated since the redeemer types are records, not constructor sums
- No USES schema declared: source is datum-agnostic; a stand-in schema would fabricate a construct with no source counterpart (ABA-03; CU-086 posture)
- Recorded gap (ABA-22 rung b): no leg of the source helpers is expressible; the REJECT sits below the check refusal (unreached; line 81) and the unit ships no artifact, so no fail-closed posture is deployed and nothing is accepted, rejected, or fail-closed by it; not deployable in the source's place
- Parse route not run by this lane (work order forbids parsers/builds): `dune exec adabasic -- parse <artifact>` and the accepted-pending-route determination remain with the controller

Lane uncertainties for the reviewer: The module is named "merkelized" but contains no merkle/hash logic — only withdrawal-redeemer delegation; I rendered the pinned module as-is and invented no merkle-proof machinery. The redeemer_index indirection implies a caller-agreed redeemer ordering; unrepresentable here, disclosed only. Whether the source's equality operator would be spellable is moot (nothing is accessible to compare) and unverified — no accepted locked-surface artifact citing `==` was surveyed. Parse verification (`dune exec adabasic -- parse`) was NOT run: the work order forbids this lane from running parsers/builds; the controller owns route verification and the A5/A6 accepted-pending-route decision. Reviewer token left `queued` per ABA-24(1); senior review pending.

## karda

- No validator-skeleton counterpart: source declares no entry/datum/identity literals, so no imports:, no combinator, no exportValidator — no-export posture (KRD-17), per CU-084/CU-086/CU-089 disposition.
- Withdrawal-redeemer fetch (redeemers pair-list traversal, positional indexing with expect-failure, Withdraw(Script(hash)) purpose check; utils.ak:18-26) kept as contract: no sanctioned TxInfo redeemers view (KRD-15(6)); views beyond documented ones are unsanctioned guesses (KRD-06).
- Generic redeemer records ComputationRedeemer<a,b>/ValidationRedeemer<a> undeclarable — no inline or generic type declarations; datum types come only from imported constrType modules (KRD-14).
- First-class function parameters (input_data_coercer, output_data_coercer, function, validation callbacks) unspellable — coercion/computation legs kept as contract (CU-086 precedent: no function-valued parameters, no expect).
- validation_withdrawal_wrapper (source:116-121) rendered not at all — its entire body is the callback application, no expressible residue.
- delegated_compute's declared-result return (source:76) is value plumbing with no policy content, unrendered.
- Both rendered equality kernels take relocated parameters (fetched-and-coerced withdrawal input, computed result arrive by parameter) — parameter-relocation deviation per CU-084 amounts / CU-089 resolved-bounds precedent.
- Merkle machinery absent from pinned source (grep -ic merkle -> 0 in file; lib+validators content search -> none at dab05940) — none added; net acceptance relation: neither weaker nor stronger as a policy (source defines no endpoint of its own; no surrogate replaces the fetch protocol or callbacks).
- Purpose recorded 'none (library module)' per CU-089 precedent — diverges from the parallel AdaBasic sibling's 'spending' record; needs controller reconciliation across the unit's languages (KRD-18).
- dune karda syntax route not run (lane-forbidden; controller verifies) — artifact is accepted-pending-route per A6, the base-commit route rejecting the locked surface per the style guide's verification note.

Lane uncertainties for the reviewer: Purpose record: I wrote 'none (library module -- no validator or script purpose in source)' following CU-089, the only karda precedent for a purposeless lib (same repo+commit); the parallel AdaBasic sibling wrote 'spending (...the pattern's delegated leg is a withdrawal staking validator)' — divergent purpose records for one unit need controller reconciliation (KRD-18). The dune karda syntax route was NOT run (lane-forbidden; the style guide's verification note records the base-commit route rejects the locked surface anyway, so the artifact is accepted-pending-route per A6). The 'no merkle machinery in source' claim rests on my case-insensitive greps of the pinned file (0 hits) and the repo lib+validators trees at dab05940 (no files).

## cardalog

- Delegating-half body wholly gapped: transaction-level redeemers list.at lookup at redeemer_index (utils.ak:23) has no attested relation (TxInfo field 9 unexposed, the CU-084 record).
- Withdraw(Script(hash)) purpose equality (utils.ak:24) gapped: no withdrawal/rewarding purpose constructor in the locked head schema (a would-be withdraw_script/1).
- input_data_coercer/output_data_coercer and function/validation callbacks inexpressible: higher-order, call/1 excluded (CLG-15).
- Redeemer payload binding (input_arg/result) has no attested clause-head pattern (CLG-15).
- Withdrawal (wrapper) half not rendered at all: no attested purpose constructor carries it and its bodies are callback applications — acceptance widened accordingly (recorded, never silent).
- delegated_compute's result return dropped as non-policy (Horn predicate is boolean); entry named delegated_validation/1.
- Net acceptance relation (CLG-17): strictly WEAKER than the source's delegating gate — the entry accepts every well-formed spending-purpose context, where the source additionally required a Withdraw-purpose redeemer at the given index for the given staking validator hash with input_arg equal to the delegating input.
- Source parameters (staking_validator, function_input, coercers, redeemer_index, function/validation) recorded, not relocated to a datum and no literal fabricated (CLG-19.3, CLG-10 — no expressible call site).
- Illustrative docstring prose (the [1,2,3,4,5]→15 summation example, source :26-36) not translated — documentation, not policy.
- Accepted-pending-route per A6: locked-form artifact; the check route was not run by this lane (controller verifies).
- No datum module imported: the library is datum-agnostic; _Datum is a named ignore whose enclosing schema still checks the position (LD-D1) — disclosed skeleton note, not a policy change.

Lane uncertainties for the reviewer: Purpose token spelled 'spending+withdrawal' (the CU-084/CU-086 coupling form for this repo's library rows, whose sources reference a purpose); the concurrently written sibling lanes diverge — abas 'spending (...)', karda 'none (library...)' with no export, pascard renders the skeleton alone. Subjects agree (delegating/spending side or nothing); token reconciliation is CLG-18 controller business. Reviewer stays queued (never self-accept). I did not run the check route (lanes prohibited; accepted-pending-route per A6, HARNESS.md baseline 2026-09-22). Posture choice (spending shell + recorded widening, not CU-055 reject-all) rests on the same-repo CU-084/CU-086 precedent: the module imposes no concrete policy of its own — all gate values are caller parameters. If the controller prefers rung (b) for this row, the edit is dropping the one fact clause.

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
