# LIMITATIONS — CU-083-withdraw-zero-stake-validator

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Purpose-key leg (source line 57) not rendered: ScriptPurpose Withdraw tag unpinned by any in-repo authority — artifact accepts any purpose at the indexed redeemers entry (weaker).
- withdraw_redeemer_validator callback (lines 31/50/63) not rendered: user-defined functions do not exist on this surface (CBL-25; CU-086 validator_function / CU-087 validation_logic treatment).
- Withdrawal amount bound (WS-WITHDRAW-AMOUNT) but unconsumed — its only consumer is the callback gap.
- validate_withdraw (source 27-39) not rendered: its fixed legs are a strict subset of the rendered legs (CBL-29 dropped alternative).
- validate_withdraw_minimal (source 69-77) not rendered: strict subset of the rendered legs (dropped alternative).
- withdraw_script_hash relocated to WS placeholder VALUE SPACES (CBL-30(3)); as shipped the artifact accepts nothing (fail closed). — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — WITHDRAW-SCRIPT-HASH as a declared leading Data binder with the withdrawal script's hash applied from the sidecar (another script's hash is deployment configuration, not owning identity); the accepted artifact keeps its VALUE SPACES posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Indices relocated to the REDEEMER (consumer's ExampleSpendRedeemer shape) — disclosed parameter/trust-model change (CBL-30(3)).
- TxInfo fields 6/9 rendered as Maps per the V3 wire (plutus_v3.ml); source list.at(i) positional reads become step-counted map iterations in serialization order (EXIT PERFORM avoided: no-op per GAP-L9).
- Withdrawals key typed as the source's bare Credential; if the served V3 key is StakingCredential-wrapped the credential check never fires (fail-closed).
- Consumer's example legs (out-ref echo, withdraw_amount == 0) not rendered — consumer policy, not row policy (CU-087 treatment).
- Negative indices reject via authored guards (vendored stdlib list.at bottoms out at None) — authored, disclosed.
- Unexercised compositions flagged for review in the banner: MAP-OF DATA key typing, redeemer-derived loop bounds, integer EVALUATE MATCHING binds on the boundary REDEEMER.
- Not parsed/built by this lane (forbidden by the ask); locked-surface forms are expected to be rejected by the pre-lock route per A6 — controller owns verification.

Lane uncertainties for the reviewer: W7 disclosure: CU-083 is a user-ruling makeup-wave promotion (2026-09-30 rulings); the license token records the ask's value MIT exactly, not re-derived. Two wire encodings could not be pinned in-repo: (1) the ScriptPurpose Withdraw constructor tag — plutus_v3.ml pins ScriptInfo tags only, and the snapshot's only vendored cardano stdlibs are a pre-V3 vintage with a divergent ScriptPurpose (Mint/Spend/Withdraw/Publish), so the purpose-key leg is a recorded gap, never a guessed tag; (2) the withdrawals map key wrapper — rendered as the source's bare Credential; if the served V3 key is StakingCredential-wrapped the check never fires (fail-closed direction). The other three artifacts in the unit directory (.abas/.clog/.karda/.pascard, timestamps 10:10-10:20) are sibling language lanes' work, not mine; I wrote only the .cabol. Per the ask, no parse/build was run — the controller verifies.

## pascard
- Lane l88 r27 (batch C5, verified centrally):
- RECORDED GAP (lane 88 r27, C5): the unit ships no artifact. The r22
  bare-accept shell was fail-OPEN at consumer level: it accepted spends
  with no withdrawals map and spends whose withdrawals entry carries a key
  credential, both rejected by a consumer built on validate_withdraw_minimal
  (stake-validator.ak:74, :76) — value-proven by r27 battery CU-083.prefail
  (reject rows mismatch at -O1: retired form accepted, consumer rejects).
- Every leg is inexpressible: positional redeemer/withdrawals lookups [CAP:INPUT-ENUM] [CAP:DATUM-LIST]
  behind expect Some need collection access and Option partial lookups
  (PAS-15(6)/(8)); ScriptPurpose construction/equality and
  credential equality stays unrendered (`=` is evidenced per CU-022/CU-058
  precedent; the retired wording claimed only >= (retired form,
  superseded r32)); the Credential operand type has no surface form
  (PAS-15(10));
  the generic Pairs parameters and higher-order callbacks are
  undeclarable (PAS-15(9)/(7)); no accessor exposes the redeemer map or
  withdrawals list (PAS-11 bars invented accessors).
- Honest guard: require(WithdrawDelegationPresent(ctx.TxInfo,
  ctx.Redeemer)) spells the minimal helper's gate — the withdrawals entry
  at withdrawal_index carries Script(withdraw_script_hash)
  (stake-validator.ak:69-77). WithdrawDelegationPresent has no surface
  predicate, so check/compile refuse located [PASC-EP-E008] naming it
  (withdraw_script_hash is a parameter of every export and none is
  fabricated, A7).
- Net acceptance relation vs the source module: neither stronger nor weaker
  (the module defines no acceptance relation of its own); strictly weaker
  against any consumer spending validator built on these helpers. The
  recorded cost is the delegation check's liveness. Review sets the
  posture (PAS-19).

- Library module with no validator entry: rendered as one entry program shell; this surface has no library/module form (PAS-15(1)) — subject choice disclosed in header.
- validate_withdraw: positional redeemer lookup list.at(index) behind expect Some inexpressible (PAS-15(8), (6)) — narrative only. [CAP:DATUM-LIST]
- ScriptPurpose construction/equality Withdraw(Script(h)) == rdmr_pair.1st: the artifact pins the spending clause and carries this check as narrative only; the ScriptPurpose and Credential operand types sit below the locked surface (PAS-15(10)).
- Credential build/equality Script(withdraw_script_hash) and withdrawal_pair.1st == withdrawal_credential stay unspelled (PAS-15(10); CU-088 same-repo precedent) — narrative only.
- Generic Pairs<ScriptPurpose, Redeemer> / Pairs<Credential, Lovelace> parameter types undeclarable (PAS-15(9)) — narrative only.
- Higher-order callbacks fn(Redeemer) -> Bool and fn(Redeemer, Lovelace) -> Bool undeclarable (PAS-15(7)) — the withdrawal-side logic stays outside the artifact, as it already does in the source.
- No evidenced accessor exposes the transaction's redeemer map or withdrawals list; invented accessors barred (PAS-11) — none invented.
- Posture: bare accept, documented fail-open (PAS-19(c)); no reject channel exists (PAS-15(4)); net relation — neither stronger nor weaker against the module itself, strictly weaker (accepts a strict superset) against any consumer spending validator built on these helpers.
- withdraw_script_hash is a parameter, not a source literal: not relocated (PAS-21(3) has no datum/redeemer landing place) and not fabricated (A7).
- Source declares no redeemer enum (the callbacks play the redeemer role), so PAS-18 has no constructor order to preserve.
- Purpose preserved as spending (all exports serve spending validators per source docstrings); the rewarding delegation target is narrative-only, never swapped.
- Dependency utils.get_withdraw_scripts_redeemer_at is inlined in the header narrative, not a separate artifact (one-file interlock I-6).

Lane uncertainties for the reviewer: License: this W7 row is a user-ruling promotion under the 2026-09-30 license caveat; the header records MIT exactly as the ask directs, with no independent corpus license record checked. Purpose: the source declares no script purpose of its own; I preserved spending per the source's own docstrings ("validation for spending UTxOs", :19-26) and the CU-084 same-repo precedent (all exports serve spending validators); a reviewer could prefer the rewarding/withdrawal framing since the delegation target is a staking script — the choice is disclosed in the header, not silent. Subject: the library is rendered as one entry program (no library form, PAS-15(1)). Parse gate NOT run — the ask forbids running parsers; the shell is CU-084-identical (expected to parse) but unverified by me; the controller verifies. Reviewer left queued per PAS-21(1); senior review pending.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface. Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2d.json CU-083-withdraw-zero-stake-validator agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2279] at line 42 of the .abas. Needs source guard per line-1 comment.
- Diagnostic-vs-capability: the [ABAS-E2279] diagnostic is a shape/type refusal on the DIM projection line, not a capability predicate; the gap is tx.withdrawals + redeemer-pair lookup per the header.
- Source is a library of three functions, not a validator: named FUNCTIONs exist, but validate_withdraw* take withdrawals/redeemer structures with no locked-surface spelling (ABA-08, no indexed access); rendered as one SPENDING validator (CU-084/CU-085/CU-087 same-repo posture) - intentional deviation.
- validate_withdraw's redeemers lookup (list.at + expect Some at withdraw_redeemer_index; utils.ak:23, stake-validator.ak:54-55) inexpressible: no redeemers-list context projection (ABA-08) and no indexed list access.
- ScriptPurpose equality Withdraw(Script(withdraw_script_hash)) (utils.ak:24, stake-validator.ak:57) inexpressible: no script-purpose value and no Script credential construction to compare (REWARDING CONTEXT spells per probe ABA-20-rewarding.abas, purpose-value comparison does not)
(scalar = over key hashes spells, probe ABA-20-keyhash-eq.abas, but there are
no credential operands on the locked surface).
- validate_withdraw_with_amount's withdrawals lookup and credential equality (:59, :61) inexpressible: no withdrawals context projection, no Credential values (probe ABA-08-ctx-withdrawals.abas).
- Higher-order withdraw_redeemer_validator callback (:31, :50; applied :38, :63) unrepresented: no closures/higher-order application (named FUNCTIONs exist but cannot receive logic as arguments); the delegated policy is carried in comments only.
- validate_withdraw_minimal (:69-77) gets no separate entry; all three helpers collapse into one validator's owed-policy comments (CU-084 precedent for validate_mint_minimal).
- The withdrawal (staking) endpoint of the trick has no boundary: WITH Ctx.SCRIPT AS SPENDING is sanctioned, but the purpose-specific branches (withdrawals list, ScriptPurpose values, redeemers list) are inexpressible (ABA-08); that leg is also not defined in this source file.
- withdraw_script_hash has no spelling: no script-hash constant literal exists (FAM-2 open decision, ABA-16); carried as a documented parameter, never fabricated.
- No USES/datum module: the source defines no datum schema and is datum-agnostic; a stand-in module would fabricate a construct with no source counterpart (ABA-03), per the same-repo precedent.
- Recorded gap: unconditional REJECT "withdraw-zero coupling cannot be verified on this surface" sits below the check refusal (unreached; line 42); the unit ships no artifact, so no fail-closed posture is deployed and nothing is accepted, rejected, or fail-closed by it. Nothing here is deployable in the source's place.
- Parse route (dune exec adabasic -- parse <file>) NOT run by this lane (ask forbids parsers/builds); locked-surface conformance is argued from fixture/authority/precedent forms and route verification is controller-owned (A5/A6).

Lane uncertainties for the reviewer: purpose: the source defines no validator; chose 'spending' from the helpers' own docstring (:19-26) and the repo's only validator usage (spend validator, validators/examples/stake-validator.ak:15-43); the corpus row category is 'Stake validator / withdrawal' and a reviewer may want the withdrawal reading noted (same tension as sibling CU-084). License MIT is recorded verbatim per the work order; this is a user-ruling W7 promotion row and I did not independently check the corpus row's own license field (the upstream repo is MIT; row-level record is controller-owned). Parse route NOT run (ask forbids parsers/builds); accepted-pending-route verification per checklist A5/A6 is controller-owned. A sibling lane's .clog artifact sits in the same unit directory; untouched by this lane (interlock I-6).

## karda

- No entry registered: module declares no validator; no withdrawal/staking combinator sanctioned (KRD-15(2)) - no-entry posture per KRD-17 (CU-084/085/089 same-repo precedent)
- Redeemers/withdrawals TxInfo views unattested (KRD-15(6)); the fetch protocol (positional list.at under expect, source :33-38/:54-55/:59/:74) kept as contract, not code
- ScriptPurpose value construction/inspection (utils.ak:24; source :57) inexpressible
- Script(hash) credential wrapper has no locked spelling; equality is done over relocated comparable values
- Higher-order callbacks (fn(Redeemer)->Bool :31; fn(Redeemer,Lovelace)->Bool :50) unexpressible; validate_withdraw's callback-only body (:33-38) and with_amount's tail (:63) have no expressible residue
- Pair projection .1st/.2nd and the withdrawn Lovelace plumbing (:63) inexpressible
- Residual decision rendered as a pure Boolean lambda over relocated parameters (entry credential, script hash) - KRD-19(3) instance/trust-model change, disclosed in the header
- Net acceptance relation: no entry registered, so the artifact admits nothing; neither weaker nor stronger versus the source module, which defines no endpoint of its own (sentence recorded in the artifact header per KRD-17)
- Worked-example citations (validators/examples/stake-validator.ak :8-11, arm 15-44, zero-check :42) are off-surface facts only, per the sibling-citation practice
- Module docstring prose (:1-10) not translated as policy (CU-085 disposition)

Lane uncertainties for the reviewer: W7 makeup promotion: license recorded exactly as the work order gives it (MIT); the pinned repo's LICENSE was independently read (MIT, Anastasia Labs 2024), but the corpus row's own license record was not consulted. Sibling artifacts for this unit (CU-083 .abas and .clog, same wave) disclose opposite net postures - abas reject-all/strictly stronger, cardalog accept-spending-entry/strictly weaker - while karda follows its own accepted same-repo twin (CU-085: no entry, residual identity lambda, neither weaker nor stronger); the controller reconciles per unit (KRD-18). Reviewer left 'queued' per law. No compiler/parser route was run (work order forbids it): locked forms are accepted-pending-route per A6, controller-verified at the integration gate.

## cardalog

- No locked-surface relation exposes the tx-level redeemers list, so the positional fetch at withdraw_redeemer_index (source :33, utils.ak:23) is unexpressible — dropped from the clause, recorded (CLG-15).
- Withdraw(Script(withdraw_script_hash)) purpose equality (source :57, utils.ak:24) is unexpressible: no withdrawal/rewarding purpose constructor is attested (a would-be withdraw_script/1) — dropped.
- No relation exposes the tx withdrawals field (Pairs<Credential, Lovelace>, source :48/:59/:74), so the withdrawal-amount and minimal-presence legs are unexpressible; no tx_output/2 surrogate substituted (it would state a rule the source does not).
- Credential construction/equality Script(withdraw_script_hash) (source :52/:61/:76) is unexpressible: no self-script-hash accessor; the hash is a caller parameter, no literal fabricated (CLG-10/FAM-2).
- Positional list.at indexing with expect-Some option binding (source :54-55/:59/:74) has no Horn spelling — dropped.
- The higher-order withdraw_redeemer_validator callbacks (source :31-32/:50) have no Horn spelling (call/1 excluded, CLG-15) — the delegated per-call policy is unrepresented.
- Only validate_withdraw is exported; validate_withdraw_with_amount and validate_withdraw_minimal are carried in the header narrative with no separate entries (CU-084 minimal-variant practice).
- Semantics widening: the exported gate accepts every well-formed spending-purpose context — strictly WEAKER than all three source gates; the withdrawal half is not rendered (no attested purpose constructor); recorded, never silenced (A2/CLG-17).
- Entry arity is 1 (one ground context argument, LD-D1) versus source function arities 4/6/3 — nominal mapping; source arguments ride in the context schema and recorded parameters.
- Accepted-pending-route (A6): locked-surface forms; the cardalog check route was NOT run per lane rules (no parsers/compilers) — controller verifies.
- Header records license MIT exactly as the ask gives it (W7 user-ruling promotion row); no license verification, upgrade, or omission performed.

Lane uncertainties for the reviewer: W7 license caveat: CC-0083 is a user-ruling promotion row (post-acceptance follow-up under the 2026-09-30 rulings); the header records license MIT exactly as the ask gave it — I did not independently inspect the upstream LICENSE, and the promotion record is controller-owned. purpose token 'spending+withdrawal' follows CU-085 (same repo/commit, same utils dependency, W4-accepted); a bare-'spending' reading is arguable since the withdrawal validator's own logic lives in the caller's callback, not this file — reviewer may flag. _Datum as a bare named ignore at the option position follows CU-084/CU-085; no direct fixture precedent. Whether a future cardano_plutus_v3 product exposes a withdrawals relation or a withdraw_script/1 constructor is unverified; I used and invented neither. The cardalog check route was NOT run (lane law forbids parsers/compilers): accepted-pending-route per A6 — controller verifies.

## Controller unit-level reconciliation (H-4 consistency pass, 2026-10-05)

A single fresh-eyes cross-language pass (the T-31 pattern; read-only)
scored this unit's five cells together post-Q-R and recorded the
controller reconciliation the W7 reviews deferred:

- Subject split (the recorded class): the source is a library of three helpers
with no validator, and the five cells render five different subjects —
cabol the fixed legs on the lead consumer's spending boundary (fail-closed
as-shipped via the disclosed VALUE SPACES placeholder), karda the shared
withdrawal-side credential decision (no registered entry), pascard the
module as one bare-accept shell (documented fail-open, PAS-19(c)),
cardalog a validate_withdraw/1 entry carrying the spending half
(documented fail-open, strictly weaker), adabasic the spending-side
witness as one REJECT (fail-closed). Purpose tokens diverge (spending
x3, none, spending+withdrawal), each disclosed. The cardalog/adabasic
rung difference is DISCRETIONARY (both languages could take the
fail-closed rung — cardalog uses reject-all in its own CU-133 cell);
endorsed as-is because each cell's net relation is accurate against its
named comparator and every divergence is disclosed in-artifact. The
STATUS.md registry sentence that misfiled cardalog as fail-closed was
corrected (commit 8e1f7dd9a).
- Ledger reality (sweep-qr-final-reverification.jsonl): cabol IMPROVE (exit 0), adabasic IMPROVE, cardalog IMPROVE, pascard HOLD
(was already clean), karda HOLD KARD-E2832 (no-export posture — a
recorded honest residual, not a divergence defect).
- Disposition: SPLIT ENDORSED — library row; the five subjects are the five strongest
readings each ladder found, each fail-direction accurate; harmonization
declined (the fail-closed majority would erase cardalog's and pascard's
recorded accept-set facts, changing reviewed cells).


## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: a LIBRARY-ONLY module (the source declares no validator or script purpose of its own): the locked four-part module form requires exactly one purpose combinator and an explicit export (KRD-03, KRD-05), so any registration would fabricate an entry the source does not have.
- Unblocks at: a queued controller decision — a sanctioned library-module form (a recognized no-endpoint module kind), not any current stage.
- Net acceptance relation: no entry is registered — the artifact accepts nothing and rejects nothing; neither weaker nor stronger than the source (the source defines no endpoint of its own).
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.


## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - cabol #2: withdraw_redeemer_validator callback not rendered (CBL-25).
  - pascard #6: fn(Redeemer) -> Bool and fn(Redeemer, Lovelace) -> Bool undeclarable (PAS-15(7)).
  - adabasic #1,#5: library of three functions; higher-order withdraw_redeemer_validator callback (ABA-20).
  - karda #5: callback-only bodies, no expressible residue.
  - cardalog #6: higher-order callbacks, no Horn spelling (call/1 excluded, CLG-15).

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

The unit's subject is the withdraw_redeemer_validator callback family: the source delegates the per-withdrawal decision to caller-supplied functions. The karda row's ledger note is refreshed via R4P3-dispositions.json (the callback blocker named precisely; controller applies).

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## R4-MO map-operations posture (2026-10-13, lane R4MO)

- Banner composition "MAP-OF DATA key typing" is now EXERCISED surface: the
  R4-MO keyed probes compare RAW Data keys (PEqualsData) and unwrap values
  at the declared MAP-OF value type, so integer-keyed, bytestring-keyed,
  and Data-keyed maps are all keyed-read surface. The probe suite
  value-tests the integer- and bytestring-key shapes on concrete maps
  (`test/test_call_cps.ml`, R4-MO block); a DATA key rides the same
  equalsData comparison with no re-lift.
- The banner's other two compositions ("redeemer-derived loop bounds",
  "integer EVALUATE MATCHING binds") stay flagged for review — they are not
  map-operations class forms.
- No artifact byte change — correct posture.
