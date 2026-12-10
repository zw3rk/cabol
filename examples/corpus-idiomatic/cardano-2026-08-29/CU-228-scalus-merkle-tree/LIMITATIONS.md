# LIMITATIONS — CU-228-scalus-merkle-tree

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- Parse/compile not run by this lane (ask forbids parsers/builds/compilers); artifact verified by construction against cabol.md v1.1, LOCK, Phase 8 LD-C3/LD-C4, and accepted prior-wave artifacts; controller's locked-route check pending (accepted-pending-route posture, A6).
- root is the SCRIPT-PARAMETERS entry ROOT (CBL-41; the source class is constructed with its root): supplied at compile time from CU-228-scalus-merkle-tree.params.json (a 32-byte ByteString), never from the datum (datum relocation would let the datum owner retarget the accepted set). Wave 3f Stage-A retired the earlier VALUE SPACES placeholder.
- Redeemer instantiation Constr 0 [element, proof] is disclosed, not source policy (library takes three explicit arguments); extra redeemer fields beyond the two binds pass the decode — no source-side carrier law to diverge from; short/non-bytestring fields fault the binds at run time, same reject verdict as the source's typed unlift, differing failure mode.
- Recursive merkleUp has no function-definition form (CBL-25); rendered as the bounded PERFORM VARYING walk in MERKLE-UP with WS-carried state; level count derives exactly from LENGTH-BYTES/QUOTIENT-INTEGER so no bound is invented.
- No variable-length PIC exists (CBL-25, CU-086 record); element/proof use nominal-width carriers (CU-087 WS-SER convention) with the whole-value flow documented in-banner.
- No policy leg dropped: every operation of verifyMembership and merkleUp is expressed; net acceptance relation (CBL-28): exact against the source instantiated with the sidecar root.

