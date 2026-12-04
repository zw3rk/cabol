# LIMITATIONS — CU-228-scalus-merkle-tree

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Parse/compile not run by this lane (ask forbids parsers/builds/compilers); artifact verified by construction against cabol.md v1.1, LOCK, Phase 8 LD-C3/LD-C4, and accepted prior-wave artifacts; controller's locked-route check pending (accepted-pending-route posture, A6).
- root is a deployment-time VALUE SPACES placeholder, not datum-relocated: datum relocation would let the datum owner retarget the accepted set (trust-model change, CBL-30(3) alternative, CU-085/CU-086 spelling). As shipped the entry accepts nothing short of a computationally infeasible blake2b_256 collision with 32 space bytes (fail closed). — R4-P2 (2026-10-13): the compile-time parameter channel now exists (CBL-41 SCRIPT-PARAMETERS SECTION, R4-P1; values from the `cabol compile --params` deployment sidecar, SUB-PARAM-1) and is the sanctioned spelling for this deployment-configuration placeholder — a sidecar value configures what the policy checks, never what the script IS — exactly the retargeting case the channel is reserved for (datum relocation would let the datum owner retarget the accepted set); ROOT as a declared leading Data binder with the merkle root applied from the sidecar; the accepted artifact keeps its placeholder posture as history (goal §0.7; accepted-row artifacts are byte-frozen this wave — no re-expression).
- Redeemer instantiation Constr 0 [element, proof] is disclosed, not source policy (library takes three explicit arguments); extra redeemer fields beyond the two binds pass the decode — no source-side carrier law to diverge from; short/non-bytestring fields fault the binds at run time, same reject verdict as the source's typed unlift, differing failure mode.
- Recursive merkleUp has no function-definition form (CBL-25); rendered as the bounded PERFORM VARYING walk in MERKLE-UP with WS-carried state; level count derives exactly from LENGTH-BYTES/QUOTIENT-INTEGER so no bound is invented.
- No variable-length PIC exists (CBL-25, CU-086 record); element/proof use nominal-width carriers (CU-087 WS-SER convention) with the whole-value flow documented in-banner.
- No policy leg dropped: every operation of verifyMembership and merkleUp is expressed; net acceptance relation (CBL-28) is neither weaker nor stronger against the source instantiated with the same root, fail-closed as shipped.

