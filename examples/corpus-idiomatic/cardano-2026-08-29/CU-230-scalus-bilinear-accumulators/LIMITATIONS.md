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

- Wave 3f Stage-A (2026-12-09): compiled at default (O3) and -O1 and exercised by an 11-row wire battery on a known-tau setup (tau = 5; expect_original computed from the source pairing equations with py_ecc, scripts/gen_cabol_cu230_vectors.py): membership ACCEPTs for the empty subset, [3] and [3, 4]; REJECTs for a wrong scalar, tampered accumulator and wrong proof; non-membership ACCEPTs for disjoint {4} against [3] (S = -g2, T = g1) and REJECTs for an overlapping set; unknown mode and minting purpose REJECT. The flagged dynamic-subscript reads, subscripted table writes and BLS FUNCTION spellings are therefore exercised on-chain.
- Capacity gap (row member-32-elements-over-capacity): a 32-element subset verifies in the source (unbounded lists) while the artifact's OCCURS 32 coefficient table bounds proven sets at 31 and rejects (strictly stronger at the bound; the only recorded gap row). Class PARTIAL.

## pascard
- Lane w3f (FAITHFUL, 2026-12-09): both gates are decided exactly. Poly resolves at the pinned commit; object Poly polynomial (Poly.scala:15-72, same package, sha256 2714df4822c75e93c17207bcf2f7816f4fd5f3b6c0bdbfc32a1e5a7bcf8404a3); the earlier lane's "no Poly module exists in the pinned tree" premise and its three-element cap are retired. verifyMembership (G1Accumulator.scala:35-45) reads g2 as setup !! 0 (:41, an empty setup aborts, rows rej-member-empty-setup, rej-nonmember-empty-setup) and checks e(acc, g2) == e(proof, getG2Commitment(setup, subset)) through two millerLoops and finalVerify (:42-44; rows acc-member-1-element, acc-member-2-element, acc-member-3-element, acc-member-5-element, acc-member-permuted-subset, acc-member-repeated-element, acc-member-empty-subset, rej-member-wrong-proof, rej-member-wrong-subset-element, rej-member-superset-claimed, rej-member-wrong-accumulator). verifyNonMembership (:65-78) checks e(acc, proof._1) * e(proof._2, getG2Commitment(setup, disjointSet)) == e(g1, g2) with the proof pair projected (:73-77; rows acc-nonmember-element-1, acc-nonmember-element-2, acc-nonmember-element-3, acc-nonmember-negative-element, acc-nonmember-empty-disjoint-set, rej-nonmember-forged-g1-witness, rej-nonmember-forged-g2-witness, rej-nonmember-intersecting-set, rej-nonmember-wrong-generator). The commitment fold is Poly rendered for any subset size: FinalPoly folds prod (x + a_i) from [1] via getFinalPoly binomials foldLeft (Poly.scala:26-31) with the coefficients held as consecutive 32-byte scalars modulo the BLS12-381 group order r - bls12_381_G2_scalarMul reduces its integer modulo r, so the commitment is unchanged (row acc-member-negative-and-huge-elements, elements -3 and r + 5) - and G2Commitment pairs coefficients with the setup, truncating to the shorter list like List.map2 (Poly.scala:67, row acc-member-truncated-setup-map2) and adding from G2.zero (:69-70). Curve points ride compressed and decode through BlsG1Uncompress / BlsG2Uncompress; invalid or short points fail closed (rows rej-member-invalid-g1-point, rej-member-short-g1-point, rej-member-invalid-setup-point-used, rej-nonmember-invalid-g2-witness), and a non-integer subset entry fails the integer decode (row rej-member-subset-entry-not-integer).
- Harness: the spending shell, the Constr 0 / Constr 1 dispatch carrying the call arguments in the redeemer, and the Boolean-to-accept/reject mapping (true accepts; false and abort both reject) are harness for the purpose-agnostic library exports; any other tag and any non-Spending purpose fail closed (rows rej-unknown-redeemer-tag, rej-malformed-redeemer-missing-field, rej-non-spending-purpose). Only the setup points the computation reads are decoded; entries past the commitment length are not inspected (disclosed unread-data decoding rule). The polynomial loop is bounded: more than 4095 elements fail closed, far past any transaction budget.
- superseded: the r27 refusal battery and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-230.json.
- The spending-script datum is a harness stand-in datum: every battery row carries the unit datum Constr 0 []; the library exports take setup, accumulator, subset and proof as function arguments, never a ledger datum, so the (0, 0) row shape is disclosed and grounded here.
- Battery refs: r37-batteries/CU-230.json (32 rows: 14 accepts, 18 rejects; runner reports CLAIM-VERIFIED FAITHFUL at default and -O1). Every accumulator and witness is generated from a known tau and pairing-checked with the py_ecc BLS12-381 library before the artifact sees it.
## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-230-scalus-bilinear-accumulators.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2107] at CU-230-scalus-bilinear-accumulators.abas:21:5 ('SPENDING' is not a statement: assign with 'SPENDING = expr' or invoke a SUB with CALL SPENDING(...)).
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-13-foreach-ok.abas (ABA-13), ABA-16-const-bytes.abas (ABA-16), ABA-16-const-int.abas (ABA-16), ABA-20-arith-mul.abas (ABA-20), ABA-20-function-ok.abas (ABA-20), ABA-20-infile-type.abas (ABA-20), ABA-20-let-arith.abas (ABA-20), ABA-20-sha2-ok.abas (ABA-20).
- Refused by the open-world frontend: ABA-20-bls-pairing.abas (ABA-20): the BLS pairing builtin is an unknown function (BLS pairing, crypto).

