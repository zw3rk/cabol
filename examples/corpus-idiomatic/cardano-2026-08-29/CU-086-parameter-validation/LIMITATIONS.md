# LIMITATIONS — CU-086-parameter-validation

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2279] at line 29 of the .abas. Needs source guard per line-1 comment.
- Diagnostic-vs-capability: the [ABAS-E2279] diagnostic is a shape/type refusal on the DIM projection line, not a capability predicate; the gap is dependent instance bytes + redeemer params from tx per the header.
- Recorded gap: the unit ships no artifact and its body is unreached below the line-29 refusal (the scalar key view spells per probe ABA-08-redeemer-key-view.abas but is unreached here), so no reject-all posture is deployed and nothing is accepted, rejected, or fail-closed by it (the source wrappers accept when the hash expects pass and the delegated validator returns true).
- blake2b_224 parameter-hash check inexpressible: no hash builtin spelling on the locked surface (crypto predicates pre-lock, ABA-20) — dropped, not approximated.
- Byte-array literals #"004c011e581c"/#"0001", bytearray.concat and builtin.integer_to_bytearray have no locked spelling (named CONSTs spell per probes ABA-16-const-int.abas, ABA-16-const-bytes.abas, but these literal/builtin forms have none; FAM-2 open, ABA-16) — apply_* constants untranslated.
- Functions and higher-order callbacks (parameter_serialiser, validator_function) inexpressible — the delegated validator logic the wrappers call is unrepresentable (named non-recursive FUNCTIONs spell per probe ABA-20-function-ok.abas, but higher-order callbacks do not).
- Generic record types ParameterizedRedeemer{,2,3}/Parameter{,2,3} and record-typed redeemer destructuring inexpressible (in-file non-generic TYPEs spell, probe ABA-20-infile-type.abas; no generics; redeemer access limited to bare SELECT CASE REDEEMER, probe ABA-08-redeemer-key-view.abas).
- Subject choice (ABA-23): rendered wrapper-side spending validator; dropped the apply_* instance-hash derivation family (row note classes it off-chain codegen) — disclosed in provenance comments.
- purpose: spending is a disclosed row-subject decision; the source itself declares no validator, and the doc's dependent minting-policy purpose is disclosed rather than used.
- No USES/DIM: source defines no datum schema (wrappers are datum-agnostic), following the CU-084 same-repo precedent.
- Parse route (dune exec adabasic -- parse) NOT run by this lane — the work order forbids running parsers; the controller verifies (accepted-pending-route per A5/A6 applies at campaign base).

Lane uncertainties for the reviewer: The source declares no validator, so the purpose token is a disclosed subject decision, not a read-off: spending mirrors the CU-084 precedent (same repo and commit) — the wrapper family runs inside the parameterized spending validator of the source doc's motivating example; the dependent minting-policy purpose is disclosed in comments, not swapped. ABA-23 sibling-language consistency could not be checked: the pascard lane's .pascard appeared in the unit directory during this ask, but reconciling across languages is the controller's role. Lane id written verbatim from the work order (w1-cc-0086-adabasic) although ABA-24 prefers wave-<unit>-adabasic. Parse route not run: the work order forbids running parsers; the controller verifies. All forms used are fixture/authority-sanctioned.

## cabol

- Subject selection (CBL-29): source is a library with no validator entry; artifact renders the wrapper gate (single-parameter, with-redeemer) as the spending entry; disclosed in banner
- wrapper_2 / wrapper_3 not rendered: same hash gate repeated for parameters 1-2
- wrapper_no_redeemer / _2 / _3 not rendered: same gate minus the inner redeemer field
- apply_param / apply_prehashed_param / _2 / _3 not rendered: byte-concat computation is expressible (APPEND-BYTES/BLAKE2B builtins) but has no policy consumer without output introspection (CBL-25); disclosed in banner
- Off-chain prefix generation (doc lines 29-32, dummy-data instances) not translated, per W1 row
- parameter_serialiser (caller-supplied fn) instantiated as SERIALISE-DATA (CBOR of parameter Data) — disclosed instantiation choice
- hashed_parameter has no validator-parameter construct; datum relocation rejected (would change policy) so CBL-30(3) placeholder WS-PARAM-HASH PIC X(28) VALUE SPACES used; artifact rejects all until deployment substitution — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — exactly the policy-change-refusal case (datum relocation was rejected as policy-changing); PARAM-HASH as a declared leading Data binder with the parameter hash applied from the sidecar; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- validator_function delegation inexpressible (no user-defined functions, CBL-25); net acceptance relation: neither weaker nor stronger vs the library row, weaker vs any concrete deployment instantiation (banner, CBL-28)
- WS-PARAM-CBOR carrier fixed at 30 bytes = CBOR of the doc's 28-byte wallet parameter; other parameter lengths need a wider carrier (no variable-length PIC)
- blake2b_224 spelled CALL "blake2b_224": outside GRAMMAR §6 catalogue; registry spelling attested only by repo test fixture

