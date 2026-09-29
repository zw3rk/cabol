# Senior review — CU-228-scalus-merkle-tree × cardalog (W5 round 1)

**Verdict: ACCEPT** — record as `accepted-pending-route` (a6_confirmed = true; today's
`cardalog check` route rejects the locked surface, reproduced below).

- Unit: CU-228-scalus-merkle-tree (corpus row CC-0228, category Merkle tree, Apache-2.0)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.clog`
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-29;
  campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W5 round 1
  (campaign plan T-21). Reviewer is not the author; no translator self-report was
  read, requested, or reconstructed — the controller-assembled SOURCE.md and
  LIMITATIONS.md were audited claim-by-claim and credited as proof of nothing.

## Checks run (all executed this session, from the repo root unless noted)

1. `shasum -a 256` on the artifact →
   `9b41b0591e9a42bd5dd490e0d303c5d3957cfdf8ec645e753df2c9a4d5c468b7` — matches the
   ask's pinned value.
2. `shasum -a 256` on the corpus source of record
   (`…/repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/tree/MerkleTree.scala`)
   → `8c0f9b16895eb9b3cd560f6c09c1ab70470337cb3a4908df93a854a9244edbf5` — matches the
   expected pin. Source read in full (57 lines).
3. Mechanical parse gate, exact command the ask names:
   `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.clog`
   → exit **1**, diagnostic:
   `cardalog check: CLOG-LC2-E-PARSE: …/CU-228-scalus-merkle-tree.clog:151:37-151:37: invalid character '['`
   — line 151 col 37 is the `[` of the module export list, i.e. the same
   locked-surface rejection signature the byte-locked fixture itself draws
   (`HARNESS.md:74` baseline: exit 1, `CLOG-LC2-E-PARSE … 1:33 invalid character '['`).
   This is evidence, not a defect.
4. Corpus sweeps (code lines = non-`%` lines) over **all 114** `.clog` artifacts under
   `examples/corpus-idiomatic/cardano-2026-08-29/` (superset of any accepted set):
   zero `blake|keccak|sha3` hits; zero bytestring `length/index/slice/append` forms;
   zero `mod`/modulo/rem forms; zero `=`/`==` equality or unification in code lines;
   `payment_key_hash` occurs in code lines only inside `:- argument(…)` LD-D3
   directives (inspected CU-210 `.clog:29,45,49,54`, CU-205 `.clog:17-26`).
5. `export_validator` census: `grep -L export_validator $(find . -name '*.clog')` →
   0 of 114 files lack it — the header's "no accepted cardalog artifact omits
   export_validator (sweep: 108/108)" holds over the full current superset.
6. Precedent verification (artifact code sections read; acceptance verified in the
   campaign reviews tree, read-only):
   - CU-104 `.clog` — clauseless reject-all shape, byte-consistent idiom with CU-228;
     `w3-r1/CU-104…cardalog/REVIEW.md` → ACCEPT (accepted-pending-route, a6_confirmed).
   - CU-108 `.clog` — same shape; `w3-r1/…CU-108…cardalog/REVIEW.md` → ACCEPT.
   - CU-227 `.clog` — same shape (same-repo Scalus record); `w3-r1` REVISE →
     `w3-r2/…CU-227…cardalog/REVIEW.md` → ACCEPT.
   - CU-017 `.clog` — the CLG-17 inexpressible-leg tag-fact-ladder form (deposit_tag
     fact kept, no clause selects it) — read in full.
   - CU-084/CU-085 `.clog` — the accept-every-spending-context shell the artifact
     refuses; read in full code sections.
   - CU-086 `.clog:77` — `use_module(cardano_plutus_v3)` only, no datum module (the
     cited no-datum record).
   - CU-143 `.clog` header lane `w5-cu-0143-cardalog`; `w5-r1/…CU-143…cardalog/REVIEW.md`
     → ACCEPT — grounds the W5 lane-id convention `w5-cu-0228-cardalog`.
7. `tx_redeemer_sha256/1` / `tx_signed_by/1` located at
   `examples/family/contracts/FC06-htlc-hashlock/cardalog/port.clog:2-3` — the
   header's "sole hash-flavored relations anywhere" claim is accurate (FC06
   `dispatch.clog:12,23` adds the pre-lock `sha256_eq/2` Mercury-style declaration;
   neither hashes arbitrary caller bytes).
8. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, text-extracted): LD-D1 —
   "export_validator/1 … requires one input with semidet success: a solution accepts;
   no solution rejects"; LD-D2 — "duplicate, unused, or contradictory bounds are
   located errors"; the locked ordinary-Prolog form list
   (module/2, use_module/1, predicate indicators, directives, compound terms,
   underscore-prefixed ignored variables, a clause, conjunction, final period).
9. Locked fixture `test/family/locked_fc01/family_vesting_claim.clog` read in full —
   all four directives the artifact uses are fixture-attested (:1,:2,:5,:6).
10. Depth-0 membership reading re-derived from the source: `modInteger(0,33)==0`
    passes the gate (:33) and `merkleUp` with `offset==endOffset` returns the
    accumulated hash immediately (:48), so `root == blake2b_256(element)` with an
    empty proof is a depth-0 member — the header's corner-case claim (:40-43) is correct.

## Rubric class scoring

### 1. Fidelity (blocking) — PASS

Every policy-bearing operation of the source is traced to a recorded gap; none is
silently simplified:

| Source | Artifact/LIMITATIONS record |
|---|---|
| `blake2b_256(element)` :31 | header :54-56 (gap 1); LIMITATIONS cardalog b1 |
| `lengthOfByteString(proof)` :32 | header :61-63 (gap 2); LIMITATIONS b2 |
| `require(modInteger(proofLen,33)==0, "malformed proof length")` :33 | header :64-68 (gap 3); LIMITATIONS b3 |
| `merkleUp(proof, leafHash, 0, proofLen)` :34 | header :69-72 (gap 4); LIMITATIONS b4 |
| `require(computedRoot==root, "not a member")` :35 | header :76-77 (gap 6); LIMITATIONS b6 |
| `indexByteString`/`sliceByteString` :50-51 | gap 2 |
| direction branch + `appendByteString` + `blake2b_256` :52-54 | gaps 1, 2, 5 |
| self-recursion `offset+33` :48,:55 | gap 4 (CLG-15 unrestricted recursion excluded) |
| require message strings :33,:35 | header :77-80; LIMITATIONS b7 (CU-227 precedent) |
| docstring :8-17, `@Compile` :18-19 | header :14-25 |

The source declares no script purpose (library `@Compile` object); the artifact
renders none and fabricates no spending/minting narrowing — no purpose swap. The
source's accept set is nonempty (depth-0 corner, verified above), and the header
states it. The three source arguments are recorded as caller-supplied with no datum
relocation and no fabricated literal (header :113-120), matching CLG-19.3. The net
acceptance relation is stated in the artifact header :103-111 and is correct:
reject-all (empty accept set) is strictly stronger than the source's nonempty
conditional accept set; nothing is accepted where the source rejects.

### 2. Surface legality (blocking) — PASS

Code lines 151-155 use exactly four forms, all fixture-attested:
`:- module(cu228_scalus_merkle_tree, [verify_membership/1]).` (fixture:1 form; module
name = unit snake id, CLG-02), `:- use_module(cardano_plutus_v3).` (fixture:2),
`:- plutus(v3).` (fixture:5), `:- export_validator(verify_membership/1).`
(fixture:6). The clauseless entry is the CLG-17 reject-all posture, sanctioned by
"reject-all and no-export are permitted postures" and by three accepted same-shape
precedents (CU-104/CU-108/CU-227). No datum module import matches the CU-085/086/227
no-datum record. No `traversal_bound` is declared, correctly: no clause enumerates
signatories, and LD-D2 makes unused bounds located errors (same omission in all three
precedent artifacts). Comments are `%`-only (CLG-01). No invented syntax, no
cross-language leakage, no Mercury declarations, no tag facts without call sites.
The route failure at 151:37 is the locked-surface module-`[` signature the fixture
itself draws — evidence under A6, not a defect.

### 3. Idiomaticity (quality) — one finding

- **F-1 (non-blocking, CLG-17 placement):** LIMITATIONS.md's cardalog section lacks
  the net-acceptance-relation sentence. CLG-17: "Every LIMITATIONS language section
  must state the net acceptance relation against the source." The sentence is present
  and correct in the artifact header (:103-111, "strictly stronger than the source…"),
  so the direction is not implicit and nothing is overstated; but the just-accepted
  W5 cardalog precedent carries it in LIMITATIONS (CU-143 LIMITATIONS.md:74: "net
  acceptance strictly stronger than the source — accepts nothing the source accepts,
  rejects everything") and three sibling sections of this unit carry theirs (cabol
  :14, pascard :20, adabasic :42). Exact correction for the controller when recording:
  add to LIMITATIONS.md ## cardalog: "Net acceptance relation: strictly stronger than
  the source — the exported entry has no clause, so it accepts nothing the source
  accepts (including the depth-0 empty-proof member) and nothing the source rejects."
  Everything else is idiomatic: naming (CLG-14 `verify_membership/1`, module
  `cu228_scalus_merkle_tree`), header discipline (CLG-01), skeleton (CLG-02), posture
  ladder rung (b) with the CU-084/085/086 refusal reasoned on-record (CLG-17(c)
  fail-open correctly refused — verifyMembership is not a no-op-ish accept), sibling
  divergence disclosed for CLG-18 controller reconciliation, W5 lane-id convention per
  accepted CU-143.

### 4. Honesty (blocking) — PASS

Every companion claim I could test was verified true (checks 1-10 above): both hash
pins, the sweep claims (zero hash/bytestring/modulo/equality forms in code lines —
my sweep over the full 114-file superset), the 108/108 export_validator claim
(superset 114/114), the FC06 hash-view names (port.clog:2-3), the precedent list and
its acceptance status (reviews tree), the HARNESS baseline, the LD-D1/LD-D2 grounds,
the no-datum records (CU-085/086/227), and the depth-0 source reading. The CU-084/085
refusal rationale matches what those artifacts actually are (bare context-shape
heads that accept every spending context). No overstated fidelity, no fake
verification data, no missing limitation: all six source capability gaps are recorded
in both the header and LIMITATIONS. One number is not independently reconstructible:
the "108 accepted artifacts" sweep denominator (the campaign ledgers named by the ask
are not present at the paths I searched in this tree); the claim's substance is
confirmed over the full current superset, so I credit it as substance-verified,
denominator-unverifiable.

### 5. License/provenance (blocking) — PASS

Artifact header (:1-12) and SOURCE.md both carry unit id, corpus row CC-0228, repo
scalus3/scalus, pin ea3f939bdc3b…, source path, source sha256 (verified by me),
license Apache-2.0 (matches corpus row), base commit 2c2700dc… (matches ask), date
2026-09-29, lane w5-cu-0228-cardalog. Reviewer field reads `queued` — correct: this
is round 1 for this cell; no earlier review round exists, so `queued` (not
queued-plus-reviewer-id) is the right spelling.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md cardalog records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and diagnostic code + span — all reproduced exactly
by my own run (check 3). Minor recording nit (F-2, non-blocking): the diagnostic tail
is truncated to "invalid char" where the actual output reads "invalid character '['".
Exit, error code CLOG-LC2-E-PARSE, and span 151:37-151:37 match verbatim; the ask's
own expected-diagnostic quote is truncated at the same field. Cosmetic only.

## A6 determination

a6_confirmed = **true**: every locked-surface form the artifact uses
(module/2, use_module/1, plutus(v3), export_validator/1; clauseless entry per
CLG-17) is authority-sanctioned and fixture- or precedent-attested, and the parse
failure is reproduced and logged above.

## Findings

1. **F-1 (idiomaticity, non-blocking):** LIMITATIONS.md cardalog section omits the
   CLG-17-mandated net-acceptance-relation sentence; present and correct in the
   artifact header :103-111. Evidence: `LIMITATIONS.md:61-74` (absent) vs artifact
   `:103-111` and CU-143 `LIMITATIONS.md:74` (present). Correction text supplied in
   §3 above; controller to add when recording.
2. **F-2 (record nit, non-blocking):** VERIFICATION.md:42 diagnostic tail truncated
   ("invalid char" vs actual "invalid character '['"); all substantive fields
   reproduce exactly.
3. **F-3 (observation, outside this lane):** SOURCE.md:26 pascard purpose line is
   truncated mid-word ("the single export verifyMe") — controller assembly defect in
   a sibling-language section, no bearing on the cardalog verdict.
4. **F-4 (unverifiable number, non-blocking):** the "108 accepted" sweep denominator
   could not be reconstructed (campaign ledgers not found in this tree); substance
   verified over the full 114-file superset (checks 4-5).

## What I did NOT check

- No dune/make builds (forbidden by the ask); the parse gate used the prebuilt
  `_build/install/default/bin/cardalog` exactly as the ask instructed.
- Did not execute corpus code; corpus tree touched read-only.
- Did not review the four sibling-language artifacts of CU-228 as artifacts (only
  their SOURCE/LIMITATIONS sections, for the divergence-disclosure audit).
- Did not read `waves/W5-selection.md` (referenced by SOURCE.md; not material to the
  six rubric classes).
- Did not verify the translator's claimed session-internal actions (e.g. "sweep this
  session") beyond their reproducible substance; the self-report itself was not seen
  and was not sought.

## Disposition

ACCEPT — record accepted-pending-route (a6_confirmed, route rejects the locked
surface as designed). F-1's LIMITATIONS sentence is a controller recording action,
not an artifact revise round: the artifact under review is compliant in full.