Lane uncertainties for the reviewer: Three forms flagged in-banner for senior review per the CU-086/CU-087 pattern: (1) variable PERFORM VARYING bound (WS-LEVELS) — grammar and exercised by accepted CU-087:229/CU-145:452 but not by FC set/LOCK; (2) FUNCTION BLAKE2B-256 — grammar-catalogued, exercised by test/contracts/blaster_append_bytestring_function_theorem_test.cabol:36, not by FC/LOCK; (3) INDEX-BYTES with variable index and SLICE-BYTES with variable start — attested uses show literal indices (variable length only, CU-060:295). Nominal-width carriers WS-ELEMENT/WS-PROOF PIC X(1) rest on the CU-087 WS-SER convention + transform.ml:4159-4170 (#151 binds only VALUE literals) — whole-value flow was read, not executed. Parse/compiler checks were NOT run (ask forbids parsers/builds); controller owns the route check and accepted-pending-route decision.

- Wave 3f Stage-A (2026-12-09): root relocated to SCRIPT-PARAMETERS ROOT; compiled at default (O3) and -O1; the flagged variable-index/variable-start byte reads and the variable PERFORM VARYING bound are now exercised by an 11-row wire battery (2-level instance root; ACCEPT on the valid 2-level proof and on a non-zero direction byte; REJECT on each flipped direction, wrong element, short proof, empty proof, malformed length, tampered sibling, non-Constr redeemer, minting purpose). Class FAITHFUL.

## pascard
- Lane w3f (2026-12-09): FAITHFUL. The w3f rewrite restores every guard of verifyMembership/merkleUp through the unlocked surface: the leaf hash is Blake2b_256(Element) (:31, rows acc-depth-1-left, acc-depth-0-empty); the malformed-proof fence is ProofLen mod 33 = 0 (:33, rows rej-malformed-length-34, rej-malformed-length-1); the walk is the bounded for-to loop over Depth = ProofLen div 33 levels reading ByteAt(Proof, I * 33) for the direction (:50, rows acc-depth-1-left with direction 0 and acc-depth-1-right with direction 7) and Slice(I * 33 + 1, 32, Proof) for the sibling (:51), forming Blake2b_256(Append(...)) parents in source order (:52-54, rows acc-depth-2-mixed, rej-swapped-direction); the depth-0 base case (:48) holds exactly when the leaf hash equals the root (rows acc-depth-0-empty, rej-depth-0-mismatch); the final root equality Acc = Root (:35) rejects wrong roots and wrong elements (rows rej-wrong-root, rej-wrong-element). A malformed redeemer fails the strict Constr 0 triple decode and rejects (row rej-malformed-redeemer). The spending shell is harness for the purpose-agnostic library export: non-Spending purposes fail closed at the dispatch tag (row rej-non-spending-purpose). The require message strings (:33, :35) still have no message channel and abort silently (CU-227 error-string-drop precedent, no verdict effect).
- Battery refs: r37-batteries/CU-228.json (12 rows: 4 accepts, 8 rejects; runner reports CLAIM-VERIFIED FAITHFUL at default and -O1).
- superseded: the r27 refusal battery and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-228.json above.
- The spending-script datum is a harness stand-in datum: every battery row carries the unit datum Constr 0 [] (MerkleTree.scala:30 declares no datum; the library export takes root, element and proof as function arguments, never a ledger datum), so the (0, 0) row shape is disclosed and grounded here.
## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-228-scalus-merkle-tree.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2107] at CU-228-scalus-merkle-tree.abas:21:5 ('SPENDING' is not a statement: assign with 'SPENDING = expr' or invoke a SUB with CALL SPENDING(...)).
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-13-foreach-ok.abas (ABA-13), ABA-16-const-bytes.abas (ABA-16), ABA-20-function-ok.abas (ABA-20), ABA-20-infile-type.abas (ABA-20), ABA-20-int-mod.abas (ABA-20), ABA-20-keyhash-eq.abas (ABA-20), ABA-20-let-arith.abas (ABA-20), ABA-20-sha2-ok.abas (ABA-20).

## karda

- Wave 3f (FAITHFUL, 2026-12-09): the Scalus MerkleTree library object (MerkleTree.scala:18-56) has no validator, datum, redeemer or purpose of its own, so the unit instantiates its one public function verifyMembership(root, element, proof) (:30-36) as `PlutusV3.spending[MP; member]`. The expected root (:30) is the script parameter `root` (`PlutusV3.param[`bytes]`) bound from the sidecar r36-batteries/CU-228-scalus-merkle-tree.params.json; the element and the proof are the redeemer Constr 0 [element, proof] (two byte strings, an instantiation choice since the source takes three explicit arguments); the datum is unread. A non-spending purpose has no handler and rejects.
- Both require legs are stated (:33, :35): the proof length must be a multiple of 33 (`33 ! n`, modInteger(proofLen, 33) == 0) and the computed root must equal the expected root. merkleUp (:42-55) is `PlutusV3.forRange[0; levels; 4096; leafHash; ...]` with levels = proofLen / 33 (`n % 33`): per level the direction byte is read at offset 33 i (`PlutusV3.at`, :50), the 32-byte sibling after it (`PlutusV3.slice`, :51), and the parent is blake2b_256(hash , sibling) for direction 0, blake2b_256(sibling , hash) for every other byte (:52-54). The leaf hash is blake2b_256(element) (:31); an empty proof returns it unchanged (:48).
- Source properties the battery pins: any non-zero direction byte takes the sibling-first branch; there is no leaf/node domain separation, so the concatenation of two child hashes is a valid element for the node it hashes to (row accept-internal-node-as-element); a proof one level short or one level long, a flipped direction, a tampered sibling and every length that is not a multiple of 33 reject.
- Stated limit: the source recursion is unbounded; the static fold bound is 4096 levels (a 135 KB proof, far beyond any transaction), and a deeper proof fails the script (fail-closed, no row feeds one). Require messages have no output channel and are dropped. The redeemer carrier shape (Constr 0 [element, proof]) is an instantiation choice, not a source type; wrong carrier shapes reject (decoding is strict family-wide).
- Net acceptance relation: 28-row original-shaped battery, 10 original accepts, 18 original rejects, 28 MATCH + 0 disclosed DIFFs. Claim: FAITHFUL.
- (retired form, superseded w3f) the earlier locked-surface record (no-export posture, KARD-E2832 refusal, hashing/bytestring/modulo/recursion unspellable, parameter-relocated derived quantities) described the retired surface and is withdrawn; the R1 K1 and R4-P2 residual-disposition sections below are historical.

## cardalog

- Wave 3f (FAITHFUL on the corpus harness): merkleUp (MerkleTree.scala:42-55) is rendered as the accumulating bounded fold foldl_between/5 over the proof levels (one EForRange; the step predicate is emitted once). The hash chain is the accumulator, exactly merkleUp's `hash` argument; no unrolling, so the former 16-level cap is gone (battery row 18, a valid depth-17 proof, now ACCEPTS like the source).
- Residual static bound, ledger-unreachable: the fold has the backend cap of 4096 levels (a 135,168-byte proof). A redeemer that large exceeds the 16,384-byte maximum transaction size, so every proof a script can receive (at most 496 levels) is walked in full; battery rows cover depth 0, 1, 3, 16, 17, 100 and 496. A proof wider than the cap would fail closed at run time where the source would keep recursing. No battery row differs from the source.
- Harness, not the original: the library has no validator entry, so the datum (root bytes) and redeemer (Constr 0 [element, proof]) wire is the corpus harness convention for verifyMembership(root, element, proof) (:30-36). The harness verdict is verifyMembership returning Unit.
- require message strings (source :33,:35) are not carried: a failed require is a rejection, as on every CardaLog artifact.
- 27-row battery (11 accept, 16 reject), live at default and -O1 with agreement.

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
