# LIMITATIONS — CU-089-validity-range-handling

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Wave 3a re-expression (ADDENDUM 13(3)): the unit is open-world Structured BASIC (`VALIDATOR NormRange SPENDING CONTEXT Ctx`) compiled through the shared `Cardano_ir` lowering. The v0.1.0 `Ctx.ValidityEnd <= Ctx.ValidityStart` spelling is retired.
- The source is a pure helper, normalize_time_range (validity-range-normalization.ak:25-60), folding a ValidityRange into NormalizedTimeRange (:16-22). It states no script purpose; the SPENDING validator is the vehicle that runs the helper's one policy on chain: accept every range except InvalidRange.
- Resolved bounds: the `VALIDITY_*` fences compare the normalised bounds (open bounds moved inward by one, as resolve_lower :62-68 and resolve_upper :70-76 do). InvalidRange for two finite bounds is resolved lower >= resolved upper (:47-54). The artifact finds the resolved lower bound by a static 50-step bisection over `VALIDITY_STARTS_AT_OR_AFTER` (one bit per step, domain 0 <= lower < 2^50 milliseconds), requires a finite upper bound (`VALIDITY_ENDS_AT_OR_BEFORE` at 2^60) and rejects when `VALIDITY_ENDS_AT_OR_BEFORE(Ctx.Validity, Lower)` holds.
- Fail-closed rule (family ruling: no row where the original rejects and the artifact accepts): the fences read an infinite bound as unbounded without telling the sign, so a PositiveInfinity lower bound or a NegativeInfinity upper bound would be indistinguishable from a valid Always/FromNegInf/ToPosInf shape. The artifact therefore rejects every range with an infinite or negative lower bound and every range with an infinite upper bound.
- Disclosed differences (16 of 33 battery rows, all original accepts / artifact rejects): the source accepts FromNegInf (:42-43, 6 rows), ToPosInf (:33-34, 6 rows) and Always (:41, 4 rows); the artifact rejects them. All InvalidRange rows, including the PositiveInfinity-lower and NegativeInfinity-upper rows, reject on both sides. Malformed bound data rejects at the bound read, as the source's pattern match fails (:58).
- Domain note: lower bounds below 0 or at or above 2^50 milliseconds read as infinite by the bisection and reject; POSIX times on the ledger lie far inside this domain. Not a battery row.

## cabol

- NormalizedTimeRange (5-constructor sum type) undeclarable - CBL-25 no user-defined types and no value-returning functions; preserved as banner documentation only, and no value of it can be constructed or returned.
- Five-way value-level bound-type classification (NegInf/PosInf/Finite + inclusivity flags) inexpressible - USAGE POSIX-TIME-RANGE is an opaque typed view with no EVALUATE-able bound-type tag; generic data-constr destructuring is attested only on datum operands, never the context interval field. Runtime arm separation IS expressible: both probes succeed exactly when both bounds are Finite, and the offending probe errors otherwise.
- resolve_lower (closed t -> t, open t -> t+1) and resolve_upper (closed t -> t, open t -> t-1) are materialized explicitly via CALL "tx-valid-from" / CALL "tx-valid-to" (V3 ScriptContext probe registry; the probes honor the closure boolean and return the finite bound as an integer).
- The finite-finite InvalidRange re-check (.ak:50-54) is expressed: normalized lower >= normalized upper rejects (word-relational comparison on the two probe results), else accepts - the source's ClosedRange; no strengthening (CBL-26 respected; the interval's own two ends are the operands).
- Semantic divergence (forced tightening, both directions): a NegInf lower bound errors CALL "tx-valid-from" and a PosInf upper bound errors CALL "tx-valid-to" at runtime, while the source classifies those ranges as meaningful (Always/FromNegInf/ToPosInf); the arm-5 residual pairs (which also hold an infinite bound) reject the same way, matching the source's InvalidRange verdict.
- Generality narrowing: the source re-performs the phase-1-duplicated check "in order to keep this helper generic for ValidityRange instances from any source" (.ak:47-49); the gate binds the transaction's own validity range only.
- Net acceptance relation (CBL-28): the source is a total pure classification with no acceptance relation; the artifact accepts exactly the source's ClosedRange class, rejects InvalidRange faithfully, and rejects Always/FromNegInf/ToPosInf - strictly stronger than a caller gating on the source's classification, whose three infinite classes are meaningful.
- Spending wrapper (TAG 1) is a disclosed CBL-29 subject choice; dropped alternative: an opaque purpose-agnostic ScriptInfo child.
- Aiken use imports and pub type declarations untranslated (A3 single-file law, CBL-24).
- REJECT BECAUSE literal is a CABOL addition (the source has no failure messages); CBL-07, CU-041 precedent.
- Parse route not run by this lane (work order forbids builds/parsers; controller verifies); locked forms expected accepted-pending-route per style-guide A6.

