# LIMITATIONS — CU-208-helios-time-lock

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## adabasic

- RECORDED GAP (lane 99 r29 B3): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at CU-208-helios-time-lock.abas:43:5 ("initialized DIM has no checked lowering for this shape").
- Datum wire-shape root cause (value-checked, bidirectional): the source's struct Datum (lockUntil, owner, beneficiary — validator.hl:3-7) decodes on-chain as a List [lockUntil, owner, beneficiary] — Helios reads struct fields with unListData plus the tuple_field_i head/tail getters (pinned @hyperionbt/helios 0.10.6 per package-lock.json; __helios__common__tuple_field_i = headList(unListData(self))). A Constr datum fails the source's unListData (the source rejects every Constr datum); the locked surface decodes only tag-0 Constr records through USES modules (the own-datum decode has no List spelling beyond tag-0 Constr decodes per ABA-03-zero-field-datum.abas; a non-zero tag is ABAS-E2289), so the List shape is inexpressible here. The unit's DIM names the three List positions in source order as a source-declared record and is refused; the attempted module (USES TimeLockDatumV1, kept for the datum census) is not re-added as a DIM because that decodes Constr 0 datums the source rejects and rejects every List datum the source accepts (r27 B3). No net acceptance relation is claimed — no artifact ships.
- The r27/r28 PARTIAL record is superseded: its 11-row battery exercised the translation's Constr shape only (never a List datum), its "members are exactly the source fields" confused field names with wire shape, and its "never accepts a tx the source rejects" is false (the Constr DIM accepted Constr datums the source rejects). The battery file is removed; this row carries no battery.
- traceIfFalse helper (validator.hl:9-16) would inline into REQUIREs directly or as a named FUNCTION (CU-112 precedent): trace/print emission is unmanifested, so the source's four trace strings are dropped - failure diagnostics differ, acceptance unchanged. Unreached (the DIM refuses first).
- Time fence (validator.hl:19-28) would spell strict (Ctx.ValidityStart > ClaimDatum.LockUntil), pinned to Helios 0.10.6 __helios__timerange__is_after (src/ir-defs.js:3103): same helper-driven strict mapping as ABA-21's vodka rule. Unreached (the DIM refuses first).
- Top-level consts TIME_LOCK/OWNER/BENEFICIARY/DATUM (validator.hl:31-41) not translated: off-chain datum parameters (validator.js:30-32 changeParam), no sanctioned CONST/literal spelling (FAM-2 open, ABA-16/ABA-20); instance configuration lives in the output datum.

Lane uncertainties for the reviewer: License: corpus row and work order say unknown; I observed repo package.json:16 "license": "ISC" (the npm manifest, not validator.hl) - controller may wish to recheck the row's license ruling. Helios is_after semantics were read from tag v0.10.6 of HeliosLang/compiler (the package-lock resolved version), never executed. Lane id taken verbatim from the work order (w1-cc-0208-adabasic), superseding ABA-24(2)'s wave- shape for this wave.

## cabol

- traceIfFalse print() diagnostics have no attested cabol construct; both Helios trace labels preserved as banner/step comments — diagnostic-only, no acceptance effect in the source either (Plutus traces do not gate acceptance)
- Helios TimeRange.is_after was not yet in CBL-27's pinned-helper register; mapped from the Helios IR to the effective-lower-bound-strict reading (package-lock.json:15-18 pins 0.10.6; banner cites 0.10.15; is_after byte-identical across both tags per the w1-r1 reviewer's diff); spelled as the FC05 time-branch idiom — CALL "tx-valid-from" + IS GREATER THAN — because the time relational is statement-only (grammar §5; w1-r1 F-1); register update left to controller
- No SCRIPT-PURPOSE. sentence (CBL-04 locked-surface exception: TAG 1 SPENDING-INFO + banner purpose token carry it)
- Net acceptance relation (CBL-28): neither weaker nor stronger than the source on every finite validity lower bound, closed or open, at every boundary tick (source is_after and the cabol fence both reduce to effective-lower-bound > lockUntil). On transactions with an infinite or malformed lower bound the translation is strictly stronger: the locked surface rejects (Phase 8 FC01 rule; tx-valid-from errors at runtime on NegInf/PosInf, src/cps/transform.ml:2690-2703), while the source routes is_after to false (owner branch) and accepts an owner-signed spend. Same datum requirement (NOT OMITTED), same signer membership checks, redeemer ignored on both sides
- CALL "tx-valid-from" against the locked tagged LINKAGE is surface-sanctioned (LD-C4/CBL-25/FC05:70) but not yet route-exercised: the locked route is unimplemented at the base commit, so the revised fence spelling has never been parsed or compiled by any route
- Header license token written 'unknown' per ask contract despite package.json declaring ISC (reported, not overridden)
- No capability gaps: every source policy leg is expressible on the locked surface (CBL-26: none); the two-arm fence branch is spelled via the FC05 CALL + arithmetic-condition idiom per w1-r1 F-1 Route A

