# LIMITATIONS — CU-230-scalus-bilinear-accumulators

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- FUNCTION BLS12-381-* spellings sit outside the GRAMMAR section-6 catalogue; compiler-attested only (src/cps/transform_expr.ml 1344-1378) — flagged for review.
- MOVE into variable-subscript table elements (WS-STAGED (WS-J)) is compiler-attested (src/cps/transform.ml 2075-2100) but has no prior-corpus attestation — flagged.
- PIC X USAGE BYTE-STRING OCCURS DYNAMIC and USAGE INTEGER OCCURS DYNAMIC children are new compositions of the locked LOCK:20-22 form — flagged.
- MlResult/G1/G2 values ride nominal PIC X(1) carriers (CU-228 convention extended to non-bytestring builtins; width check binds only VALUE literals, transform.ml 4155-4170) — flagged.
- No list-length intrinsic (CBL-25): the carrier declares PROVEN-COUNT; a short count narrows the proven claim to the declared prefix (a claim the source itself proves), a long count faults the subscript (fail closed).
- Capacity: coefficient tables OCCURS 32, so proven sets beyond 31 elements reject where the source's lists are unbounded (CBL-28(b) at the bound).
- Short setup lists: the source truncates via List.map2 (List.scala 219-228, pairing then fails generically); the artifact faults the subscript — same reject verdict.
- Empty setup faults the subscript where the source's List.at throws (List.scala 467-478); empty subset commits setup !! 0 alone on both sides.
- Mode 0 leaves GEN1-POINT/PROOF-B unexamined and trailing redeemer positions pass the TAG 0 decode (the CU-085 arity disclosure).
- Malformed curve-point encodings fault the on-chain uncompress; the source's typed G1Element/G2Element API makes them unrepresentable at this layer.

Lane uncertainties for the reviewer: Parse/build verification is the controller's (ask forbids running parsers/compilers); the new spellings — BLS FUNCTION names, subscripted MOVE targets, USAGE INTEGER OCCURS DYNAMIC, BYTE-STRING OCCURS DYNAMIC — are compiler-attested (citations in banner flags 1-6) but unexercised here. The fold-from-first-term replacement for foldLeft(G2.zero) is value-identical only because setup !! 0 is accessed first in both gates; reviewers should confirm that ordering. All hashes cited in the banner were recomputed and matched this session (source, Poly.scala, List.scala, G2.scala). The net acceptance relation (CBL-28) is stated in the banner: neither weaker nor stronger on honest in-capacity carriers, weaker at the disclosed capacity bound and long counts.

## pascard
- Lane l88 r27 (batch E5, verified centrally):
- RECORDED GAP: Fail-open (bare accept vs abort/false-returning pairing gates); located refusal, no artifact ships
- Honest guard AccumulatorPairingVerifiesMembership: the membership pairing equation e(acc, g2) == e(proof, getG2Commitment(setup, subset)) (:41-44) and the non-membership product equation (:68-74); the BLS12-381 builtins (millerLoop, mulMlResult, finalVerify) stay off-surface.
- Curve-element parameter types G1Element/G2Element (:36-40, :66-71) are inexpressible (PAS-15(10)); the (G2Element, G1Element) proof pair with projection (:73-74) needs tuples; setup !! 0 indexing (:41, :68) and the commitment fold need list-index/fold (PAS-15(7)). [CAP:DATUM-LIST] [CAP:LOOPS]
- Battery refs: CU-230.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-230.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- G1Element/G2Element curve-element parameter types stay off-surface: PAS-15(10) — evidenced field types are PaymentKeyHash and Integer only. G1Element G2Element Boolean (G1Accumulator.scala:36-40,66-71).
- BLS12-381 builtins bls12_381_millerLoop/finalVerify/mulMlResult (:42-44,:73-77) and Poly's bls12_381_G2_scalarMul/G2_add (Poly.scala:68,70) stay off-surface — only evidenced crypto predicates are SignedBy and Context.Redeemer.Sha256 (PAS-08/PAS-13); grep over all prior-wave pascard artifacts finds bls/pairing/miller only in header prose (sole hit CU-087:53).
- CRS head element setup !! 0 (:41,:72) is positional list indexing — PAS-15(6).
- Non-membership proof pair (G2Element, G1Element) with ._1/._2 projection (:61,:73-74): the surface record forms exclude tuple projection (PAS-15(9) covers sets only).
- Poly.getG2Commitment is foldLeft recursion over lambda arguments with List.map2 and BigInt polynomial arithmetic (Poly.scala:27-30,62-70) — PAS-15(7) functions/recursion, PAS-15(6) iteration, PAS-15(11) arithmetic beyond the one evidenced >= comparison.
- No source parameter instantiated (A7): setup/acc/subset/proof/g1/disjointSet carry no literal values in the source, and no G1/G2/BigInt literal form exists on this surface (PAS-15(10)); nothing fabricated.
- Whole module off-surface → bare accept, documented fail-open (PAS-19(c)), net acceptance relation stated in header: neither stronger nor weaker against the module itself (function library, never a transaction gate), strictly weaker (accepts a strict superset) against any validator calling verifyMembership/verifyNonMembership and rejecting on false.
- Parse gate not run by this lane (ask forbids parsers/builds) — controller runs 'dune exec pascard -- parse' and writes VERIFICATION.md (A5/A6).
- Header reviewer left literal 'queued' per PAS-21(1); reviewer identity filled only by the controller after senior review.