Lane uncertainties for the reviewer: 1) Posture re-recorded after w1-r1 R-1: the CBL-28(a) expressible-subset default dissolves the earlier reject-all-vs-bare-accept dilemma - the gate renders the one expressible policy leg (the two probes + the InvalidRange re-check); the infinite-bound arms reject as a recorded forced tightening, not as a posture choice. 2) TxInfo field 8 (signatories) and the SpendingScript Maybe-Datum slot are FILLER USAGE DATA here: policy-driven decoding reads only field 7, deviating from the FC01 five-artifact profile that types field 8; the placements are grammar-legal but unattested in this combination. 3) purpose token value 'none (pure library; spending wrapper disclosed)' is the first library-row purpose spelling in the campaign; controller may want a canonical form. 4) Parse/check not run (lane law; controller verifies); locked forms expected accepted-pending-route per style-guide A6. 5) Sibling language lanes share the unit directory (.abas/.karda/.pascard present); this lane wrote only the .cabol file.

## cardalog

- Source has no script purpose; the spending_script head is the disclosed artifact vehicle, not a purpose swap.
- No upper-bound validity relation on the locked surface: resolve_upper (:70-76), Always/FromNegInf/ToPosInf arms (:41-43, 56-57) and the lower>=upper re-check (:47-54) are untranslatable capability gaps.
- Integer successor arithmetic (+1/-1) has no attested locked-surface form.
- No raw-interval read (bound_type/is_inclusive destructuring :28-39); validity data reachable only through checked views.
- NormalizedTimeRange values cannot be constructed or returned (boolean Horn policy); only the 0-4 tag skeleton is carried and no class is ever derived.
- Forced tightening: NegativeInfinity-lower ranges (source-valid Always/FromNegInf) reject at the probe (tx_validity_start/2 infinite-bound failure).
- Residual fail-open: raw ranges surviving ledger phase-1 but normalizing to an empty interval (inclusive [t,t], the source's InvalidRange class) are accepted.
- Nominal arity change: the one-argument source function maps to the one ground context argument of export_validator/1.
- aiken/interval and cardano/transaction imports are library plumbing, not translated.
- Accepted-pending-route (A6): locked-form artifact; today's check route rejects the locked surface and no parse/check was run (forbidden by the ask; controller verifies).
- The module's total value-level classification has no Horn spelling beyond the probe and tag skeleton; only its accept/reject-grade fragment (lower-bound probe) is rendered.
- Net acceptance relation (CLG-17): the source module defines no acceptance relation (the
  classifier is total and aborts for none), so against the module itself the artifact is
  neither weaker nor stronger; against a hypothetical consumer that rejects InvalidRange
  classifications it is neither strictly weaker nor strictly stronger - it accepts spends
  whose raw range survives ledger phase-1 yet normalizes to an empty interval (the residual
  fail-open entry above), and rejects NegativeInfinity-lower spends that such a consumer
  would accept (the forced-tightening entry above). (Matches artifact header :85-96.)
- The CLG-12 `:- predicate/1` / `:- argument/4` / `:- determinism/2` directive forms used for
  normalized_class_tag/1 (artifact :115-117) are LD-D3 authority-sanctioned supplemental
  forms, not fixture-attested (CU-017 LIMITATIONS:40 precedent); the `integer` type name and
  the `in`+`semidet` tag-fact shape follow CU-017 :36-38.
- Constructor tags 0-4 for NormalizedTimeRange (artifact :113, :119-123) are presumed from
  Aiken's declaration-order convention (source :16-22); no compiled blueprint exists in the
  pinned snapshot to confirm them (CU-017 LIMITATIONS:41 precedent). The presumption is
  policy-inert here: no clause selects any class, so no index assignment changes the
  accept/reject behavior.

Lane uncertainties for the reviewer: 1) determinism(normalized_class_tag/1, semidet) is declared under mode in (each bound call matches at most one distinct fact; CU-017 tag idiom); if the checker reads determinism mode-independently, five facts would need nondet/out - unverifiable here because the ask forbids running the checker/parser. 2) The schema-completeness claim for the _Datum variable at the option position is taken from the queued CU-086 cardalog sibling (same repo, commit, wave), not from an executed check. 3) tx_validity_start/2 infinite/malformed-failure semantics are cited from the Phase 8 authority (fc01-cardalog) and the locked fixture, not executed. 4) Posture: expressible-subset default CLG-17(a) with the probe spelled, aligning with CU-086 cardalog for the same library situation; the AdaBasic sibling chose fail-closed REJECT - the controller reconciles per CLG-18.

