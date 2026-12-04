# LIMITATIONS — CU-229-scalus-merkle-patricia-forestry

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- D2 Case 3 depth gate (BE-UPLC-DEPTH): the unit is recorded `uncompilable` — the compile runs through CPS/optimization but the backend refuses with located BE-UPLC-DEPTH (measured program nesting depth 1330 exceeds the pinned evaluator limit 1024 after O3 + rescue shaping; src/backend/compile.ml depth_limit_diagnostic), so no artifact ships. The refusal is fail-closed and genuine (re-proven by `check_cabol_corpus_records.py --cabol`, CABOL-CR-012). Ledger follows the CU-063/CU-085 pattern: `uncompilable` names the refusing gate with empty battery rows and class RECORDED GAP. Depth relief is compiler-side work (optimizer/rescue shaping), not a fixture edit.
- Returned new state root (insert/delete/update, source 78/90/104) has no value-returning form (CBL-25): computed exactly into WS-NEW-ROOT and unconsumed at the boundary; consumption is deployment-side (no output-datum check fabricated, A2).
- isEmpty (48) and empty (107) dropped: pure query/constructor with no acceptance effect.
- Recursion (doIncluding/doCombined/nibbles/merkle*/sparseMerkle*) has no subroutine form (CBL-25): rendered as a bounded table fold plus paragraph climbs; membership is taken from the combined walk's including half (byte-equal, banner argument flagged for review).
- Declared walk bounds WS-MAX-STEPS=256 / WS-MAX-SKIP=256 are artifact bounds, not source policy; beyond them the artifact rejects (never truncates) - strictly stronger, and unreachable for well-formed proofs over a 256-nibble blake2b_256 path.
- Failure-mode corners: malformed redeemer fields fault the typed binds; a short Branch neighbors string faults SLICE-BYTES; a negative skip passes the decode and faults at the first out-of-range byte read - same reject verdicts as the source's traps, different mechanism.
- Null-hash constants are derived at entry (REPLICATE-BYTE plus three blake2b_256 doublings, per the source's own derivation comment Merkling.scala 15-16) instead of precomputed hex literals: cost-only difference; a 64-hex-digit literal does not fit fixed Area-B columns.
- Net acceptance relation (CBL-28): neither weaker nor stronger on well-shaped proofs within the declared bounds; stronger at the bound corners; equal at the fault corners; as shipped (WS-ROOT = SPACES) it accepts nothing until the deployer substitutes the root.

Lane uncertainties for the reviewer: Parser acceptance NOT run (L-4; controller verifies). Flagged for review in the banner: (1) CONS-BYTES and REPLICATE-BYTE are compiler-registered (transform_expr.ml 1172-1173, 1203-1204, read this session) but absent from the GRAMMAR section 6 catalogue and corpus-unattested; (2) SLICE-BYTES(0,0,str) as empty-bytestring seed; (3) variable-index INDEX-BYTES / variable-start SLICE-BYTES; (4) the OCCURS 256 TIMES work table; (5) the five-target EVALUATE MATCHING bind (attested max two, CU-111); (6) the including-via-combined equivalence claim. Static checks I ran on the artifact: IF/END-IF 43/43, EVALUATE/END-EVALUATE 2/2, PERFORM VARYING/END-PERFORM 4/4 balanced; all 16 PERFORM paragraph targets defined; all 10 CALL RETURNING targets plain fields; every referenced WS field declared; no tabs, no C-family operators, no code line over 72 columns; header 12 A1 keys single-line in order. Evidence for every attestation cited in the banner was read this session (CU-228/CU-060/CU-087/CU-085/CU-111 artifacts, FC03/FC06, grammar, transform_expr.ml/transform.ml).

## pascard
- Lane l88 r27 (batch E5, verified centrally):
- RECORDED GAP: Fail-open (guard-free source-rejecting paths accept); located refusal, no artifact ships
- Honest guard ForestryProofVerifiesAgainstRoot: the root/length/proof gates (MerklePatriciaForestry.scala:56-59, :66, :77, :89, :100-103, :112); no nibble-walk or hash-comparison spelling exists on the surface. [CAP:HASH-BLAKE] [CAP:LOOPS]
- Battery refs: CU-229.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-229.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).