Lane uncertainties for the reviewer: Subject choice (PAS-20): sibling-language lanes may instead instantiate a validator; controller reconciles per unit — the header discloses the dropped relocation alternative. Posture: the whole module is inexpressible, so PAS-19 defers the rung to review; artifact carries the cross-repo (Anastasia-Labs/aiken-design-patterns) precedent bare accept, documented fail-open, with the net-relation sentence (neither stronger nor weaker vs the module itself, which defines no acceptance relation; strictly weaker vs any validator calling these functions and rejecting on false). Parse gate NOT run by this lane (ask forbids parsers/builds; L-4): body uses only route-register shell tokens (verified by grep, 0 stray tokens) and is expected to parse — controller verifies per A5/A6. Poly.scala (sha256 2714df48…, same pinned commit) was read as dependency evidence for prose only; it is not the pinned unit source.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-230-scalus-bilinear-accumulators agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.

## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 36 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Inputs projection the policy needs (DIM AccumulatorInputs AS Integer = Ctx.Inputs); the gap is the pairing checks (BLS12-381 millerLoop/finalVerify, G1/G2 element ops) per the line-1 header guard.
- No BLS12-381/crypto spelling on the locked surface: millerLoop, mulMlResult, finalVerify, G1/G2 element types and scalar multiplication are unspellable (recorded gap, ABA-20; probe ABA-20-bls-pairing.abas).
- No list values or index-0 head access: setup/subset/disjointSet handling and the product-polynomial fold are unrendered (general iteration refuses per probe ABA-13-foreach.abas; recursion refuses per probe ABA-20-recursion.abas); element arithmetic spells (probe ABA-20-arith-mul.abas) but has no readable operands.
- No parameters or tuples: the two-entry library API and the (G2,G1) proof pair cannot be represented; named FUNCTIONs spell (probe ABA-20-function-ok.abas) but cannot carry the library API.
- Named CONSTs spell (probes ABA-16-const-int.abas, ABA-16-const-bytes.abas); no literal form beyond them is used here (FAM-2 open decision): none invented, none needed by the all-REJECT body.
- Source acceptance (record, not a claim): the source's verifyMembership/verifyNonMembership accept exactly when their finalVerify equations hold. This unit ships no artifact (see RECORDED GAP above); no acceptance is claimed.
- Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 36; no artifact ships (see RECORDED GAP above).

Lane uncertainties for the reviewer: Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 36; no artifact ships. This lane wrote exactly one file per lane law; the CU-230 directory's LIMITATIONS.md/SOURCE.md/VERIFICATION.md companions are controller-owned integration (note CU-228's dir likewise ships them separately). Sibling-language CU-230 artifacts do not exist yet, so cross-language reconciliation is open. The empty-setup failure semantics of Scalus' !! operator are not asserted in the artifact — I read only the pinned G1Accumulator.scala and sibling Poly.scala, not Scalus' List implementation.