Lane uncertainties for the reviewer: License: ask pinned 'unknown' but the repo's package.json:11 declares "license": "ISC" — header follows the ask; controller owns the license ledger and may promote ISC. Lane id: ask pinned w1-cc-0208-cabol (matches sibling CU-207's w1-cc-0207-cabol) though CBL-30(2) names unit-based ids — followed the ask. I pinned Helios is_after semantics from source evidence but could not add it to the CBL-27 register (one-artifact lane); the controller may want it recorded. Parse/build NOT run (ask forbids; controller verifies) — locked forms are expected to be rejected by today's pre-lock route per the style guide A6 caveat. Helios ^0.10 resolution resolved benign at w1-r1 review (OB-4): package-lock.json:15-18 pins 0.10.6 and the reviewer diffed v0.10.6 vs v0.10.15 ir-defs.js — is_after byte-identical. Post-revise parse note (controller, round 2): the w1-r1 recorded rejection cell :68:36 (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`, `Unknown keyword '0'`) moves to :85:36 after the banner expansion and the WORKING-STORAGE insertion (construct text unchanged, so column 36 stands); whether the pre-lock route instead rejects an earlier revised line (e.g. the new WORKING-STORAGE PIC/VALUE data description) was not testable in this lane (parser runs forbidden) — the round-2 parse re-record governs.

## cardalog

- traceIfFalse (validator.hl:9-16) elided: prints a message and returns its test unchanged — pure instrumentation; the locked surface has no trace construct; acceptance relation unchanged.
- Infinite/malformed validity lower bound: the source routes to an arm (NegInf -> owner arm, Helios ir-defs.js:3109-3111; PosInf -> beneficiary arm) while cardalog tx_validity_start/2 fails the checked view (Phase 8 FC01 profile), so both clauses reject. Net acceptance relation: neither weaker nor stronger than the source on all finite validity lower bounds (both arms exact at the boundary tick, closed and open); strictly stronger (rejects) only on infinite-lower-bound transactions.
- Trailing consts TIME_LOCK/OWNER/BENEFICIARY/DATUM (validator.hl:31-41) are deployment template placeholders substituted by validator.js changeParam (validator.js:29-32), not on-chain policy — untranslated and no hex literals fabricated for them (CLG-10, CLG-19.3).
- Datum schema module time_lock_datum_v1 is named per the <contract>_datum_v1 convention but is not a resolvable product at the base commit; the whole artifact is accepted-pending-route (A6, CLG-15; HARNESS.md baseline: today's checker rejects locked forms). No compile/check was run, per lane law.
- Source's else-arm negation is expressed positively as the exact integer complement (LockUntil >= From) rather than \+ — no negation construct used (CLG-15); behavior identical on integers.

Lane uncertainties for the reviewer: License: the ask fixes 'unknown'; the repo has no LICENSE file (.corpus-provenance.json:9 license_files: []) but package.json:11 declares "ISC" — controller may wish to reconcile the registry. Lane id: the ask's exact value w1-cc-0208-cardalog is used in the header; CLG-19.2's unit-based convention would spell wave-cu-208-helios-time-lock-cardalog — work order wins. is_after grounding used the HeliosLang/compiler v0.10.6 tag fetched this session, matching the repo's own package-lock.json:23 pin; the corpus checkout contains no Helios compiler source. No parser/checker/build was run (lane law; controller verifies) — all artifact checks were static, plus the sha256 verification.

## karda

- Branch gap: the source's if/else two-arm policy (beneficiary after lock / owner before lock) is inexpressible -- locked surface has no branching, dyadic or, or negation (KRD-07, KRD-15; CU-041 disjunction precedent); only the beneficiary arm is translated.
- Owner arm dropped fail-closed (KRD-17(a)): owner-signed spends before lockUntil reject; net acceptance relation of the pre-gap form vs source: strictly stronger -- the pre-gap form admitted exactly the source's beneficiary arm and rejected every owner-reclaim spend the source accepts (superseded: the shipped unit refuses; see ## karda-r36 battery).
- Time guard message 'too early' is the fixture-attested stand-in; the source's time fence itself carries no trace message (only the two arm messages exist in validator.hl).
- traceIfFalse helper not ported as a function -- mapped to the combinator's require primitive (one scalar Boolean, aborts on false, keeps message, LD-K3).
- Template consts TIME_LOCK/OWNER/BENEFICIARY (validator.hl:31-41) untranslated: off-chain build-time placeholders injected by validator.js changeParam; no on-chain counterpart and no sanctioned identity-literal spelling exists (KRD-12). — R4-P2 sharpening (2026-10-13, lane R4P2K): the compile-time parameter channel now exists (KRD-29, R4-P1: a `params:` declaration valued from the deployment sidecar; the applied instance is the only deployable artifact; SUB-PARAM-1); this bullet's identity-valued members remain unsanctioned in source AND sidecar (KRD-12; SUB-PARAM-1; FAM-2 unchanged), its non-integer Data members await a parameter-consuming form (the channel reads integer bounds through unIData), and any integer-valued member is now declarable. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- Datum module name TimeLockDatumV1/TimeLockDatum is synthesized (source struct is Datum inside script time_lock) and resolved from the installed module set per CU-207/CU-017 precedent; no module file exists in this repo.
- Syntax route check NOT run: lane law forbids parsers/compilers, and the karda route at this base commit rejects the locked surface (style guide verification note) -- artifact is accepted-pending-route; controller verifies at the integration gate.

Lane uncertainties for the reviewer: License: corpus row and ask say unknown; the repo's package.json declares ISC for the npm wrapper only -- header records unknown per the row. Helios semantics pinned to the exact library version the repo locks (@hyperionbt/helios 0.10.6, package-lock.json:17), read from GitHub tag v0.10.6 (src/ir-defs.js:3103-3130), not the npm tarball. TimeLockDatumV1 resolution follows the accepted CU-207/CU-017 convention (module referenced, no file in-repo, like the fixture's VestingDatumV1); the product datum library's exact module set is controller-owned. Keeping the beneficiary arm follows CU-041, the closest sibling with the same owner/beneficiary shape; the example/ driver scripts pin no boundary tick, so the helper source is the tick grounding.