- Source declares validator/datum/redeemer never -> artifact is the program skeleton alone, without a purpose clause (PAS-20 subject choice, dropped alternative disclosed in header).
- PAS-15(10): no ByteString type or byte-builtins (appendByteString/sliceByteString/consByteString/indexByteString/lengthOfByteString) -> all trie byte surgery untranslatable
- PAS-13: blake2b_256 outside the one evidenced hash family (only Context.Redeemer.Sha256)
- PAS-15(7)/(3)/(6): functions/recursion, constructor-payload data variants, list iteration -> doIncluding/doCombined proof traversals untranslatable
- PAS-15(5): if/then/else on skip==0 in doCombined last-step arms
- PAS-15(11): arithmetic and equality/inequality operators (cursor math, root==root gates, branch!=neighbor.nibble, length==32)
- PAS-07/PAS-15(4): require(condition, message) strings have no message channel and no reject exists -> source error strings dropped, silent abort (CU-227 precedent)
- PAS-19(c): bare accept documented fail-open; net relation: neither stronger nor weaker vs the library, strictly weaker vs any validator built on it (header)
- Merkling.scala dependency (NullHash/combine/nibble/nibbles/suffix/merkle16/sparseMerkle16) lies outside the pinned path and is not translated (CU-085 utils.ak precedent)

Lane uncertainties for the reviewer: Parse gate NOT run — the ask forbids parsers/builds; the controller verifies at the wave gate. Shell 1 is the route-register shape expected to parse (PAS-17(1) parse-gate note; same shell as accepted CU-228). Merkling.scala was read only for header-prose accuracy; it is not the pinned source of this row and its bytes were not hash-verified. No per-lane work order was provided in the ask: base-commit (2c2700dc…) was taken from the campaign coverage baseline rows, and the lane id wave-cu-0229-pascard from PAS-21(2) plus the same-wave sibling CU-228 header — both consistent, but controller should confirm at reconciliation.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: no checks (purpose-gated accept-all). Verdict battery pairs-2.json CU-229-scalus-merkle-patricia-forestry agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 9 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): this unit ships no artifact. Check and compile (default and -O1) refuse with [ABAS-E2279] at line 130 ("initialized DIM has no checked lowering for this shape").
- Diagnostic-vs-capability: the diagnostic refuses the Ctx.Inputs projection the policy needs (DIM TrieInputs AS Integer = Ctx.Inputs); the gap is the proof walks (hash/bytestring ops, equality, recursion) per the line-1 header guard.
- Bounded loops and named FUNCTIONs spell (probes ABA-13-foreach-ok.abas, ABA-20-function-ok.abas) but cannot carry the proof walk (doIncluding :119-148, doCombined :201-268); general iteration and recursion refuse (refusing probes ABA-13-foreach.abas, ABA-20-recursion.abas); trip count is data-derived so no bounded unrolling applies.
- No hash or bytestring builtin spelling: blake2b_256, lengthOfByteString, sliceByteString, appendByteString, consByteString unspellable (ABA-20; the CU-086 record).
- No constant-literal spelling for bytestrings: NullHash, roots, and neighbor hashes cannot be carried (FAM-2, ABA-16).
- No in-file types: Neighbor record, ProofStep enum, and List.Nil/List.Cons destructuring unspellable (ABA-20; SELECT CASE covers only the bare REDEEMER, ABA-12).
- No equality/inequality or integer arithmetic attested on the surface (fixture attests >= and IN only; CU-085 record): root equalities (:52,:57,:66,:77,:89,:101), nibble-collision requires (:182,:303), and cursor math (:131,:136,:141) unspellable.
- Caller parameters recorded, not relocated to a datum — would be a trust-model change (ABA-24); no placeholder-const alternative exists on this surface.
- Check/compile run lane 99 r27 (check, compile default, compile -O1): all refuse with [ABAS-E2279] at line 130; no artifact ships (see RECORDED GAP above).
- SOURCE.md/LIMITATIONS.md/VERIFICATION.md not written (lane one-file mandate; VERIFICATION.md is controller-owned per template §6).

Lane uncertainties for the reviewer: (1) Validator name VerifyProof is my choice to cover the membership/non-membership/insert/delete/update umbrella; sibling CU-228 used VerifyMembership — reviewer may prefer that. (2) Header purpose is annotated 'spending (source: library object, no script purpose of its own)' following the CU-228 precedent, since the units.jsonl row carries no purpose field. (3) Merkling.scala is cited in the comments as dependency context (I read it at the same commit) though only MerklePatriciaForestry.scala is the pinned unit source. (4) This lane's one-artifact-file mandate means SOURCE.md/LIMITATIONS.md were not written; the gap disclosure lives in the artifact comments, as in the CU-228 sibling — the controller may want the template §6 companion files.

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