## karda

- No locked spelling for BLS12-381 primitives (millerLoop/finalVerify/mulMlResult/G2_scalarMul/G2_add) or curve identity constants — no crypto primitive sanctioned (KRD-15; CU-063:68-72)
- No positional list indexing (setup !! 0, source :41,:72); index-at-depth is a TxInfo checked view only (KRD-06)
- No tuple type or pair projection ((G2Element,G1Element) proof, ._1/._2, source :61,:73-74)
- No fold/recursion/list traversal (Poly foldLeft, List.singleton/Cons/appended/map/map2, Poly.scala:27-30,66-70) — KRD-07, KRD-13. — R4CL (2026-10-13) sharpening: the LIST-LENGTH slice of traversal landed as the `count[...]` operator (the byte-list length walk over T_list datum fields and tx views; elements never inspected; value-tested in test/karda/test_karda_count_route.ml) — this row's needed shapes stay unsanctioned: positional indexing (the bullet above), element-wise arithmetic/equality folds, cons construction, and user-defined recursion; `count[...]` reads a length, it does not walk elements with policy code, and the row keeps its no-export posture.
- No scalar * or + arithmetic beyond comparisons and +/,&/ reductions (polynomial coefficient arithmetic, Poly.scala:29-30)
- No combinator can register a library object's checks (frozen extension list, PHASE8:1266-1270; datum-less spending unattested, KRD-15(3)) — no entry registered, KRD-17 no-export
- No decision kernel rendered: source states no scalar comparison anywhere; sole Boolean producers are bls12_381_finalVerify calls (:44,:77), so any expressible spelling would be a different, unsound predicate
- dune exec karda -- check not run (prohibited for this lane); artifact is accepted-pending-route per style-guide Verification note/A6, controller verifies at wave integration gate

Lane uncertainties for the reviewer: Two judgment calls the W5 senior reviewer may re-open: (1) rendering no code at all — resolved per CU-086's nothing-rendered precedent because no comparison survives primitive removal; if the reviewer prefers a parameter-relocated kernel shell, it is a one-binding addition. (2) The lane id w5-cu-0230-karda follows the same-wave CU-228/229/CU-063 form rather than the literal KRD-19(2) wave-<slug> template. The 110-artifact survey counted .karda files present in the campaign tree; per-file acceptance status was not re-verified. Poly.scala was hashed (2714df48..., matches the pascard sibling's citation) and read for dependency prose only, matching the pascard lane's practice. Syntax route not run: the ask prohibits running parsers; locked-form artifacts are accepted-pending-route per the style guide's Verification note, controller re-verifies at the wave gate.

## karda — Lane 90 r18 rewrite (2026-11-22, lane l90-r18-cu-230-karda)

