# LIMITATIONS — CU-229-scalus-merkle-patricia-forestry

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

The source is a library. The spending harness pins its expected 32-byte
root with the `FORESTRY-ROOT` script parameter. The sidecar selects the
empty tree. With this root, non-membership and insertion can succeed.
The other three operations require an existing key. Tests on the empty
tree cannot demonstrate successful membership, deletion or update.

The harness checks the source's five operation gates. It computes the
new state root on insertion, deletion and update, but the verdict does
not expose that value. The library's standalone `empty` constructor
and `isEmpty` query have no spending gate.

The walk uses the including half of the combined traversal for
membership. It rejects more than 256 steps or a skip above 256, which bounds
the implementation beyond the 64 nibbles in a valid key digest.
Malformed carriers and invalid offsets can fail during decoding or a
byte read. The tests compare verdicts, without distinguishing the
point of failure.

## pascard

- FAITHFUL (lane w4c, 2026-12-11): the open-world PasCard artifact renders
  the library's including decision exactly (verifyMembership/has,
  MerklePatriciaForestry.scala:51-59), value-proven on the 16-row battery
  r37-batteries/CU-229.json (6 accepts, 10 rejects, default and -O1,
  pinned pluc), from the CU-228 harness precedent: a spending validator
  whose redeemer carries (root, key, value, proof) and whose spent datum
  is unread; a non-spending purpose fails closed at the dispatch tag
  (row rej-non-spending-purpose). Empty-proof base (rows acc-empty-proof,
  rej-empty-proof-wrong-root; MerklePatriciaForestry.scala:125-126),
  Fork sparseMerkle16 wrap with the branch/neighbor nibble guard (rows
  acc-fork-two-leaf, acc-deep-skip-fork, rej-fork-nibble-collision,
  rej-skip-tampered; :135-138, :172-192), Leaf-to-Fork conversion (rows
  acc-leaf-step, rej-leaf-value-tampered; :140-148), Branch merkle16 over
  the four neighbor slices (rows acc-branch-step,
  rej-branch-neighbors-tampered; :150-170), and multi-step cursor
  advance with leaf-to-root wrapping (rows acc-two-step-branch-fork,
  rej-truncated-proof; :128-148) are each decided as pinned.
- insert/delete/update return new roots and the doCombined family
  (:201-308) computes the excluding root those exports require against;
  neither is a transaction acceptance relation, so the harness renders
  the including decision only (rows acc-fork-two-leaf,
  acc-two-step-branch-fork). NullHash2/4/8 sparse-fill constants are the
  Merkling.scala:17-22 literals.
- The spending-script datum is a harness stand-in datum: every battery row carries the unit datum Constr 0 [], so the (0, 0) row shape is disclosed and grounded here under the consumed-subset stand-in convention.
  The case class is MerklePatriciaForestry(root) (MerklePatriciaForestry.scala:13).
- No disclosed difference remains on the battery rows: every row matches
  the source verdict derived by the independent Python transcription, so
  the claim is FAITHFUL. The retired locked-surface refusal is
  superseded history.

## adabasic

- RECORDED-GAP (Wave 3a, ADDENDUM 13(3) re-verification against the open-world frontend): this unit ships no artifact. The checked-in CU-229-scalus-merkle-patricia-forestry.abas is the retired v0.1.0 closed-world spelling; check and compile (default and -O1) refuse it with [ABAS-E2107] at CU-229-scalus-merkle-patricia-forestry.abas:21:5 ('SPENDING' is not a statement: assign with 'SPENDING = expr' or invoke a SUB with CALL SPENDING(...)).
- The unit has not been re-expressed in open-world Structured BASIC, so nothing is accepted, rejected, or fail-closed by it. The v0.1.0 capability-gap claims that used to be recorded here described the retired surface and are withdrawn; they are not evidence about the open-world surface.
- Open-world surface pins relevant to a re-expression (each compiles at default and -O1): ABA-13-foreach-ok.abas (ABA-13), ABA-16-const-bytes.abas (ABA-16), ABA-20-function-ctx.abas (ABA-20), ABA-20-function-ok.abas (ABA-20), ABA-20-let-arith.abas (ABA-20), ABA-20-sha2-ok.abas (ABA-20).

## karda

