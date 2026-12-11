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
- FAITHFUL (Wave 4c, lane w4c-trees-ho): the can_unlock validator
  (freezer.ak:21-33) is rendered as one unbounded structural fold over
  the datum owner tree, replacing the retired four-level unroll. Every battery row matches the source verdict at
  default and -O1 under the pinned pluc (r37-batteries/CU-046.json,
  41 rows: 18 accepts, 23 rejects).
- Semantics: multisig.satisfied (freezer.ak:27-31) counts satisfied
  children over extra_signatories and validity_range (acc-sig-signed,
  rej-sig-other-signer, acc-allof-both, acc-anyof-first-satisfied,
  acc-atleast-2of3, rej-atleast-1of3, acc-before-closed-equal,
  rej-before-open-equal, acc-after-closed-equal, rej-after-open-equal).
  Children decode with the typed owner datum (owner: MultisigScript,
  freezer.ak:9-12), so an undecodable sibling rejects even after a
  deciding child (rej-anyof-malformed-sibling). The redeemer decodes as
  Void (:24; rej-redeemer-not-void) and the datum has exactly two fields
  (:9-12; rej-datum-one-field). Depth is unbounded (acc-depth-five-levels).
- The pinned sundae-yield-v2 snapshot ships no lib/, so the multisig
  semantics are read from the same library's aicone copy
  (lib/sundae/multisig.ak:21-63) and the freezer's compiled blueprint,
  not from a pinned blob (unchanged disclosure). Earlier PARTIAL history
  is in git history.


## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-046-sundaeswap-yield-farming-v2-freezer.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2109] at CU-046-sundaeswap-yield-farming-v2-freezer.abas:18:1 (expected CONST, TYPE, ENUM, CHOICE, FUNCTION, SUB or VALIDATOR, found 'USES').
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-20-or-and.abas (ABA-20), ABA-21-validity-end-fence.abas (ABA-21), ABA-21-validity-start-fence.abas (ABA-21).
- Refused by the open-world frontend: ABA-03-address-field.abas (ABA-03): the Address datum field type is an unknown type (address).

## karda