## karda

- NormalizedTimeRange (5 variants, source:16-22) undeclarable: no inline type declarations and no user-variant value construction on the locked surface; type carried in header comments only.
- normalize_time_range's bound_type dispatch (NegativeInfinity/Finite/PositiveInfinity pairs, source:40-59) untranslatable: no branching (KRD-07) and no sanctioned checked view for upper bound, bound types, or inclusivity flags (KRD-06, KRD-15(6)).
- Infinite-bound classes FromNegInf/ToPosInf/Always unreachable: the locked tx[`validity;`from] view rejects infinite bounds on access rather than classifying them (authority 977-981).
- resolve_lower/resolve_upper (source:62-76) untranslatable: is_inclusive branch needs branching; exclusive-to-inclusive +/-1 needs integer arithmetic, outside the sanctioned locked set (KRD-15 list; no locked artifact attests it).
- Deviation: the expressible InvalidRange re-check takes the resolved inclusive bounds as parameters (the resolution itself is inexpressible) — inputs-by-parameter, CU-084 amounts precedent.
- Deviation: class-valued decision rendered as Boolean projection closedRangeValid (1b iff ClosedRange, 0b iff InvalidRange, equal bounds invalid); the other four classes have no Boolean projection.
- No-export posture: source declares no validator/datum, so no imports:/spendingValidator/exportValidator registration; net acceptance: the source module defines no acceptance relation, so the artifact is neither stronger nor weaker against it (KRD-17 sentence).
- aiken/interval and cardano/transaction imports are library plumbing, not policy; not translated.
- accepted-pending-route: locked-form artifact; syntax check not run (forbidden by this ask: no parsers/compilers); campaign-base route rejects the locked surface per the style guide's verification note; controller verifies at the integration gate.

Lane uncertainties for the reviewer: purpose token: source has no script purpose; I wrote 'none (library module ...)' mirroring the pascard sibling read this session — controller reconciles the unit. Boolean polarity: the class-valued decision is rendered as closedRangeValid (1b iff ClosedRange, 0b iff InvalidRange incl. equal bounds), documented in-artifact. Arithmetic gap: I conservatively record integer arithmetic as outside the sanctioned locked set (KRD-15 list omits it; no locked artifact attests it; the pascard sibling recorded the same gap as PAS-15(11)) — reviewer should confirm. Syntax route NOT run: the ask forbids parsers/compilers; per the style guide's verification note the campaign-base route rejects the locked surface anyway, so the artifact is accepted-pending-route (A6) pending the controller's integration-gate re-verification. Senior review pending; reviewer token left 'queued' (KRD-19(1)).