## pascard

- Lane l88 r28 (RECORDED GAP, supersedes the r27 PARTIAL classification in the ledger): the unit refuses at check time (located [PASC-EP-E008] at the owner arm's honest StartsBefore guard, 109:11) and ships no artifact. Wire shape is dispositive: Helios encodes a multi-field struct Datum as a bare List, while the surface's datum cast decodes Constr 0 only and has no list spelling — the retired r27 artifact accepted Constr-0 datums the source rejects and rejected every source-shaped List datum (r28 wire probes corpus-idiomatic/cardano-2026-08-29/r28-batteries/cu208_wire.r28.log, default and -O1). The owner arm's not-after time condition has no before-form spelling (PAS-15(11)), so the spelled guard trips the refusal. Net relation is liveness-only. Correction: the r27 header/LIMITATIONS "no conditional branch (PAS-15(5))" sentence was wrong — the surface if/else compiles the branch structure (r28 probe); it cannot save the unit because the wire shape stays wrong either way.
- Owner-before-lock arm dropped fail-closed (retired r27 form): source accepts (NOT is_after(lockUntil) AND signed-by-owner); no negation/disjunction (PAS-15(11)); net acceptance relation of that form strictly stronger than source on Constr-0-decoded inputs but wire-wrong overall (PAS-19 sentence in the header history).
- Helios time_range.is_after mapped to Context.Validity.StartsAfter (strict), per pinned HeliosLang __helios__timerange__is_after (compiler/35440c890c12/src/codegen/makeRawFuncs.js:10813-10842); not StartsAtOrAfter.
- Datum field lockUntil: Time → Integer by the stale convention (PAS-15(10); the retired wording denied a PosixTime nominal type (retired form, superseded r32)); PosixTime is in the locked vocabulary; the dispositive blocker is the List wire shape (r28 paragraph above).
- PubKeyHash → PaymentKeyHash (the only evidenced key-hash field type on this surface).
- traceIfFalse helper and both trace messages dropped: no function declarations (PAS-15(7)), no trace/I/O on this surface; failed requires abort silently.
- Trailing TIME_LOCK/OWNER/BENEFICIARY consts and DATUM placeholder instantiation dropped as off-chain application scaffolding (validator.js changeParam placeholders with empty key hashes), not on-chain policy; no key values fabricated (PAS-21(3)).
- No redeemer dispatched: source main(datum, ctx) takes no redeemer parameter; left unconstrained rather than inventing a redeemer clause.
- Parse gate not executed by this lane (interlock: controller owns verification) — artifact is route-register shell 2, expected to parse per the style guide's parse-gate note.

- Datum decoding (lane 88 r28 correction, replacing the rec3 paragraph that described only the retired form): the source wire shape is a bare List `[lockUntil, owner, beneficiary]` (Helios multi-field struct encoding), NOT Constr 0. The surface's datum cast decodes Constr 0 only and has no list spelling, so no declared record can bind the source shape: a decoding artifact accepts Constr-0 datums the source rejects (wrong accept) and rejects every source-shaped List datum (wrong reject), value-proven in corpus-idiomatic/cardano-2026-08-29/r28-batteries/cu208_wire.r28.log at default and -O1. The unit therefore ships no artifact. The retired form's "accepts any ledger datum of exactly that width and tag" sentence is superseded (it described Constr-0 decoding, not the source shape).

Lane uncertainties for the reviewer: Parse gate NOT run by this lane (ask forbids parsers/builds; controller verifies): shell 2 is a route-register shell the style guide's parse-gate note expects to parse — reported as not run, not passed. The is_after→StartsAfter mapping was verified against the pinned HeliosLang implementation for both closed and open lower-bound representations; with a wallet-emitted closed invalidBefore, at exactly lockUntil the source demands the owner signature, which this artifact rejects (fail-closed direction; final posture is review's call per PAS-19). CU-041 (r1 ACCEPT) was read as the nearest precedent for arm-dropping in a one-artifact lane; only its .pascard was read, and its records were not modified. Boundary claims about ledger interval closedness use the inclusive-invalidBefore convention; the mapping is strict under both representations.