Lane uncertainties for the reviewer: 1) BLAKE2B-224 is outside the GRAMMAR §6 FUNCTION catalogue (lists BLAKE2B-256); I used the CALL-string registry spelling (src/cps/transform.ml:3518) attested by test/contracts/crypto_call_test.cabol:42 — flag to review like CU-005's nullary CONSTR. 2) The MOVE FUNCTION SERIALISE-DATA chain is grammar-catalogued but exercised by repo fixtures (bank_11:129), not the FC set/LOCK. 3) Two-name WHEN CONSTR bind over all-opaque targets: implemented (src/cps/transform.ml:3927-3936 raw-Data path); the PIC/USAGE-DATA target mix is CU-019-attested, the all-opaque pair is not itself in an accepted artifact. 4) Compiler interlock: I ran no parser/build — controller verifies; locked forms are expected to fail the pre-lock route (A6). 5) The 30-byte CBOR carrier assumes a 28-byte bytestring parameter.

## cardalog

- blake2b_224 hash-equality gate (source lines 186, 206-207, 231-233, 251, 270-271, 294-295) has no attested cardalog relation; sha256_eq/2 is pre-lock, sha256, and would be an algorithm swap — not taken (CLG-15)
- Redeemer payload binding ParameterizedRedeemer{param, redeemer} (source lines 171-174, 185) has no attested head pattern; _Redeemer is a named ignore (CLG-15, CLG-09)
- Higher-order validator_function callback (source lines 183, 187, 202, 209, 227, 235, 248, 252, ...) has no Horn spelling; call/1 excluded (CLG-15)
- parameter_serialiser callback(s) (source lines 181, 199-200, 223-225, 246, 262-263, 286-287) have no cardalog mapping — no serialization surface (CLG-15)
- Entire apply_* family unrendered (source lines 38-168: constants param_header_28_bytes/postfix, bytearray.concat, integer_to_bytearray, blake2b_224 instance-hash construction) — no bytearray surface and no minting_script head constructor, mirroring the CU-005/CU-084 recorded disposition (CLG-15)
- Net acceptance relation (CLG-17): the exported entry accepts every well-formed spending-purpose context — strictly WEAKER than the source wrapper gate, which additionally required resolved-parameter hash equality and the callback verdict; the apply half is not rendered at all
- Source parameters hashed_parameter, parameter_serialiser, validator_function, and the apply_* version byte have no expressible call site; none relocated to a datum, no hex constant fabricated (CLG-19.3, CLG-10)
- Arity narrowing: multi-argument source functions map onto the single ground context argument of export_validator/1 — nominal, not semantic (LD-D1)
- No datum module imported and _Datum left polymorphic at the option position (library is datum-agnostic; CU-084 precedent)
- Locked-form artifact is accepted-pending-route per A6: the cardalog check route was not run (lanes forbidden from running parsers/compilers this ask); HARNESS.md baseline 2026-09-22 shows locked forms rejected at the campaign base commit — controller verification pending

Lane uncertainties for the reviewer: Purpose token: the source defines no validator, hence no script purpose of its own; I followed the accepted sibling CU-084 (same repo, same commit, same library shape) in writing minting+spending for the coupled pattern (dependent minting script, parameterized spending script, source lines 4-6) and exporting the wrapper (spending-side) half. If the controller prefers purpose: spending (exported entry only), it is a one-token header change. Lane token: the ask pins w1-cc-0086-cardalog verbatim and I used it; CLG-19.2 prescribes unit-based wave-<unit-slug>-cardalog ids — flagged for reconciliation with the controller's coverage records. The cardalog check route was NOT run (forbidden by the ask); accepted-pending-route per A6 rests on the HARNESS.md 2026-09-22 baseline, and controller verification is pending.

## karda