## pascard

- Lane w3d3 (FAITHFUL, Wave 3d-3, 2026-12-09): the classifier is now rendered in full instead of an accept-all stub. The raw validity interval is decoded (`Validity as TInterval`) and classified exactly per normalize_time_range (validity-range-normalization.ak:40-59): Always (NegInf, PosInf); FromNegInf (NegInf, Finite); ClosedRange / InvalidRange when lower >= upper (Finite, Finite); ToPosInf (Finite, PosInf); every other pair InvalidRange. resolve_lower (+1 on an exclusive lower bound) and resolve_upper (-1 on an exclusive upper bound) are rendered (ak:62-76). Class FAITHFUL (40/40 rows agree, 0 DIFFs; rows acc-always and rej-redeemer-integer): (1) the source defines no accept/reject relation (it returns NormalizedTimeRange values), so the classification is observable only through an ADDED harness relation, the redeemer-claimed NormalizedTimeRange (Constr 0 [lower, upper] | 1 [upper] | 2 [lower] | 3 | 4, declaration order ak:17-21) must equal the classification of the tx's own validity interval; wrong variant, wrong payload, wrong arity or a non-NormalizedTimeRange redeemer rejects (rows rej-always-claimed-invalid, rej-closed-wrong-upper, rej-redeemer-wrong-arity, rej-redeemer-integer); (2) no function returning a variant value exists on the surface, so kind and payload live in locals; (3) the spending purpose is a contract-free wrapper choice, other purposes reject through the cast, which the source defines no relation for; (4) the datum is never read. Value-proven in r37-batteries/CU-089.json (40/40 rows: 21 accepts, 19 rejects, default and -O1, pinned pluc, verdicts derived from ak:40-76).
- (retired form, superseded w3d2) No script purpose in source (lib module): the artifact pins the spending purpose (SpendingScript cast, decided purpose pinning ADDENDUM 8(1)); nothing else swapped (PAS-03).
- (retired form, superseded w3d2) NormalizedTimeRange (ClosedRange/FromNegInf/ToPosInf/Always/InvalidRange) and its payload fields (lower/upper: Int) undeclarable — PAS-15(3) variant-with-payload gap; no enum is declared or dispatched on in this file (the retired route-register bare-constructor enum was dropped by the l88 port).
- (retired form, superseded w3d2) normalize_time_range classifier untranslated: bound_type/is_inclusive destructuring and any upper-bound read have no surface vocabulary (only StartsAtOrAfter/StartsAfter vs explicit times evidenced in registers).
- (retired form, superseded w3d2) When-arm selection over NegativeInfinity/PositiveInfinity/Finite needs branching — PAS-15(5) if/else gap.
- (retired form, superseded w3d2) resolve_lower/resolve_upper +/-1 inclusive normalization and the lower>=upper InvalidRange re-check need arithmetic — PAS-15(11) (only >= evidenced, never on two context-derived bounds).
- (retired form, superseded w3d2) Private helpers undeclarable — PAS-15(7) function/return gap; NormalizedTimeRange values cannot be constructed or returned.
- Library/module form absent — PAS-15(1); module rendered as one entry program.
- (retired form, superseded w3d2) Real claim (lane l88 r31, review r29 B3(e) via review r30 B3a): the artifact accepts every spending transaction regardless of validity range (rows accept-closed-range, accept-from-neg-inf, accept-to-pos-inf, accept-always, accept-invalid-range-value) — fail-open (PAS-19(c)) vs a hypothetical consumer validator rejecting InvalidRange — and rejects every non-spending purpose via the cast, which the library source defines no relation for. The retired "aborts for none / neither stronger nor weaker" wording was false once the cast was added.
- (retired form, superseded w3d2) Source's phase-1-duplicated well-formedness check (ak:47-49) cannot be asserted on this surface; recorded, not silenced (A2).
- aiken/interval and cardano/transaction imports untranslated as library plumbing, not policy (CU-084 precedent).