- Wave 3f (PARTIAL): `PlutusV3.spending[D; `data; logic]` for the freezer validator can_unlock (freezer.ak:21-33). StakeDatum is Constr 0 [owner, data] (freezer.ak:9-12), decoded with the strict two-field codec; owner is walked as a MultisigScript (Signature 0, AllOf 1, AnyOf 2, AtLeast 3, Before 4, After 5, per the freezer's own blueprint plutus.json); data is opaque and never read; the Void redeemer is never read, so any redeemer is accepted. A non-spending purpose has no handler and rejects. The Delegation type (freezer.ak:15-19) and the disabled test scaffold (freezer.ak:36-68) are not policy and are not translated.
- Leaves: Signature is membership of the key hash among the extra signatories; Before is a finite upper bound with hi <= time (closed) or hi < time (open); After is a finite lower bound with lo >= time (closed) or lo > time (open); an infinite bound is False. AllOf, AnyOf and AtLeast count satisfied children in one fold against the required count (all, one, or the carried integer); AllOf [] is True, AnyOf [] is False, AtLeast with a non-positive required is True.
- Disclosed DIFF (fail closed): the source walk is recursive and unbounded, and Karda has no recursion, so the walk is unrolled to four levels (root plus three nested levels, one call site per level). A tree nested five levels deep reaches the leaf-only level at an aggregate node and rejects where the source accepts it (row depth5-tree-beyond-unrolled-bound). The artifact is never weaker than the source on this axis. Missing surface for a bounded-depth-free form: a recursive or fixpoint lambda (or an explicit-stack tree fold) over a decoded Data tree.
- Library provenance: sundae/multisig is outside the pinned blob. Constructor tags and arity come from the pinned blueprint contracts/freezer/plutus.json; the arm semantics come from the vendored aicone multisig.ak:21-63. The snapshot's seventh constructor (Script, with a withdrawals argument) is not in the freezer's blueprint or call (freezer.ak:27-31) and is not rendered: its tag decodes as unknown and rejects.
- Strict child decode: every child of an aggregate node is decoded and evaluated by the fold (no short-circuit), so a malformed sibling after a satisfying AnyOf child aborts here; the source short-circuit behaviour for such a datum is not row-tested (a datum a producer would not build). The same applies to the blueprint version: the pinned script is Plutus V2, the artifact reads the Plutus V3 ScriptContext.
- Time bounds are compared exactly as written (no t+1 normalisation of open bounds); the raw validity interval is decoded, so the open and closed corner rows match the source arms.
- Net relation: 45-row original-shaped battery, 21 original accepts, 24 original rejects, 44 MATCH + 1 disclosed DIFF at default and -O1.

- Datum shape rows (match): the StakeDatum decode is strict. A datum with the wrong tag (tag-1, Constr 1 [Constr, I]), a one-field datum (Constr 0 [Constr]) and a three-field datum (Constr 0 [Constr, I, I]) all reject, matching the source typed decode of StakeDatum (freezer.ak:9-12).

## cardalog

- Wave 3f open-world re-expression (PARTIAL, depth-bounded): the Signature leaf, the Before leaf, the After leaf (non-finite arms rejecting) and the AllOf/AnyOf/AtLeast composites (list.all, list.any, required <= list.count over the datum-carried child list) are rendered for the spending purpose; 44-row battery 15 accept / 27 reject / 2 disclosed fail-closed rows, passing live at default and -O1 with dflt/-O1 agreement.
- Bounded tree depth: the source recurses over a datum-carried tree of unbounded depth; a Horn program must stay statically terminating, so the artifact unrolls the evaluation to three composite levels below the root (owner_d0 .. owner_d3). A composite node nested four or more levels deep has no arm and rejects fail-closed, where the source evaluates it (battery rows 42 and 44: source ACCEPTS, artifact rejects, disclosed). Trees of up to three composite levels match the source on every battery row. Non-spending purposes have no clause and reject (the freezer validator is a spending consumer).
- Compile size: one call site of the next level per unroll level keeps the program linear in the depth (the backend inlines every helper call, so a call per composite arm made it exponential); the program is about 730 KB of UPLC text at default and 1.6 MB at -O1.
- Datum shapes: the spent output is resolved by output reference and its OutputDatum destructured; inline runs directly, hash resolves through the witnessed datums, and a missing datum rejects, as the source datum-decode failure does.
- Owner dispatch is by constructor tag (un_constr_tag) so strict per-arm decodes only run after their tag matched. A tag outside the six wire constructors (0 Signature .. 5 After) finds no arm and rejects here; the source aborts on an unknown constructor (same verdict). Tags follow the pinned blueprint recorded in the cabol sibling's analysis and the repo's Go mirror order.
- Unused Delegation type (freezer.ak:15-19, intended payload of the unread data field) and the commented-out test scaffold (:35-69, compiler-bug TODO) are not translated - not on-chain policy in the pinned file.
- No hex literals fabricated: the source pins no key hash, deadline, or amount.
- Net acceptance relation: equal on trees of up to three composite levels and on non-spending purposes, strictly stronger (reject) on deeper composite owners, never weaker.

Lane uncertainties for the reviewer: sundae/multisig is an unpinned dependency (aiken.lock pins SundaeSwap-finance/aicone at "main", no commit): the composite, Before and After semantics were read from the aicone lib/sundae/multisig.ak at main (satisfied: AllOf list.all, AnyOf list.any, AtLeast required <= list.count, Before/After on the interval bound inclusivity), a later four-argument revision with a seventh Script constructor that the freezer's six-constructor blueprint does not carry; the artifact renders the six blueprint constructors. License recorded exactly as given (unknown). Reviewer stays queued; senior review pending (never self-accepted).

## r31 recorded-gap appendix (lane 90 r31 batch-07)

Datum-carried multisig approval-tree walk: value battery CU-046-sundaeswap-yield-farming-v2-freezer.prefail (CLAIM-NOT-VERIFIED at default
and -O1) proves the gap against the pre-gap form; the converted form
refuses with the located KARD-E2905 unknown-function `MultisigTreeSatisfied` at
check/compile (default and -O1) with no artifact shipped (battery
CU-046-sundaeswap-yield-farming-v2-freezer.json, CLAIM-VERIFIED). No expressible subset admits a transaction
without authorizing an unverified state transition, so no accept path is
retained.
