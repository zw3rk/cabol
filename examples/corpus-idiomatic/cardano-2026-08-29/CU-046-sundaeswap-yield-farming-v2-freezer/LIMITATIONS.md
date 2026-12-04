# LIMITATIONS — CU-046-sundaeswap-yield-farming-v2-freezer

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- AllOf/AnyOf/AtLeast owner-tree arms are not evaluated — no recursion or tree-list enumeration on the locked surface (CBL-25); they fail closed with keyed REJECT (CBL-28(b)); strictly stronger: tree-owned freezers unspendable here (a plain AllOf[Signature] owner unlocks in the source, rejects here).
- After/Before arms are closure-exact (lane 53 r2): the CHECK paragraphs read the raw finite endpoint and the closure bit with the data-constr probes — After closed lo >= t / open lo > t, Before closed hi <= t / open hi < t, exactly the multisig.ak:44-59 arms; verified against the freezer's own pinned compiled blueprint on all six bound corners (before-valid/before-open-equal/after-closed-valid/after-closed-early/after-open-equal/after-open-minus1 agree at default and -O 1).
- Non-finite range bounds: source arm returns False; LD-C3 rejects infinite/malformed — same verdict (recorded, no deviation).
- Redeemer bound opaque (LOCK:31): any Data passes, and the authoritative pinned blueprint accepts a non-Void redeemer (I 77 on the valid Before control) exactly as the artifact does — no weaker corner (corrects the r2 Void-typecheck note per the lane 53 r3 focused review, which executed the pinned blueprint).
- Hash-witnessed spending datums reject at the OPTIONAL boundary decode (IS OMITTED) where Aiken passes the witnessed datum (stronger; the CU-157 disclosure — corrects the r2 label, which reversed the relation); an absent datum rejects in both — same verdict.
- Signature key bind PIC X(28): a non-28-byte datum key_hash rejects at bind where the source's list.has compares raw bytes — such an arm can never match a 28-byte signatory, so verdicts coincide (same verdict).
- Datum's data field kept opaque — no on-chain consumer in the source (freezer.ak:13); the Delegation documentation type (14-19) is not rendered (non-policy annotation).
- Source's disabled test block (35-69, commented out for aiken issue 591, returns True) is not rendered — non-policy annotation.
- Fence bind PIC S9(18) COMP-5 vs the source's unbounded Int — only absurd >18-digit ms times are out-of-spec (recorded).
- Boundary decode enforces StakeDatum Constr 0 with exactly two children — matches the source's typed decode (same verdict), recorded for transparency.
- Time-fence spelling (lane 53 r2): no single effective-bound verb is exact for this helper's closure-branching arms, so the artifact reads endpoint + closure explicitly instead of using a verb mapping; the composition is flagged in the banner for senior review.
- No builds, parsers, or compilers were run per the work order — locked-form artifact, accepted-pending-route per A6; the controller verifies.

Lane uncertainties for the reviewer: Helper semantics authority: the freezer's aiken.lock pins SundaeSwap-finance/aicone version 'main' (floating), so no exact revision is pinned; satisfaction semantics were taken from the corpus-vendored aicone 753436d6caea lib/sundae/multisig.ak:21-63, a LATER 4-arg/7-constructor revision, whose first five constructors match the freezer's own compiled blueprint (contracts/freezer/plutus.json) exactly — the blueprint is the Constr-tag pin and shows no withdrawals/Script arm, consistent with the 3-arg call at freezer.ak:27-31. After->IS AT OR AFTER and Before->IS BEFORE are derived mappings (no CBL-27 pin exists for this helper); corner deltas are stated in the banner and flagged for review. License recorded 'unknown' exactly per the row as instructed, though the snapshot's compiled blueprint preamble carries Apache-2.0 — row value stands, never upgraded. W7 makeup row (user-ruling promotion). Reviewer token 'queued'; review pending, never self-accepted.