Lane uncertainties for the reviewer: Three forms flagged in-banner for senior review per the CU-086/CU-087 pattern: (1) variable PERFORM VARYING bound (WS-LEVELS) — grammar and exercised by accepted CU-087:229/CU-145:452 but not by FC set/LOCK; (2) FUNCTION BLAKE2B-256 — grammar-catalogued, exercised by test/contracts/blaster_append_bytestring_function_theorem_test.cabol:36, not by FC/LOCK; (3) INDEX-BYTES with variable index and SLICE-BYTES with variable start — attested uses show literal indices (variable length only, CU-060:295). Nominal-width carriers WS-ELEMENT/WS-PROOF PIC X(1) rest on the CU-087 WS-SER convention + transform.ml:4159-4170 (#151 binds only VALUE literals) — whole-value flow was read, not executed. Parse/compiler checks were NOT run (ask forbids parsers/builds); controller owns the route check and accepted-pending-route decision.

## pascard
- Lane l88 r27 (batch E5, verified centrally):
- RECORDED GAP: Fail-open (guard-free source-rejecting paths accept); located refusal, no artifact ships
- Honest guard MerkleProofVerifiesAgainstRoot: the membership gate over the redeemer-carried proof against the datum-carried root - malformed proof length aborts (MerkleTree.scala:33), root mismatch aborts (:35); no proof-walk or hash-comparison spelling exists on the surface. [CAP:LOOPS] [CAP:HASH-BLAKE]
- Battery refs: CU-228.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-228.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Whole policy inexpressible: the refused pre-conversion body is the PAS-17 shell-1 skeleton with bare accept — documented fail-open (PAS-19(c), CU-085/CU-086 precedent; evidenced by r27-batteries/CU-228.prefail.json rows reject-malformed-proof, reject-non-member, accept-valid-membership); no artifact ships; net relation: neither stronger nor weaker vs the module itself (it defines no acceptance relation), strictly weaker (accepts a strict superset) vs any validator calling verifyMembership [CAP:HASH-BLAKE] [CAP:LOOPS] [CAP:CONCAT].
- blake2b_256 leaf and per-level parent hashes (source :31, :52-54) untranslated: PAS-13 — only Context.Redeemer.Sha256 is evidenced; grep over all prior-wave pascard artifacts shows blake only in header prose.
- Proof-length check modInteger(proofLen, 33) == BigInt(0) (:33) untranslated: needs mod arithmetic and equality — PAS-15(11) (only >= evidenced).
- merkleUp recursion with if/then/else base case (:42-55, :48) untranslated: PAS-15(7) functions/recursion, PAS-15(5) if/then/else, PAS-15(6) loops.
- Byte builtins lengthOfByteString/indexByteString/sliceByteString/appendByteString (:32, :50-51, :53-54) untranslated: no ByteString type or byte-builtin form — PAS-15(10); CU-086 ByteArray precedent.
- Root equality computedRoot == root (:35) untranslated: equality operator, PAS-15(11).
- Scalus require(condition, message) strings (:33 'MerkleTree: malformed proof length', :35 'MerkleTree: not a member') dropped: no message channel on this surface — PAS-07; CU-227 error-string-drop precedent.
- root/element/proof operands recorded in header prose, not instantiated: no source literals exist; datum/redeemer relocation or a fabricated 64-hex root const would forge an acceptance relation the subset cannot enforce (A7; PAS-21(3) alternative disclosed and dropped in header).
- Parse gate not run (ask bars parsers/compilers/builds; controller verifies per A5/A6); shell-1 forms are route-register (FC00/CU-005/CU-085/CU-089).
- Doc prose (cost 'D + 1 blake2b_256 calls' :16, IMT interleaved-format notes :13-14, :40) recorded as prose, not policy — CU-085 precedent for illustrative source doc.

Lane uncertainties for the reviewer: Subject/purpose: the single export is purpose-agnostic, so I took CU-085/CU-089 (no purpose clause, clauseless shell 1) over the CU-084/086 spending reading; sibling-language lanes may pick spending or a fail-closed posture — controller reconciles per unit (PAS-20; the dropped relocation/instantiation alternative and its reason are disclosed in the header). Posture: whole policy inexpressible, so per PAS-19 review sets the posture; artifact records the accepted cross-repo pascard precedent (CU-085/CU-089, no pre-W5 same-repo precedent; bare accept, documented fail-open) with the net-relation sentence. Parse gate NOT run (ask bars parsers/compilers/builds): the shell-1 body is route-register and diff-verified byte-identical to accepted CU-085's shell modulo program name — expected to parse; controller verifies (A5/A6).

- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-228-scalus-merkle-tree agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 99 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Inputs projection the policy needs (DIM ProofInputs AS Integer = Ctx.Inputs); the gap is membership (blake2b_256, bytestring ops, merkleUp walk) per the line-1 header guard.
- Hashing: blake2b_256 (:31,:52-54) unspellable (SHA2_256 spells, probe
ABA-20-sha2-ok.abas; other crypto predicates are pre-lock, ABA-20; CU-086 record).
- Byte-string primitives: lengthOfByteString/indexByteString/sliceByteString/appendByteString (:32,:50-51,:53-54) have no surface spelling — ByteString spells as a type with CONST literals (probe ABA-16-const-bytes.abas), but no length read, indexing, slicing, or append primitive exists.
- Iteration/recursion: merkleUp is a tail-recursive function (:42-55); general recursion refuses (E2230, probe ABA-20-recursion.abas) and general iteration refuses (ABA-13, pinned by ABA-13-foreach.abas which refuses [ABAS-A4G-UNSUPPORTED-BODY] on an otherwise-sanctioned body) -- named non-recursive FUNCTIONs spell (verified compiling on this base, probe ABA-20-function-ok.abas) but cannot spell the data-derived trip count (proof length), so constant-bound unrolling cannot spell it either. The source's val bindings (:31,:32,:34) need LET-like named intermediates in CONTEXT arms, where only REQUIRE legs are admitted (pinned by ABA-20-let.abas which refuses [ABAS-CTX-CORE]); legacy-body LET exists but not in arms — the arm-LET is the missing form, not FUNCTION.
- Mod-33 length gate (:33): needs a bytestring length read, unattested on the surface (the modulus spells
— MOD, probe ABA-20-int-mod.abas, but there is no length to feed it).
- Root equality (:35): scalar = spells (probe ABA-20-keyhash-eq.abas); moot here
— neither side is computable (CU-085 record).
- Parameters root/element/proof: caller-supplied per-call arguments (PARAMETERs
spell, probe ABA-13-foreach-ok.abas, but these are not deploy-time instance); recorded, not relocated to a datum — relocation would be a trust-model change (ABA-24(3); CU-063/CU-085 posture); untyped string consts fail typed use positions (E2207); typed PaymentKeyHash
consts compile (probe ABA-20-keyhash-eq.abas) but do not cover these byte-string
fields. Policy/token-name string literals likewise have no spelling (pinned by ABA-16-const-key.abas which refuses [ABAS-E2255]: "policy and token names carry no literal spelling on this surface").
- No USES schema declared: the library is datum-agnostic; a stand-in schema would fabricate a construct with no source counterpart (ABA-03).
- Posture record (ABA-22 rung b): the row's only on-chain behavior (membership verification) is written as a disclosed REJECT. The source's verifyMembership accepted set is exactly the cases where the proof walk recomputes the root (zero-length proof included; record, not a claim). This unit ships no artifact (see RECORDED GAP above); no net relation is claimed.
- Whole policy inexpressible: the row's only on-chain behavior (membership verification) renders as one disclosed REJECT — 'merkle tree membership cannot be verified on this surface' (ABA-22/CU-017 wording pattern).
- Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 99; no artifact ships (see RECORDED GAP above).

Lane uncertainties for the reviewer: Row subject follows the CU-085 library disposition (consumer-side spending integration point, purpose token 'spending'); sibling W5 lanes may record 'none (library module)' — the CU-085 adabasic/karda divergence — controller reconciles per unit. The net-relation sentence spells the empty-proof corner explicitly (length 0 passes mod-33; root must equal blake2b_256(element)), derived from source :33-34,:48 by reading, not from an executed run. The root-equality pin rests on probe ABA-20-keyhash-eq.abas (scalar = compiles); neither side here is computable, not an authority statement. Check/compile probes run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 99; no artifact ships. Reviewer token left 'queued' per ABA-24(1).

## karda

- blake2b_256 leaf/parent hashing (source:31,53-54) unspellable — no hashing facility in the locked sanctioned set; walk kept as contract, computed root relocated to a parameter.
- lengthOfByteString/indexByteString/sliceByteString/appendByteString (source:32,50,51,53-54) unspellable — no bytestring forms attested on the locked surface; proof structure kept as contract. — R4BS sharpening (2026-10-13, lane R4BS): the byte views landed on the locked route (bytes[`concat(x;y)] / bytes[`slice(x;from;to)] / bytes[`len(x)] / bytes[`at(x;i)] / bytes[`int(x)] big-endian decode, over declared bytes-shaped datum fields — KRD-34 proposal); all four named builtins landed as the byte views (len/at/slice/concat); the row still blocks on the library-only module form plus blake2b_256. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- modInteger proof-length alignment (source:33) unspellable — no modulo; remainder relocated to a parameter.
- merkleUp direction branch (source:52-54) and self-recursion (source:48,55) unspellable — branching barred (KRD-07), recursion unattested (KRD-13).
- No entry registered (no-export, KRD-17): source declares no validator/datum/purpose; a spendingValidator registration would fabricate an entry plus a required-Just datum (KRD-15(3)).
- Element parameter drops from the rendered decision — without hashing the leaf never enters a comparison (disclosed relocation deviation).
- Source require messages ('malformed proof length', 'not a member') have no combinator require to carry them; recorded in comments.
- dune karda syntax route not run by this lane (ask forbids parsers/compilers); controller owns route verification — accepted-pending-route per A6.

Lane uncertainties for the reviewer: Purpose token 'none (library module)' follows CU-085 karda, the only purposeless-library karda precedent; sibling W5 lanes may record different tokens — controller reconciles per unit (KRD-18; CU-085 LIMITATIONS records this same divergence). Syntax route NOT run: the ask forbids parsers/compilers; artifact is accepted-pending-route per A6 (style-guide verification note: the base-commit route rejects the locked surface anyway). base-commit 2c2700dc… copied from accepted prior-wave headers (CU-085/086/087/088, CU-063/159) — no git commands available to this lane to confirm. The no-hashing/no-bytestring-forms claim rests on session greps over the accepted .karda corpus (143 blake/sha/keccak mentions, all inside comments; 0 lengthOf/indexByte/sliceByte/appendByte code hits), not a parser guarantee. Scalar-& idiom rests on the W4 CU-088 attestation.

## cardalog

- blake2b_256 hashing unexpressible: no hash facility on any .clog surface (sweep of 108 accepted artifacts' code lines: zero blake/keccak)
- lengthOfByteString/indexByteString/sliceByteString/appendByteString unexpressible: no bytestring length/index/slice/append forms attested
- mod-33 proof-length gate unexpressible: no modulo, no arithmetic relation, equality/unification in zero accepted code lines
- merkleUp recursion unexpressible: unrestricted recursion excluded (CLG-15); traversal_bound/2 bounds imported relations, not hand-written walks
- direction branch unexpressible: if-then-else excluded (CLG-08); alternative clauses cannot recover gapped derivation legs
- root equality unexpressible: no computable left side once hash/walk are gapped
- require message strings (source :33,:35) dropped: no message channel (CU-227 precedent)
- no purpose rendered: source declares none; fabricating spending/minting narrowing refused (CU-227 no-purpose-swap rule)
- divergence from CU-084/085/086 cardalog shell posture and from all three sibling lanes disclosed in header for controller reconciliation
- parser/compiler route NOT run (ask forbids; controller verifies): accepted-pending-route per A6, HARNESS.md baseline 2026-09-22

Lane uncertainties for the reviewer: 1. Posture judgment: the ask's precedent line names the CU-084/085/086/087 same-repo posture, whose cardalog form is an accept-every-spending-context shell; I refused it on its own recorded rationale (those modules impose no concrete policy of their own — this one's algorithm is concrete and inline) and followed the cardalog family's whole-policy reject-all precedent (CU-104/CU-108/CU-227) as CLG-17(c) forbids fail-open for a policy whose whole point is rejection. Reviewer may prefer no-export (the karda sibling's reading) — both are CLG-17-permitted; my reasons for export+no-clause are in the header. 2. Sibling lanes diverge (adabasic always-reject spending, karda no-export, pascard bare-accept); disclosed for CLG-18 controller reconciliation. 3. coverage.jsonl was not found in the campaign tree; lane id w5-cu-0228-cardalog follows the accepted W5 cardalog convention (w5-cu-0143-cardalog et al.). 4. Depth-0 membership (empty proof, root=blake2b_256(element)) is my reading of source :33-34,:48 — corroborated by the adabasic sibling's independent statement.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: a LIBRARY-ONLY module (the source defines no endpoint of its own; its check lives inside consumer validators that call verifyMembership): the locked four-part module form requires exactly one purpose combinator and an explicit export (KRD-03, KRD-05), so any registration would fabricate an entry the source does not have.
- Unblocks at: a queued controller decision — a sanctioned library-module form (a recognized no-endpoint module kind), not any current stage.
- Net acceptance relation: no entry is registered — the artifact accepts nothing and rejects nothing.
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused — KARD-E2832 at the module span, 'this artifact applies none' (KRD-17 no-export posture). Blocking form (unchanged): a LIBRARY-ONLY module (the source defines no endpoint of its own; its check lives inside consumer validators that call verifyMembership): the locked four-part module form requires exactly one purpose combinator and an explicit export (KRD-03, KRD-05); the walk additionally needs blake2b_256 and a modulo form (KRD-12/arith classes). Unblocks at a queued controller decision (a sanctioned library-module form) plus the crypto/arith classes. R4-P2 parameterization finding: the census bullets' 'relocated to a parameter' records (computed root, proof-length remainder) are lambda-binder relocations — the recorded inputs-by-parameter deviation idiom — NOT compile-time deployment parameters, so the KRD-29 channel has no subject on this row.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 (KARD-E2832 at the module span (this artifact applies none); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).