- Locked rewrite landed: anyValidator with the Spending purpose cast (no datum declared: the library is generic over consumer datums, the CU-086 idiom). The membership pairing equation is stated as code as far as the locked views reach; the checker stops at the first BLS primitive: `karda check` exits 1 with the located `KARD-E2905 unknown function `bls12_381_millerLoop`` (line 119) -- the recorded-gap note's first named crypto need. The recorded gap stays a gap; nothing is fabricated.
- Behind the refusal stand, in source order: the CRS head (setup !! 0, no positional list index, KRD-06), the curve values themselves (no curve-element spelling for the symbolic operands), the commitment (Poly's G2_scalarMul/G2_add fold, KRD-07/KRD-13), the second loop and the finalVerify over the product, and the whole non-membership leg (proof-pair projection, G2 commitment of the extended-GCD pair, mulMlResult -- the same unsanctioned classes). Stated after the first millerLoop call, so the checker stops there first; recorded here, not silenced.
- No decision kernel rendered (the row's own finding stands): the source states no scalar comparison, so any expressible spelling would be a different, unsound predicate. A spending registration with a required-Just datum would fabricate a constraint the source does not have (KRD-15(3)); a hash-less skeleton would accept any redeemer.
- Net acceptance: the checker refuses the module, so it admits nothing on-chain -- accepts nothing, rejects nothing. Against the source (a library with no endpoint of its own) the relation is neither weaker nor stronger as a policy. No weaker surrogate (CU-084/CU-086 law).

## cardalog

- Whole policy inexpressible: every construct of both functions is gapped (pairing builtins, curve-element types, list indexing, tuple projection, fold recursion, coefficient arithmetic) — CLG-17 rung (a) has no content.
- Posture is CLG-17(b) reject-all: strictly stronger than the source; the artifact must not be deployed in the source's place as a functioning accumulator gate.
- Accepted-pending-route per A6: no parser, compiler, or check route run by this lane (forbidden); the controller owns route verification.
- One entry covers both source functions via a single clause-less export; per-function entries would be redundant under reject-all.
- G2Accumulator.scala (same pinned library trio) is not this unit's pinned source and is not translated.
- Reviewer token left 'queued' per CLG-19.1; no LIMITATIONS.md written by the lane (registry/limitations assembly is controller-owned, L-7).

Lane uncertainties for the reviewer: Posture divergence with the concurrent pascard sibling (clauseless bare-accept fail-open vs this lane's cardalog-family reject-all) is disclosed in-header for controller reconciliation (CLG-18); the CU-228 cardalog header records the identical sibling split, so the per-family divide looks deliberate rather than accidental. The CU-084..087 shell posture named in the work order was refused, not ignored: the CU-228 record's rationale (concrete inline rejection legs vs caller-parameter/callback gates) adjudicates it, and SetBenchAccValidator.scala:16-50 gives this row the same kind of spending-instantiation grounding CU-085 used — if the controller prefers the shell, the edit is one spending_script head clause, but it would widen acceptance to contexts the source's own equations reject. The '110 artifacts' sweep counts the campaign tree as it exists today (newest W5 cells not yet in coverage.jsonl); stated as a tree sweep, not an acceptance census. Check route not run (lane law L-4).

## R4-P3 CC-0238 posture (2026-10-13, lane R4P3)

Class derivation (strict callback-subject mesh, DESIGN-REVIEW.md SS1 method):
this unit's higher-order-callback (CC-0238 sub-shape (b)) bullets are:

  - adabasic #3: no functions, parameters or tuples — the two-entry library API and the (G2,G1) proof pair cannot be represented (ABA-20).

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

  - adabasic — flat legs of one SPENDING validator with the delegated policy carried as owed-policy comments (ABA-20 FUNCTION row; no iteration, ABA-13; posture rungs ABA-22); this cell's applied instance is the fail-closed net policy (accepts nothing, ABA-22).

Mesh-edge adjudication (explicit): this bullet is counted IN. "No
functions" is the leading named blocked form and the subject (the
two-entry library API) is itself a function library; per the DESIGN-REVIEW
SS1 precedent, a multi-blocker bullet naming the function form counts once
as (b) — the parameters/tuples clauses ride the same subject. The unit's
other function-bearing bullet stays OUT with a named reason: pascard #5
(Poly.getG2Commitment) — its subject is the foldLeft recursion walk; the
PAS-15(7) citation rides that row's recursion leg, with PAS-15(6)
iteration and PAS-15(11) arithmetic co-named — the iteration census class,
the same treatment as CU-087 karda's foldl4 bullet and CU-161 karda's
value algebra. The remaining cells (cabol/pascard/karda/cardalog BLS
curve-primitive, tuple, indexing and fold bullets) block on crypto
primitives, curve-element types and traversal — their own classes; none
names the function form as a blocked form.

Unblocking condition: a FUTURE campaign's explicit surface design — a
sanctioned function-typed parameter/combinator form worked across all five
languages. Unreachable in this campaign by law: SUB-PARAM-1 fixes the
parameter channel DATA ONLY, and the goal forbids inventing the interpreter
surface. Until then the terminal state is the recorded re-derivation
posture: concrete first-order instances, per-language spellings above.

## r31 (lane 94 r31, B5)
- Class: RECORDED-GAP (reject-all) stands, gapdemo PASS rows=3.
- Re-verified on the locked compiler (agent-verify-w1w3 5-row table): no BLS/pairing/G1-G2 types, no fold, no projection.