## pascard
- Lane l88 r27 (batch C3, verified centrally):
- RECORDED GAP (lane 88 r27, B4): the unit ships no artifact. The r22 SignedBy(Datum.owner) body compiles but is VACUOUS on source-shaped data: the declared record is 1-wide while the source is 2-wide. Source StakeDatum declares owner and data (freezer.ak:9-12), so every source-shaped datum rejects at the B1 tag-and-arity boundary, including the source-accepted Signature-leaf unlocks (value-proven, CU-046.prefail). The header's prior equal-on-Signature-class claim is withdrawn: no source-shaped datum reaches a leg.
- Datum-supplied MultisigScript tree has no carrier (PAS-15(3)); AllOf/AnyOf/AtLeast evaluation needs recursion/loops (PAS-15(6)/(7)); Before/After fence legs have no carrier and no artifact-side fence is invented (PAS-10).
- Honest guard: require(MultisigSatisfied(ctx.TxInfo, D.owner)) spells the source's multisig.satisfied(datum.owner, extra_signatories, validity_range) call (freezer.ak:27-31). It has no surface predicate, so check/compile refuse located [PASC-EP-E008] naming it (the datum owner stands in as a shape placeholder; the FC03 const-set threshold form stays barred — no fabricated key hashes or tree shapes, A7/PAS-21(3)).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is composite-owner and Signature-leaf unlock liveness alike. Review sets the posture (PAS-19).

- Datum-supplied MultisigScript tree has no carrier (PAS-15(3)): owner coarsened to the Signature leaf as a PaymentKeyHash datum field (CU-145/CU-157 precedent); composite-owner stakes unexpressible. [CAP:DATUM-NESTED]
- AllOf/AnyOf/AtLeast evaluation needs recursion/loops (PAS-15(6)/(7)): unexpressible; composite-tree datums reject at the typed datum binding — fail-closed liveness loss, never a loosened class.
- Before/After validity-range fence legs of the datum tree unexpressible (no carrier; PAS-15(10) field types): fenced configurations reject at the datum binding; no artifact-side fence invented — the source validator states no own fence (PAS-10).
- FC03 const-set threshold form barred: rendering a concrete m-of-n would fabricate signatory key hashes and invent a tree shape the source leaves to the datum producer (A7/PAS-21(3); the CU-144 reasoning).
- StakeDatum.data field dropped: opaque Data never read on-chain (freezer.ak:14 NOTE); Data stays outside the evidenced field-type register (PAS-15(10)).
- Delegation program/pool_ident/weight declared but unused (freezer.ak:14-19); dropped: intended payload with String/ByteArray field types non-declarable (PAS-15(10)).
- Void type (freezer.ak:24); redeemer left unconstrained, source types it Void and never reads it, no redeemer dispatch on this artifact (CU-144 precedent).
- Commented-out test scaffold and compiler-bug TODO (freezer.ak:35-69) untranslated: test scaffolding, not on-chain policy.
- Net acceptance relation: equal on the Signature-leaf datum class (same signatories field, same membership); strictly stronger on composite/fenced configurations (typed datum binding rejects them) — every source-accepted Signature-class transaction passes.

Lane uncertainties for the reviewer: The pinned sundae-yield-v2 snapshot carries no lib/ or aiken.lock locally, so the exact pinned sundae/multisig source is not readable here; the 3-argument satisfied call (freezer.ak:27-31), the pinned repo's own Go mirror (types/multisig.go:12-19, six variants, no withdrawal leg), and the corpus's same-library aicone copy (multisig.ak:21-63, cited for ABI facts only, off the pinned path/hash) ground the semantics — the Signature leaf translated here is identical under either copy. License record for this row is empty: recorded verbatim as `unknown` per the work order; this is a W7 user-ruling promotion (post-acceptance follow-up, 2026-09-30 rulings), disclosed in the header per the caveat. Per the ask no build/parse was run; the artifact uses route-register shell-2 forms expected to parse (PAS-17 note) and verification is controller-owned. Reviewer stays `queued`; never self-accepted.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(datum.owner). Verdict battery pairs-2.json CU-046-sundaeswap-yield-farming-v2-freezer agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.
## adabasic