- No entry exported: source declares no validator entry or datum; registering spendingValidator would fabricate both (CU-084/CU-201 karda posture, KRD-17).
- Wrapper hash-equality expect leg inexpressible: no blake2b_224, expect-failure, or and{} on the locked surface; kept as contract, not code, with no weaker surrogate.
- Generic record types (ParameterizedRedeemer<p,r>, Parameter<p>, kin) undeclarable — constrType is datum-module-only; no generics.
- First-class function parameters (serialisers, validator_function callback) are not in the locked contract.
- Apply family: integer_to_bytearray/bytearray.concat/blake2b_224 absent; ByteArray constant-literal spelling is an open locked-surface decision (authority lines 189, 191-193; KRD-12/KRD-15(1)). — R4BS sharpening (2026-10-13, lane R4BS): the byte views landed on the locked route (bytes[`concat(x;y)] / bytes[`slice(x;from;to)] / bytes[`len(x)] / bytes[`at(x;i)] / bytes[`int(x)] big-endian decode, over declared bytes-shaped datum fields — KRD-34 proposal); bytearray.concat landed; integer_to_bytearray (the encode direction) has still no spelling and blake2b_224 stays the crypto class; the library-row posture (no entry to register) is unchanged. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Apply family also dropped as off-chain dummy-instance codegen per the W1 selection row note (subject choice disclosed; consistent with the unit's AdaBasic lane — the PasCard lane instead rendered a fail-open accept shell).
- Comment-only artifact: no expressible policy leg exists (unlike CU-084's validateMintMinimal); net acceptance relation vs source is neither-weaker-nor-stronger (no entry to compare).
- Route check not run — work order forbids parsers/compilers; A6 accepted-pending-route verification belongs to the controller.

Lane uncertainties for the reviewer: Byte layout (version byte before prefix) grounded in corpus cross-checks (linked-list/advanced.ak:182,310,422 show x |> bytearray.concat(y) = x++y) and agrees with both sibling artifacts; low risk. purpose token: the source declares no script purpose; 'spending' follows the CU-084 karda precedent and both sibling lanes, so the unit reconciles. Lane id 'w1-cc-0086-karda' used verbatim from the work order, though KRD-19(2) prescribes wave-<unit-slug>-karda — flagging in case the controller normalizes. Syntax route NOT run: the work order forbids running parsers/compilers; locked-form verification is the controller's A6 accepted-pending-route re-check at the integration gate. Reviewer left 'queued' per KRD-19(1).

## karda — Lane 90 r18 rewrite (2026-11-22, lane l90-r18-cu-086-karda)

- Locked rewrite landed: the wrapper family's on-chain leg as code on the anyValidator host with the Spending purpose cast (no datum declared: the library is generic over user datums). The checker stops at the hash primitive: `karda check` exits 1 with the located `KARD-E2905 line 110 ... unknown function `blake2b_224`` (the recorded-gap note's crypto class in located form; redeemer destructuring and the Spending cast check clean). The recorded gap stays a gap; nothing is fabricated (a hash-less callback skeleton would accept any redeemer).
- Behind the refusal: hash equality under expect-failure, generic record types, function-valued parameters (serialisers, validator callback) and the and{} conjunction -- all unsanctioned. The apply family stays contract prose (off-chain codegen; the encode direction integer_to_bytearray and byte literals have no spelling).
- Net acceptance: the checker refuses the module, so the artifact admits nothing on-chain; the source defines no endpoint of its own.

## pascard
- Lane l88 r27 (batch C5, verified centrally):
- RECORDED GAP (lane 88 r27, C5): the unit ships no artifact. The r22
  bare-accept shell was fail-OPEN at consumer level: it accepted spends
  carrying a mismatched parameter and spends with an undecodable redeemer,
  both rejected by a consumer built on wrapper (parameter-validation.ak:186
  and the typed parameter decode) — value-proven by r27 battery
  CU-086.prefail (reject rows mismatch at -O1: retired form accepted, consumer
  rejects).
- Every leg is inexpressible [CAP:HASH-BLAKE] [CAP:CONCAT]: the wrapper needs blake2b_224 (PAS-13 names
  blake2b a gap; only Context.Redeemer.Sha256 is evidenced), ByteArray
  concat and integer_to_bytearray with no byte-builtins (PAS-15(11)), and
  higher-order serializer/validator callbacks with generic type parameters
  (PAS-15(7), PAS-04); the generic ParameterizedRedeemer/Parameter records
  are not declarable (PAS-04). The apply family (:73-177) is off-chain
  codegen and is not translated.
- Honest guard: require(ParamBlake2bMatches(ctx.TxInfo, ctx.Redeemer))
  spells the wrapper's gate — expect blake2b_224(parameter_serialiser
  (param)) == hashed_parameter (parameter-validation.ak:179-194).
  ParamBlake2bMatches has no surface predicate, so check/compile refuse
  located [PASC-EP-E008] naming it (the redeemer stands in as the shape
  placeholder for the generic parameter; no hash is fabricated, A7).
- Net acceptance relation vs the source module: neither stronger nor weaker
  (the module defines no acceptance relation of its own); strictly weaker
  against any consumer spending validator built on these helpers. The
  recorded cost is the authorization-hygiene check's liveness. Review sets
  the posture (PAS-19).

- Whole policy off-surface: source is a lib/ module, not a validator; artifact is the PAS-17 shell-4 spending shell with bare accept — documented fail-open (PAS-19(c)); net relation: strictly weaker, accepts a strict superset of the source wrapper policy.
- apply_param/_prehashed_param/_2/_3 (:73-168) untranslated: function declarations (PAS-15(7)), ByteArray concat and integer_to_bytearray (no byte-builtin evidence; PAS-15(11)), and blake2b_224 (PAS-13) have no locked-surface form. [CAP:CONCAT] [CAP:HASH-BLAKE]
- ByteArray consts param_header_28_bytes (004c011e581c, :38) and postfix (0001, :40) preserved in header prose only — ByteArray literals stay off-surface.
- wrapper/_2/_3 and wrapper_no_redeemer/_2/_3 (:179-299) untranslated: blake2b_224 commitment (PAS-13), higher-order parameter_serialiser/validator_function callbacks and generic type parameters (PAS-15(7), PAS-04); a Context.Redeemer.Sha256 stand-in was rejected as a commitment-scheme substitution, not a faithful spelling.
- Generic records ParameterizedRedeemer{,2,3} / Parameter{,2,3} (:171-174, :190-194, :212-217, :239-241, :255-258, :276-280) not declared: generics unexpressible (PAS-04) and concrete field types would be fabricated.
- validator_function delegated policy (:187, :209, :235, :252, :273, :298) is absent from the source file; not fabricated (A7).
- Dependent minting-script half of the pattern (source doc :4-6) not translated; subject choice = spending-wrapper half, disclosed in header per PAS-20.
- Off-chain dummy-instance prefix codegen use of apply_* (source doc :29-32) not translated, per W1-selection.md:61 row note "off-chain codegen not translated".
- Parse gate not run by this lane (ask forbids parsers/builds/compilers); body is route-register shell 4 (CU-084 DO) and expected to parse — controller verifies (A5/A6).

Lane uncertainties for the reviewer: Purpose: the lib module declares no validator, so "the source's actual script purpose" has no literal answer; spending follows the wrapper family's documented use and the CU-084 twin precedent; a minting reading (dependent script, :4-6) is defensible — sibling-language lanes may disagree; controller reconciles. Parse gate NOT run: the ask forbids parsers/builds/compilers; the body uses only PAS-17 shell-4 route forms, diff-verified byte-identical to accepted CU-084 (:48-54) modulo program name, so it is expected to parse — controller verifies per A5/A6. Whole policy inexpressible, so per PAS-19 review sets the posture; the recorded net relation is fail-open (see limitations). Reviewer stays queued; no self-acceptance.

- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-086-parameter-validation agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - cabol #6,#8: parameter_serialiser (caller-supplied fn) instantiated; validator_function delegation inexpressible (CBL-25).
  - pascard #2,#4,#6: apply_param family untranslated (PAS-15(7)); higher-order parameter_serialiser/validator_function callbacks; validator_function delegated policy absent from the source file.
  - adabasic #4: functions and higher-order callbacks inexpressible (ABA-20).
  - karda #4: first-class function parameters not in the locked contract.
  - cardalog #3,#4,#7: validator_function / parameter_serialiser: no Horn spelling, no mapping, no expressible call site (CLG-15).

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

The dossier's densest (b) unit (10 bullets at its mesh): the wrapper/parameter pattern delegates both serialization and the verdict to caller-supplied functions. cabol #4 (apply_param family not rendered; named blocker is output introspection, not the function form) sits on the mesh edge and is excluded from the strict count.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=6 accepts=0/0 rejects=1/6 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-086-parameter-validation_battery.py.
- Disclosure: Source is a design-pattern library with no validator; accept-all spending wrapper discloses 5 rows, 1 wrong-purpose row matched.

## r32 (lane 94, review r31 B2)
- Class: PARTIAL, rows=6 accepts=0/0 rejects=6/6 dflt_o1_agree=True.
- Rewrite: the accept-all spending shell is dropped (no wrapper/1 clause, CLG-17(b) reject-all) — every body construct of the apply_* and wrapper* families is inexpressible (blake2b_224 hashing, bytearray construction, higher-order parameter_serialiser/validator_function callbacks, unattested redeemer-record head patterns), and the r31 subset clause accepted 5 rows the library defines no verdict for. The source accepts nothing on any purpose; the clauseless entry rejects every context, so the artifact matches exactly and no honored accept exists by source semantics.
