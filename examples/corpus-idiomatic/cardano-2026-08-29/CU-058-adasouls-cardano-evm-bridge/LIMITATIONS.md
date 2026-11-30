# LIMITATIONS — CU-058-adasouls-cardano-evm-bridge

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- No expressibility gap: all policy legs (Option datum, redeemer field bind, 28-byte hash equality, signatories membership) are expressible on the locked surface; nothing dropped.
- must_be_signed_by helper inlined as one VALIDATE SIGNATURE (no parameterized subroutines exist, CBL-25); helper is single-use, semantics preserved.
- Source else(_) fail arm spelled as the tagged-LINKAGE boundary reject (SPENDING-INFO TAG 1), the established locked-surface mapping (CU-005/CU-021).
- Non-Constr-0 redeemers reject via WHEN OTHER, mirroring the Aiken let-destructure failure; same accept/reject set.
- Source's unused _utxo: OutputReference is declared (SPENDING-REF) but unused, exactly as in the source.
- Parser/build not run (lane prohibition); controller owns parse verification and the acceptance-pending-route marking.

Lane uncertainties for the reviewer: License recorded exactly `unknown` per the ask; the repo's .corpus-provenance.json shows `license_files: []` (empty record), consistent. This row is a user-ruling W7 makeup promotion (2026-09-30 license rulings) — disclosed as required. Reviewer token written `queued (a senior review is pending; you never self-accept)` verbatim; no senior review has run yet, and I never self-accept. VALIDATE SIGNATURE OF is taken as the locked surface's canonical spelling of extra_signatories membership (CBL-17; LOCK/CU-021 precedent), no semantic-equivalence proof run (out of lane scope). Parser not run — prohibited for this lane; conformance verified textually against LOCK/CU-021 conventions; the route verdict is the controller's (A6: locked forms are expected to be rejected by the pre-lock route). Conjunction rendered hash-equality-first per the source's returned expression order; AND is commutative, acceptance set unchanged.

## pascard

- Lane l88 r32 (FAITHFUL, ADDENDUM 16, review r31 B1): the equality leg is expressible — `constr 0 (provided: Bytes)` binds the redeemer payload and `require(provided = D.owner)` checks it against the datum owner (byte-string '=' ships, CU-022 precedent). Battery r32-batteries/CU-058.json value-proves 11/11 original-shaped rows (2 accepts + 9 rejects) at default and -O1 with the pinned pluc; no dropped or narrowed leg.
- Lane l88 r27 (batch C4, verified centrally):
- (retired verdict, superseded r32) RECORDED GAP: this unit ships no artifact. The arm pairs a satisfiable owner signature with an unsatisfiable zero-key signature: the unit rejects every source-shaped input (CU-058.prefail.json logs the accept-mismatch). The provided_owner_hash == owner equality over the redeemer payload is inexpressible (PAS-13).
- Honest guard: require(BridgeRedeemerOwnerBinding(ctx.TxInfo)), naming the redeemer-carried owner-hash equality (bridge.ak spend). Expressible prefix kept: SignedBy(D.owner).
- (retired verdict, superseded r32) Measured refusal: proposed-CU-058.pascard, `pascard parse` exits 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] unknown-predicate diagnostic at 89:11; no artifact is written. See CU-058.verification.md for commands, exits and the runner logs.
- (retired batteries, superseded r32) Batteries: CU-058.json (refusal, CLAIM-VERIFIED RECORDED-GAP) + CU-058.prefail.json (conversion evidence: runner reports CLAIM-NOT-VERIFIED on the listed mismatches). The live battery r32-batteries/CU-058.json value-proves 11/11 rows.