- No blake2b_256 hashing facility on the locked surface — all root derivations kept as contract; computed roots arrive by parameter (survey: 161 grep hits in accepted karda artifacts, 0 as code).
- No byte-string length/index/slice/append/cons forms (lengthOfByteString/sliceByteString/appendByteString/consByteString/indexByteString) — root byte length and 32-byte halves arrive by parameter. — R4BS sharpening (2026-10-13, lane R4BS): the byte views landed on the locked route (bytes[`concat(x;y)] / bytes[`slice(x;from;to)] / bytes[`len(x)] / bytes[`at(x;i)] / bytes[`int(x)] big-endian decode, over declared bytes-shaped datum fields — KRD-34 proposal); length/index/slice/append landed as the byte views; cons (single-byte prepending, no byte-literal operand) has no spelling, and the row still blocks on the library-only module form. The recorded decision stands as history (goal §0.7); no artifact byte changes.
- No recursion/loop/fold and no in-policy branching (KRD-07/13) — the doIncluding/doCombined proof walk and ProofStep dispatch cannot be spelled; kept as contract.
- Neighbor/ProofStep FromData/ToData wire types have no constrType spelling (single-constructor limit; ByteString/BigInt field types unattested) — KRD-15 gap recorded, fields by parameter.
- No byte-sequence literal spelling (KRD-12, authority lines 1281-1282) — NullHash arrives by parameter in isEmpty.
- Library row: no entry registered (KRD-17 no-export); artifact admits nothing on-chain; net relation vs source 'neither weaker nor stronger'.
- Checker not run per lane law (no builds/parsers); artifact is accepted-pending-route per A6/HARNESS.md surface-baseline caveat, pending the wave integration gate.

Lane uncertainties for the reviewer: Reviewer field left 'queued' per KRD-19(1); senior review pending. Lane id 'w5-cu-0229-karda' follows the same-wave CU-228 header convention; KRD-19(2)'s 'wave-<unit-slug>-karda' spelling differs — controller may normalize at reconciliation. The kernel count (4) is my selection of the source's decision legs; isEmpty and digestRootWellFormed are thin predicates kept for faithfulness — a reviewer could argue for folding them into comments, but CU-085/088 precedent favors rendering each distinct source decision as code. The code-vs-comment survey (161 hits, 0 as code over 109 artifacts) is reproducible but run only this session.

## cardalog

- Whole policy inexpressible: no blake2b_256, bytestring builtins, arithmetic/equality relations, unrestricted recursion, if-then-else, or Data-schema proof walk on the locked surface — recorded as CLG-15 gaps, never silenced.
- Reject-all entry is strictly stronger than the source and MUST NOT be deployed in its place as a functioning trie gate (stated in header).
- Insert/delete/update state returns are not representable (Horn predicates are boolean) — recorded, not translated.
- Require message strings have no message channel — recorded in header prose (CU-227 precedent).
- No datum module, traversal_bound, LD-D3 directives, or redeemer tag facts — each omission disclosed in Skeleton notes with its LD-D2/CLG rationale.
- Sibling divergence vs pascard (documented fail-open, no reject channel on that surface) disclosed for controller reconciliation; cardalog takes reject-all because LD-D1 provides the fail-closed spelling.
- Did not run the campaign check route (work order forbids builds/parsers/compilers); locked fixture itself fails today's route per HARNESS.md baseline 2026-09-22.

Lane uncertainties for the reviewer: 1. Lane id written w5-cu-0229-cardalog to match coverage.jsonl's accepted cardalog format and the direct CU-228 sibling; the concurrent pascard sibling used wave-cu-0229-pascard — controller may normalize at integration (one header token). 2. Entry atom forestry_verify/1 is my naming for the whole gate family (name-independent per the authority boundary gate); a reviewer may prefer the source's verify_membership. 3. LIMITATIONS.md/SOURCE.md/VERIFICATION.md were NOT written: the work order restricts me to one artifact file, so all gap/posture records are inlined in the % header (same-wave CU-228 practice); CU-227-style sidecar .md files are controller integration products. 4. Only the pascard sibling existed at writing time; other CU-229 language lanes are concurrent and unseen. 5. Merkling.scala is cited for facts only (sibling-citation practice), hash-recorded bc89972a… but outside the pinned path. 6. Route check NOT run per work order (no builds/parsers/compilers); artifact is accepted-pending-route per A6.

## karda — R1 K1 residual disposition (2026-10-07, lane K1)

- Terminal state: recorded-gap. The artifact stays refused — `KARD-E2832` at
  the module span ("this artifact applies none") — and the refusal is CORRECT
  under the register: the no-export posture records a gap in LIMITATIONS, it
  does not check green (KRD-17; KRD-22's DON'T). No part of the artifact was
  rewritten to force a route pass.
- Sharpened blocking form: a LIBRARY-ONLY module (the source declares no validator or script purpose of its own; its checks live inside consumer validators): the locked four-part module form requires exactly one purpose combinator and an explicit export (KRD-03, KRD-05), so any registration would fabricate an entry the source does not have.
- Unblocks at: a queued controller decision — a sanctioned library-module form (a recognized no-endpoint module kind), not any current stage.
- Net acceptance relation: no entry is registered — the artifact accepts nothing and rejects nothing.
- Route evidence: `dune exec karda -- check <artifact>` exits 1 with
  `KARD-E2832 line 1, column 1-line 1, column 1` (re-run 2026-10-07 on branch
  family/k1-res01); artifact bytes unchanged by lane K1. The posture is
  regression-pinned by `test/karda/test_k1_no_export_postures.ml`.

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=3 accepts=0/0 rejects=3/3 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-229-scalus-merkle-patricia-forestry_battery.py.
- Disclosure: library with no validator entry; source accepts nothing on-chain; artifact matches; no honored accept exists