- Single policy leg multisig.satisfied(datum.owner, extra_signatories, validity_range) (freezer.ak:27-31) is wholly inexpressible — no MultisigScript type, tree traversal, or Data destructuring on the locked surface (ABA-20); artifact fails closed: REJECT only, accepts nothing, strictly stronger than the source.
- Degenerate single-signature subset deliberately not rendered: it would weaken the datum-carried multisig tree to 1-of-1 (CU-144 posture), and the owner field has no key-hash projection on this surface anyway. (probe ABA-03-address-field.abas)
- Full validity-range access absent from this file: the source hands the whole range to the multisig evaluation (timelock arms over both bounds); lower- and upper-bound fences spell (probes ABA-21-validity-start-fence.abas, ABA-21-validity-end-fence.abas) but the arms live inside the unrenderable script-as-data evaluation (recorded gap).
- No AND/OR or threshold combination on the locked surface (ABA-20) — even a fixed tree shape could not be spelled.
- USES StakeDatumV1 is a campaign datum-module stand-in (no schema products resolve at this base); fields Owner and Data are carried opaque and never read — disclosed in the artifact's schema note.
- Aiken's unused Delegation type (intended payload of data: program, pool_ident, weight; freezer.ak:14-19) recorded as a provenance comment only; no schema fields invented for it.
- Source test is commented out upstream behind a TODO compiler-bug note (freezer.ak:36); not translated — its scaffolding used only as purpose evidence (freezer.ak:66).
- License unknown — recorded verbatim per the ask's W7 license caveat; never upgraded or invented.
- Parse route not run by this lane (ask forbids parsers/builds; controller owns verification) — artifact is accepted-pending-route pending the controller's check and the queued senior review.

Lane uncertainties for the reviewer: License recorded exactly as given in the ask: unknown; this row is a W7 makeup promotion whose corpus license record is empty — the promotion is disclosed here per the ask's license caveat. The corpus-local repo copy contains only freezer.ak — the sundae/multisig module (MultisigScript constructors, satisfaction semantics) is not locally readable, so the artifact describes it only as the freezer.ak call site shows (a datum-carried script evaluated against extra signatories and the validity range) and asserts no tree-constructor details. Purpose: the manifest pins Spending and the in-file scaffolding builds a Spend context; the staking-flavored naming (StakeDatum, can_unlock) leaves open upstream reuse in other purposes, but no local evidence exists, so only the spending boundary is rendered. date is pinned to 2026-09-30 by the ask (wave-consistent with CU-043). Parse route not run (lane interlock: controller verifies).

- Check and compile (default and -O1) refuse with [ABAS-E2288] at CU-046-sundaeswap-yield-farming-v2-freezer.abas:80:18 (ledger diagnostic; r29 B4 record).

## karda

- Entire acceptance condition is the recursive MultisigScript tree walk -- constructor dispatch plus recursion unspellable (KRD-15(4)); exported spending policy fails closed (0b, KRD-17(b)): strictly stronger, accepts nothing, rejects everything the source accepts, never weaker.
- Before leaves need the validity upper bound -- no sanctioned TxInfo view (KRD-15(6)); carried by the beforeHolds kernel over a by-parameter raw finite bound (inclusive arm spelled; exclusive and non-finite-False arms recorded).
- Script leaf needs the withdrawals view -- unsanctioned (KRD-15(6)); carried by the credInWithdrawals kernel over by-parameter operands.
- After leaf: the documented tx[`validity;`from] view normalizes an open lower bound to t+1 ms; the snapshot's raw destructure does not -- raw-vs-effective deviation recorded (CU-165 caveat).
- Void redeemer unreachable -- no redeemer reaches a locked policy (KRD-15(4)); no redeemer parameter appears.
- Delegation type and the datum data field have no in-policy consumer and no inline type declaration exists on this surface (KRD-14); carried as header contract, no surrogate fabricated.
- Datum-module field spellings for the recursive tree and raw Data are the product datum library's implementation contract (locked fixture attests only PubKeyHash/POSIXTime); gap recorded.
- allHold's &/ on an empty vector is unattested on this surface while the source's list.all empty base is True -- empty case recorded, not claimed.
- Source's own test scaffolding (test_can_unlock, body disabled by aiken-lang/aiken#591, live body returns True) is test code, not policy -- not translated.
- No route check run (work order forbids compiler/parser runs); artifact is accepted-pending-route per A6 -- controller verifies at the integration gate.
- License recorded exactly as given (unknown); W7 user-ruling promotion whose corpus license record is empty -- disclosed, never invented or upgraded.