- (retired premise, superseded r32) Redeemer-equality leg (provided_owner_hash == owner, bridge.ak:20) was claimed inexpressible (PAS-33 DON'T, PAS-13, PAS-15(11)) and the arm failed closed on the zero-key idiom. The premise was false: '=' between two byte-string reads ships, and the shipped form checks the leg exactly (cosigned-mismatch rejects value-proven). The round-5 co-sign rendering note stays history: requiring both keys to sign is not owner equality.
- Option<BridgeDatum> datum (expect Some, bridge.ak:13) has no Option form on this surface (PAS-15(8)); the BridgeDatum record is the carrier and the implicit Datum binding rejects a missing/malformed spending datum — same fail posture, not a relaxation.
- must_be_signed_by helper over transaction extra_signatories (bridge.ak:28-30) inlined into Context.Tx.SignedBy(Datum.owner) — no function declarations on this surface (PAS-15(7)); extra_signatories membership semantics preserved.
- Aiken VerificationKeyHash spelled PaymentKeyHash — the only evidenced key-hash type on this surface (CU-112 precedent); both are 28-byte verification-key hashes.
- (retired premise, superseded r32) "No redeemer discrimination declared (no action enum)" — `case ctx.Redeemer of constr 0 (provided: Bytes)` ships and binds the single-constructor payload; no PAS-18 ABI shift (constructor order kept).
- Aiken else(_) { fail } (rejects every non-spend purpose, bridge.ak:23-25) mapped to the purpose: spending clause — purpose pinning, not a policy change.
- Parse gate not run (forbidden by the ask: no parsers/compilers); conformance claimed from style-guide PAS-01/03/04/07/08/14/17 form-by-form against accepted precedents CU-019/CU-021/CU-112, verified by the controller.

Lane uncertainties for the reviewer: License recorded exactly as pinned ('unknown') — under the W7 makeup rules this row's license is a user-ruling value, not a corpus-verified license; promotion disclosed here per the caveat. Parse gate NOT run: the ask forbids running parsers/compilers; the controller verifies — the artifact targets route-register shell 2, the parse-clean register per the style guide's parse-gate note. The 'weaker net relation' judgment assumes the standard Cardano model that the redeemer is fully spender-supplied; if an off-chain driver pinned the redeemer out of band, the dropped equality leg would be a real constraint. reviewer: queued — senior review pending; I never self-accept. A sibling cabol-language lane's .cabol artifact shares the unit directory; I touched only my .pascard.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.owner) + SignedBy(nobody zero-key const). Verdict battery pairs-2.json CU-058-adasouls-cardano-evm-bridge agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 12 contexts.

## adabasic

- RECORDED GAP (lane 99 r27 B2): this unit ships no artifact; check and compile (default and -O1) refuse with [ABAS-E2279] at line 80 (`DIM ProvidedHash AS Integer = REDEEMER.provided_owner_hash`); the gap needs a source guard per the line-1 comment. Typed datum DIMs exist on this base (the line-79 `DIM SpendDatum AS BridgeDatum = Ctx.Datum` checks clean; the refusal names the typed datum DIM as the sanctioned form) — the missing piece is the redeemer-field projection, not DIMs.
- Diagnostic-vs-capability note: the diagnostic names the unsanctioned redeemer-field projection (no checked lowering for the `REDEEMER.provided_owner_hash` shape); the gap is the provided_owner_hash == owner binding per the line-1 comment.
- Redeemer leg `provided_owner_hash == owner` dropped: record-field MATCH WHEN spells (probe ABA-20-sha2-ok.abas reads the preimage that way; also probe ABA-08-redeemer-field.abas) and SpendRedeemer is a single-constructor struct with no variants to select (CU-063 accepted posture), but the as-written DIM projection refuses ([ABAS-E2279] at line 80), so the arm below the refusing DIM is intended record only (unshipped): as written it checks only the signer gate, a weaker relation than the source.
- The provided_owner_hash == owner binding stays unspellable: scalar = over
key hashes spells (probe ABA-20-keyhash-eq.abas) but the redeemer-side operand has
no projection (gap above); the CU-141 grounding sanctions IN membership and
PosixTime comparisons — the leg would be unspellable even with redeemer access.
- Redeemer shape class: the source's typed SpendRedeemer decode rejects non-SpendRedeemer redeemers before the body; the arm examines no redeemer — as written (unreached; the unit refuses with [ABAS-E2279] at CU-058-adasouls-cardano-evm-bridge.abas:80:5 and ships no artifact) it would accept owner-signed spends with malformed redeemers. Intended record, unshipped; no acceptance is claimed.
- Helper function must_be_signed_by inlined into the REQUIRE (named FUNCTIONs exist on this base; the single-use helper inlines with no coverage change) — no semantic change, disclosed.
- USES BridgeDatumV1 is a datum-module stand-in following the CU-148 naming convention; no real schema module for BridgeDatum resolves at this base (in-file TYPEs spell,
probe ABA-20-infile-type.abas, but the datum DIM resolves only against USES
modules, ABA-20).
- Parse route not run: `dune exec adabasic -- parse <file>` is forbidden to this lane by the work order; verification is checklist inspection only (header token order, locked token whitelist, foreign-syntax absence, skeleton pairing all checked by grep/awk this session).
- License unknown — recorded exactly as given; W7 user-ruling promotion disclosed in uncertainties.

Lane uncertainties for the reviewer: License recorded verbatim as `unknown`: CU-058 is a W7 makeup row promoted by the 2026-09-30 user license rulings whose corpus license record is empty; disclosed here per the caveat, never upgraded or invented. The parse route (`dune exec adabasic -- parse`) was NOT run — the ask forbids parsers/builds; locked-surface conformance was asserted by checklist inspection against the fixture, the Phase 8 authority text, and the style guide only; accepted-pending-route adjudication belongs to the reviewer/controller. The rung (a) over rung (b) choice rests on reading the redeemer leg as a restatement of a public datum value rather than a second authorization factor; a reviewer may weigh the rung choice differently — the REJECT statements sit below the check refusal (unreached), and the unit ships no artifact, so nothing is accepted, rejected, or fail-closed by it. Source hash verified this session via shasum -a 256 (matches 866dd6…a0d80).

## karda

- Redemeer echo conjunct provided_owner_hash == owner (bridge.ak:20) has no locked carrier — the locked policy receives only [tx;datum] (KRD-15(4)/(6)); dropped, so an owner-signed spend is admitted regardless of the redeemer
- Net acceptance relation is strictly WEAKER than the source: every source acceptance is accepted, plus owner-signed spends the source rejects via the redeemer leg — stated in the artifact header (KRD-17 disclosure)
- SpendRedeemer type (types.ak:8-10) is unrepresentable: no redeemer module form is sanctioned on the locked surface
- Relocation of the redeemer field into the datum rejected as policy-changing (vacuous self-equality); the redeemer is spend-time input, not a parameter under KRD-19(3)
- VerificationKeyHash mapped to the locked PubKeyHash spelling (CU-021/CU-011 precedent; capitalization alone never creates a type)
- Option<BridgeDatum> wrapper carried by the combinator's required-Just decode: None/non-decodable rejects at the boundary in both, but datum presence/type is fixed at registration (KRD-15(3)) rather than Option-polymorphic
- Datum module BridgeDatumV1 is the lane's stand-in resolved from the installed module set (fixture VestingDatumV1 convention); no module file written (one-artifact interlock I-6)
- Syntax-route check not run (forbidden by the work order); locked-form artifact accepted-pending-route per A6, controller verifies at the integration gate
- Source declares no validator parameters (validator bridge, bridge.ak:6); nothing relocated (KRD-19(3)) — stated for completeness, not a deviation

Lane uncertainties for the reviewer: License recorded exactly as given ('unknown'); CU-058 is a W7 makeup row whose corpus license record is empty or copyleft per the ask's caveat — disclosed as a user-ruling promotion, never upgraded or invented. The syntax-route check (dune exec karda -- check) was NOT run: the work order forbids running the compiler/parser; the artifact declares accepted-pending-route per A6 for controller verification at the integration gate (style-guide verification note 2026-09-22: the campaign-base route rejects even the locked fixture). Reviewer field left 'queued' per KRD-19(1) — senior review pending, no self-acceptance. lib/bridge/types.ak was read for facts only (off-surface) and is cited as such in the header. Source hash re-verified this ask: shasum -a 256 returned 866dd615…ea0d80, matching the pinned value.

## cardalog

- Redeemer-equality conjunct provided_owner_hash == owner (bridge.ak:20) is dropped: the redeemer payload has no binding form on the locked surface (CLG-15 redeemer-payload gap; CU-019 note, CU-021:27-28, CU-063:57-59), so net acceptance is weaker than the source - the only extra accepts are owner-signed spends whose redeemer declares a different owner hash.
- Datum schema is the lane-authored stand-in module bridge_datum_v1; the named schema modules are not yet resolvable product libraries at the campaign base commit (CLG-15 row) - accepted-pending-route per A6, like every locked-form cell.
- BridgeDatum.owner is typed as the surface's key-hash type payment_key_hash in the stand-in module (CU-017 datum-module convention); no attested distinct vkey-hash datum type exists.
- No compiler/check route was run for this artifact (ask forbids it; locked surface is accepted-pending-route per A6) - controller verifies.

Lane uncertainties for the reviewer: License is recorded exactly as the ask gives it ('unknown'); CU-058 is a user-ruling W7 makeup promotion whose corpus license record is empty - disclosed here, never upgraded or invented. Posture judgment: I read the gapped conjunct as redundant-with-signature (the source accept set is already gated by the owner's signature), so CLG-17 rung (a) with a live signer clause follows the accepted CU-031 ExecuteTx precedent rather than CU-021's GUESS fail-closed, which applied only because that leg carried no signature at all; a reviewer could defensibly prefer reject-all. tx_signer/2 is taken to range over extra_signatories per the CU-021/CU-063 readings of the same Aiken collection. SpendRedeemer is single-constructor (types.ak:8-10), so no tag facts (CU-084/CU-089 precedent). Net acceptance relation: weaker than the source - header states the exact delta.


## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - cabol #2: must_be_signed_by inlined as one VALIDATE SIGNATURE (no parameterized subroutines, CBL-25).
  - pascard #4: must_be_signed_by inlined into SignedBy — no function declarations (PAS-15(7)).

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

Single-bullet unit (one at the dossier's mesh — the CBL-25 disclosure); both qualifying language bullets name the same inlining fact. A dossier-named exemplar of the (b) tail.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## r31 recorded-gap appendix (lane 90 r31 batch-07)

Redeemer echo conjunct behind the owner gate: value battery CU-058-adasouls-cardano-evm-bridge.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `RedeemerEchoMatchesOwner` at
check/compile (default and -O1) with no artifact shipped (battery
CU-058-adasouls-cardano-evm-bridge.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
