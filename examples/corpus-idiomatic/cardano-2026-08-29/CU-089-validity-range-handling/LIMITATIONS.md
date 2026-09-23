# LIMITATIONS — CU-089-validity-range-handling

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- Source has no validator/purpose; SPENDING CONTEXT is the artifact vehicle (ABA-20) — no purpose swapped because none exists.
- NormalizedTimeRange datatype (.ak:16-22) untranslated: in-file type declarations are an ABA-20 gap; variants named in comments only.
- Function abstraction (normalize_time_range, resolve_lower, resolve_upper) untranslated: FUNCTION is an ABA-20 gap; only resolve_lower's semantics are re-expressed, via the Ctx.ValidityStart checked view.
- Upper-bound half untranslatable: full-validity-interval access is named-but-unspelled (ABA-20) — resolve_upper, the Always/FromNegInf/ToPosInf arms, and the lower>=upper InvalidRange re-check (.ak:47-54,70-76) are not expressed.
- Fail-closed reject-all posture (ABA-22, CU-017 precedent): single REJECT; no branch points exist on this surface for per-leg messages.
- Forced fail-closed deviation: NegativeInfinity-lower ranges, valid in source (.ak:41-43), reject at the DIM because the checked view rejects infinite lower bounds (LD-A3).
- No USES/datum: source has none; a stand-in datum module was rejected as fabrication (ABA-03).
- Net acceptance relation (stated in artifact comments): accepts no spends — strictly stronger than any validator embedding the source helper, plus the NegInf-lower tightening.
- Parse route not run (forbidden for this lane): accepted-pending-route pending controller A5/A6 verification.

Lane uncertainties for the reviewer: 1) 'DIM ... AS PosixTime = Ctx.ValidityStart': the general typed-local form is LD-A3-sanctioned and PosixTime is the target-declared type of that member, but no accepted sibling uses a non-datum DIM — reviewer ruling requested. 2) Zero USES lines: ABA-01 sanctions USES* but has no accepted precedent; a CU-022-style stand-in datum schema was rejected as fabrication (ABA-03) since the source has no datum. 3) The DIM probe does not change the accept set (everything rejects); it is kept as ladder rung (a) — the one expressible range semantic — with the CU-017-posture REJECT behind it; a reviewer preferring the pure reject-all shape can drop the DIM without changing the net relation. 4) The .pascard file in the unit dir is the sibling lane's artifact — untouched.

## cabol

- NormalizedTimeRange (5-constructor sum type) undeclarable - CBL-25 no user-defined types; preserved as banner documentation only.
- Five-way bound-type classification (NegInf/PosInf/Finite) inexpressible - USAGE POSIX-TIME-RANGE is an opaque typed view; no bound-type introspection construct.
- resolve_lower (open t -> t+1) survives only implicitly inside VALIDATE TIME-RANGE's effective-lower-bound rule; unexercised - the source provides no operand and a datum deadline would strengthen the check beyond the source (CBL-26).
- resolve_upper (open t -> t-1) and the lower>=upper InvalidRange re-check need the interval's own upper bound - no construct reads it; gap.
- Semantic divergence: the locked surface rejects an infinite lower bound when the checked view is evaluated, while the source classifies (NegInf, *) ranges as meaningful (Always/FromNegInf).
- Net acceptance relation (CBL-28): the source is a total pure classification with no acceptance relation; the artifact accepts nothing (reject-all) - strictly stronger than any caller applying the source's normalization.
- Spending wrapper (TAG 1) is a disclosed CBL-29 subject choice; dropped alternative: an opaque purpose-agnostic ScriptInfo child.
- Aiken use imports and pub type declarations untranslated (A3 single-file law, CBL-24).
- REJECT BECAUSE literal is a CABOL addition (the source has no failure messages); CBL-07, CU-041 precedent.
- Parse route not run by this lane (work order forbids builds/parsers; controller verifies); locked forms expected accepted-pending-route per style-guide A6.

Lane uncertainties for the reviewer: 1) Reject-all chosen over a bare-accept wrapper: the source's normalization is effectively a no-op on phase-1-valid transactions, so a CBL-28(c) documented fail-open reading is arguable; rejected because it would manufacture success (CU-017 adabasic/karda house precedent). Reviewer to weigh. 2) TxInfo field 8 (signatories) and the SpendingScript Maybe-Datum slot are FILLER USAGE DATA here: policy-driven decoding reads only field 7, deviating from the FC01 five-artifact profile that types field 8; the placements are grammar-legal but unattested in this combination. 3) purpose token value 'none (pure library; spending wrapper disclosed)' is the first library-row purpose spelling in the campaign; controller may want a canonical form. 4) Parse/check not run (lane law; controller verifies); locked forms expected accepted-pending-route per style-guide A6. 5) Sibling language lanes share the unit directory (.abas/.karda/.pascard present); this lane wrote only the .cabol file.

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

- No script purpose in source (lib module): header records 'none'; no purpose clause written (shell 1); nothing swapped (PAS-03).
- NormalizedTimeRange payload fields (lower/upper: Int) undeclarable — PAS-15(3) variant-with-payload gap; only bare constructors carried.
- normalize_time_range classifier untranslated: bound_type/is_inclusive destructuring and any upper-bound read have no surface vocabulary (only StartsAtOrAfter/StartsAfter vs explicit times evidenced in registers).
- When-arm selection over NegativeInfinity/PositiveInfinity/Finite needs branching — PAS-15(5) if/else gap.
- resolve_lower/resolve_upper +/-1 inclusive normalization and the lower>=upper InvalidRange re-check need arithmetic — PAS-15(11) (only >= evidenced, never on two context-derived bounds).
- Private helpers undeclarable — PAS-15(7) function/return gap; NormalizedTimeRange values cannot be constructed or returned.
- Library/module form absent — PAS-15(1); module rendered as one entry program; expressible subset is datatype skeleton + program shell.
- Bare accept is documented fail-open (PAS-19(c)) vs a hypothetical consumer validator rejecting InvalidRange; net acceptance: source defines no acceptance relation — neither stronger nor weaker against the module itself, strictly weaker against such consumers (header states this).
- Source's phase-1-duplicated well-formedness check (ak:47-49) cannot be asserted on this surface; recorded, not silenced (A2).
- aiken/interval and cardano/transaction imports untranslated as library plumbing, not policy (CU-084 precedent).
- Parse gate not executed by this lane (forbidden by the ask); controller to verify parsing.

Lane uncertainties for the reviewer: 1) Header purpose token 'none (library module ...)' has no precedent spelling among accepted artifacts (CU-084's purpose-less-header alternative was a source-backed 'spending'); a senior reviewer may prefer a different canonical value. 2) The enum is declared but never dispatched on — no register precedent for a non-redeemer enum; header justifies it as the only declarable fragment of the module's public surface; a reviewer could prefer omission (file would then be FC00 renamed). 3) Parse gate NOT run (ask forbids parsers/compilers): shell 1 is route-register and expected to parse; controller verifies. 4) date used verbatim from the ask (2026-09-22) though today is 2026-09-23, matching W1 siblings. 5) lane id 'w1-cc-0089-pascard' taken verbatim from the ask despite PAS-21(2)'s unit-based preference; consistent with W1 sibling CU-021.