(retired form, superseded w3d2) Lane uncertainties for the reviewer: none open — the purpose pinning, the accept-all spending behavior and the untranslatable classifier are value-proven in r27-batteries/CU-089.json (5/5 shape rows accept at default and -O1, pinned pluc).
- (retired form, superseded w3d2) Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-089-validity-range-handling agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.
- (retired form, superseded w3d2) Lane l88 r31 (2026-11-25): real-claim fix (review r30 B3a) — no enum in the file; purpose-pinned accept-all spending validator stated exactly (battery rows accept-closed-range, accept-from-neg-inf, accept-to-pos-inf, accept-always, accept-invalid-range-value — all accept, agreeing with the source).

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: a LIBRARY-ONLY module (the source declares no validator or script purpose of its own): the locked four-part module form requires exactly one purpose combinator and an explicit export (KRD-03, KRD-05), so any registration would fabricate an entry the source does not have.
- Unblocks at: a queued controller decision — a sanctioned library-module form (a recognized no-endpoint module kind), not any current stage.
- Net acceptance relation: no entry is registered — the artifact deploys nothing; it accepts nothing and rejects nothing.
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - adabasic #3: function abstraction (normalize_time_range, resolve_lower, resolve_upper) untranslated — FUNCTION is an ABA-20 gap.
  - pascard #6: private helpers undeclarable — PAS-15(7) function/return gap.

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

  - adabasic — flat legs of one SPENDING validator with the delegated policy carried as owed-policy comments (ABA-20 FUNCTION row; no iteration, ABA-13; posture rungs ABA-22).
  - pascard — flat legs in the PAS-17 shell (guard comparisons; no function declarations, PAS-15(7)); the callback's per-case policy restates flat or drops disclosed (PAS-19 posture rungs).

The source module is a pure function library (the classifier and its two
resolvers); the counted cells are its inlining/undeclarability disclosures.
The unit's other cells stay out of the strict mesh with named reasons:
cabol (the CBL-25 bullet's subject is a 5-constructor sum TYPE — the
"no value-returning functions" clause rides the type subject; the blocked
form is a type, not a function), karda (resolve_lower/resolve_upper block
on branching and integer arithmetic — their own census classes), cardalog
(the no-Horn-spelling bullet's subject is the module's value-level
classification, not a function-typed form). First-order re-derivation is
already the applied shape here: the karda cell takes resolved bounds by
parameter (the CU-084 amounts precedent) and the adabasic cell re-expresses
resolve_lower's semantics via the Ctx.ValidityStart checked view.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=3/5 rejects=0/1 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-089-validity-range-handling_battery.py.
- Disclosure: Finite-lower probe faithful; -inf lower forced-tightening and [t,t] fail-open disclosed; library has no acceptance relation of its own.

## r32 (lane 94, review r31 B2)
- Class: PARTIAL, rows=6 accepts=5/5 rejects=1/1 dflt_o1_agree=True.
- Rewrite: the probe-only r31 body is replaced by four entry clauses, one per
  non-InvalidRange source arm. Finite-finite ranges read tx_validity_start/2
  (resolve_lower :62-68) and tx_validity_end/2 (resolve_upper :70-76) with the
  Upper > Lower re-check (:50), closing the r31 [t,t] fail-open over-accept.
  ToPosInf (:56-57), FromNegInf (:42-43) and Always (:41) match the raw
  interval via tx_info_range/2 with the neg_inf/pos_inf bound constructors
  (CU-208 head-match precedent). No forced deviation remains; nothing the
  source rejects is accepted.