## karda

- Wave 3f (FAITHFUL, 2026-12-09): the Scalus G1Accumulator library object (G1Accumulator.scala:17-79) has no validator, datum, redeemer or purpose of its own, so the unit instantiates its two public functions as `PlutusV3.spending[Act; verify]`. The redeemer is the variant Member = Constr 0 [setup, acc, subset, proof] (verifyMembership, :35-45) or NonMember = Constr 1 [setup, g1, acc, disjoint, s, t] (verifyNonMembership, :65-78, the proof pair (S on G2, T on G1) split into two fields); the datum is unread. Curve points cross as their compressed byte strings (a Plutus Data value cannot carry a G1 or G2 element) and are uncompressed on-chain; the sets are integer lists. The script accepts exactly when the source function returns true. A non-spending purpose has no handler and rejects.
- Member checks e(acc, g2) == e(proof, commit) with g2 = setup !! 0 (:41-44), NonMember checks e(acc, S) * e(T, commit) == e(g1, g2) (:72-77), with `blsMillerLoop`, `blsMulMl` and `blsFinalVerify`. commit is the same-package Poly.getG2Commitment (Poly.scala:62-71, a dependency of the pinned file): the product polynomial of the (x + a) factors (getFinalPoly, :26-31: [0, c0, c1, ..] plus [c0, c1, .., 0] times a per factor, `PlutusV3.forRange` over the set), each coefficient scalar-multiplying its setup power (`blsG2Mul`, truncating at the shorter list as List.map2 does) and summed from the G2 identity (`blsG2Add` from the uncompressed identity encoding).
- The coefficient list is packed as 32-byte big-endian words reduced modulo the BLS12-381 scalar order r. This is value-exact, not a model change: bls12_381_G2_scalarMul reduces its scalar modulo r (negative scalars included; checked under the pinned pluc) and reduction is a ring homomorphism, so each (c_(j-1) + c_j a) mod r equals the reduction of the source's unreduced coefficient. Rows with an element above r, a negative element and a 2^300 element accept as the source does.
- Source properties the battery pins: the empty subset commits to the first setup power only; a setup shorter than the coefficient list drops the high terms (a proof built against the truncated commitment verifies, the honest proof fails); an empty setup rejects because setup !! 0 throws; subset order and duplicates follow the product polynomial; a malformed or wrong-group point is no valid argument and rejects.
- Stated limits: the source lists are unbounded; the static fold bounds are 256 set elements and 257 coefficients, and a longer set fails the script (fail-closed, far beyond any execution budget; no row feeds one). A setup entry past the used coefficients is never decoded (the source types it as a G2Element and cannot hold an invalid one). Require messages have no output channel and are dropped. The redeemer carrier shape is an instantiation choice, not a source type; wrong carrier shapes reject (decoding is strict family-wide).
- Net acceptance relation: 35-row original-shaped battery, 12 original accepts, 23 original rejects, 35 MATCH + 0 disclosed DIFFs. Claim: FAITHFUL. The accumulator, setup (powers of a known tau) and proofs are real BLS12-381 points computed with the pinned pluc builtins; each row verdict is derived from a scalar model of the source equations.
- (retired form, superseded w3f) the earlier locked-surface record (no-export posture, KARD-E2832 refusal, BLS builtins, list length, polynomial fold and recursion unspellable) described the retired surface and is withdrawn; any residual-disposition sections below are historical.