Lane uncertainties for the reviewer: sha256 of the pinned source verified equal to the controller's pre-verified value (shasum -a 256 -> 572b7c37...be56d). Arity mismatch disclosed, not resolved: freezer.ak:27-31 calls satisfied with 3 args while the corpus aicone snapshot's satisfied (lib/sundae/multisig.ak:21-26) takes a 4th withdrawals argument; aiken.lock pins aicone@main with no revision, so the linked revision is unreproducible from the repo -- the walk is grounded in the snapshot copy (753436d6caea). The repo's Go builder mirror diverges: six tree variants (tags 121-126), no Script leaf, and datum data refined to []Delegation -- the pinned Aiken file is the subject translated. extra_signatories is rendered over the sanctioned tx`signatories view per the accepted CU-061 identification. Reviewer stays queued; senior review pending (never self-accepted).

## cardalog

- Composite multisig owners (AllOf/AnyOf/AtLeast trees, Before/After fences) are inexpressible on the locked surface (no recursion/disjunction/threshold aggregate over a carried tree, CLG-15; CU-061 record) - datums carrying them reject at the typed datum binding: strictly stronger, disclosed liveness loss.
- Datum coarsening: owner typed payment_key_hash (CU-017/CU-157 convention) - the stand-in datum domain is the Signature-leaf class, not the full MultisigScript tree; a source Signature-leaf datum is a tagged Constr in the source's Data encoding, so even that class's nominal decode is stand-in semantics pending resolvable schema products (A6).
- Validity-range evaluation (handed to multisig.satisfied in the source) is not spelled: the Signature leaf consults no range, the validator states no fence of its own, and the Before arm's upper-bound view is unattested on this surface (CU-138/CU-135/CU-123 record).
- Unused Delegation type (freezer.ak:15-19, intended payload of the unread data field) and the commented-out test scaffold (:35-69, compiler-bug TODO) are not translated - not on-chain policy in the pinned file.
- No tag facts/dispatch: the single-leg source has a Void redeemer, so no branch exists to carry (CU-144 unused-redeemer precedent) - not a dropped leg.
- No hex literals fabricated: the source pins no key hash, deadline, or amount (CLG-10).
- Check route not run by this lane per the work order (no builds/parsers/compilers) - accepted-pending-route per A6; the controller verifies.
- Net acceptance relation: equal on the Signature-leaf datum class, strictly stronger on every composite-owner class, never weaker (stated in the artifact header).

Lane uncertainties for the reviewer: sundae/multisig is an unpinned dependency (aiken.lock pins SundaeSwap-finance/aicone at "main", no commit): the variant set is grounded in the pinned repo's own Go mirror (types/multisig.go:12-19) and the Signature-leaf semantics in the corpus's same-library copy (extracted-contracts/GH-0147/lib/sundae/multisig.ak:27-28, which carries a 4-arg satisfied + Script variant the Go mirror lacks) - cited off the pinned path/hash, ABI facts only. Composite-arm semantics of the exact pinned version are uncertain but cannot affect the artifact, which rejects the whole composite class at the typed datum binding. License is a W7 user-ruling promotion with an empty corpus record, recorded exactly as 'unknown'. Unit posture: the pascard sibling took the same Signature-leaf subset; the abas sibling took full fail-closed (its surface lacks a key-hash-typed datum field) - a disclosed cross-language split for the controller to reconcile. The cardalog check route was NOT run (lane law: no builds/parsers/compilers); artifact is accepted-pending-route per A6.

## r31 recorded-gap appendix (lane 90 r31 batch-07)

Datum-carried multisig approval-tree walk: value battery CU-046-sundaeswap-yield-farming-v2-freezer.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `MultisigTreeSatisfied` at
check/compile (default and -O1) with no artifact shipped (battery
CU-046-sundaeswap-yield-farming-v2-freezer.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