- Lane l88 r2 item-4 port: artifact rewritten from the older route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts, constr dispatch in source arm order). Preserved checks: SignedBy(beneficiary), StartsAfter(lockUntil). Verdict battery pairs-3.json CU-208 agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.

## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - adabasic #2: traceIfFalse helper inlined into REQUIREs — FUNCTION has no locked spelling (ABA-20).
  - pascard #5: traceIfFalse helper dropped — no function declarations (PAS-15(7)).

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

Single-bullet unit: a source-defined helper function re-derived by inlining (the adabasic cell's applied instance of this posture).

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## r31 (lane 94 r31, B6)
- Class: FAITHFUL (was RECORDED-GAP E3102), rows=10 accepts=5/5 rejects=5/5 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-208-helios-time-lock_battery.py (10 rows read directly off validator.hl).
- Change: sibling time_lock_datum_v1 installed next to the unit (E3102 retired); the pre-existing two-clause unit compiles unchanged, plus a -inf-lower owner clause (lower_is_neginf head match) rendering the NegInf -> false arm.
- Note: +inf lower bound would take the source's beneficiary leg but no reachable transaction carries one (never satisfiable); unrendered, recorded in the unit header.

## r32 (lane 94, review r31 B1)
- Class: RECORDED-GAP (r31 FAITHFUL withdrawn), rows=0, refusal CLOG-E3102 at
  CU-208-helios-time-lock.clog:80:1-80:39 (route compile; check passes, compile
  refuses default and -O1).
- Cause: the original Datum is a Helios 0.10.6 multi-field struct, lowered by the
  pinned compiler to List [I lockUntil, B owner, B beneficiary] (validator.hl:3-7;
  @hyperionbt/helios 0.10.6; Helios changelog 2022/11/25), not Constr. The r31
  Constr-0 schema and its 10/10 rows ran on the wrong wire shape.
- The locked surface has no positional list-datum destructure, so the list-datum
  schema module time_lock_list_datum_v1 is unwritten; no artifact ships and
  nothing here accepts what the original rejects. Battery retired.
## r34 battery record (lane 90 r31 batch-06)
- Value battery CU-208-helios-time-lock.json (4 rows, source-shaped ScriptContext data, 2 source-accept + 2 source-reject rows) ends
  CLAIM-VERIFIED at compile default and -O1: every row matches at both levels.
- Net relation vs the source: strictly stronger - beneficiary after-lock spends here match the source; the owner before-lock arm the source accepts is refused here.
- Prover log: r34-batteries/CU-208-helios-time-lock.log
## karda-r36 battery (CU-208-helios-time-lock)
- Lane 90 r36 converts the unit to RECORDED-GAP: the r34 PARTIAL claim rested on Constr artifact-shaped datums, but the source wire shape is the Helios List [lockUntil, owner, beneficiary] (validator.hl:3-7; 0.10.6 struct rule), and Constr datums are source-rejected (unListData error at validator.hl:20). A constrType record always decodes Constr tag 0 (KRD-14); no locked view reads a List datum past its head (`first`/`count` exist; no tail/index prim, `field` is Constr-only), so the owner/beneficiary positions are unreachable.
- Prefail proof: r36-batteries/CU-208-helios-time-lock.prefail.{karda,json} — 4 non-original-shaped Constr-datum rows (source rejects at validator.hl:20, pre-gap form wrong-admitted) from the reviewer group-C value battery (CONSTR/* WRONG-ACCEPT rows), re-verified this session with the pinned karda exe and pluc. Expect CLAIM-NOT-VERIFIED.
- The shipped unit refuses: `karda check` / `karda compile` (default and -O1) exit 1 with the located KARD-E2905 (`ListDatumTimeLockHolds`) diagnostic; no artifact ships. Pre-gap karda-section arm claims describe the pre-gap form only and are superseded by this record.