## karda — Lane 90 r18 rewrite (2026-11-22, lane l90-r18-cu-230-karda)

- Locked rewrite landed: anyValidator with the Spending purpose cast (no datum declared: the library is generic over consumer datums, the CU-086 idiom). The membership pairing equation is stated as code as far as the locked views reach; the checker stops at the first BLS primitive: `karda check` exits 1 with the located `KARD-E2905 unknown function `bls12_381_millerLoop`` (line 119) -- the recorded-gap note's first named crypto need. The recorded gap stays a gap; nothing is fabricated.
- Behind the refusal stand, in source order: the CRS head (setup !! 0, no positional list index, KRD-06), the curve values themselves (no curve-element spelling for the symbolic operands), the commitment (Poly's G2_scalarMul/G2_add fold, KRD-07/KRD-13), the second loop and the finalVerify over the product, and the whole non-membership leg (proof-pair projection, G2 commitment of the extended-GCD pair, mulMlResult -- the same unsanctioned classes). Stated after the first millerLoop call, so the checker stops there first; recorded here, not silenced.
- No decision kernel rendered (the row's own finding stands): the source states no scalar comparison, so any expressible spelling would be a different, unsound predicate. A spending registration with a required-Just datum would fabricate a constraint the source does not have (KRD-15(3)); a hash-less skeleton would accept any redeemer.
- Net acceptance: the checker refuses the module, so it admits nothing on-chain -- accepts nothing, rejects nothing. Against the source (a library with no endpoint of its own) the relation is neither weaker nor stronger as a policy. No weaker surrogate (CU-084/CU-086 law).

## cardalog

- Wave 3f general-polynomial re-expression (FAITHFUL; was PARTIAL with subsets capped at 4): the G1Accumulator verifyMembership (:35-44) and verifyNonMembership (:65-77) as a spending harness (the library has no validator entry; datum = Constr 0 [setup, g1, acc], redeemer = Constr 0 [subset, proof] or Constr 1 [subset, proof_g2, proof_g1]). getG2Commitment (Poly.scala:62-71) is computed generally: coefficients of Prod(x + a_i) by the DP e <- e + a*shift(e) over the subset, packed as 32-byte big-endian mod-r words in one bytes accumulator (foldl_list/4 over the subset, foldl_between/5 over the words per step), summed against the setup with map2 truncation. Stated bound: subsets longer than the 4095-word range cap fail closed at run time; no row approaches it. 40-row battery (19 accept / 21 reject / 0 disclosed) passes live at default and -O1 with agreement, including 5-element membership and non-membership, permuted and duplicate elements, a negative element, an above-field element, empty setup, malformed encodings and truncated setups. Verdicts from a scalar (discrete-log) oracle cross-checked against py_ecc pairings.
- The harness wire is the corpus convention for a library entry (CU-228), not the original; Poly.scala is a companion file at the same pinned commit, not part of the pinned G1Accumulator.scala.
- Net acceptance relation: equal on the battery classes; no row differs.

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
