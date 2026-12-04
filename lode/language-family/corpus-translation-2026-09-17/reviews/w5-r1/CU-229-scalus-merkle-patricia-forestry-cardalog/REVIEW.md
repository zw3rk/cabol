# REVIEW — CU-229-scalus-merkle-patricia-forestry × cardalog (W5 round 1)

**VERDICT: ACCEPT** (accepted-pending-route per rubric §5 / plan A6: a6_confirmed = true
and the route rejects the artifact on a locked-surface form)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
  Date 2026-09-29. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.clog`
  (sha256 `38e86799ffffd8c9e45114d30874a3bbd6a8385bb313614c7d4dc7106c0285ad`, verified this session).
- **Source of record:** `scalus3/scalus @ ea3f939bdc3beb9e7390b4609c46420d3a53c8e6`,
  `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/trie/MerklePatriciaForestry.scala`
  (sha256 `56150c73c41559139a5bb5964eba21969666cd225861e1cd9702859ac15bebb3`, verified this session; read in full, 309 lines).
- **Bias control:** the translator's self-report is not in the repo and was not
  requested or reconstructed. The controller-assembled SOURCE.md / LIMITATIONS.md /
  VERIFICATION.md were audited claim-by-claim; none was credited as proof.

The artifact is a whole-policy reject-all translation: a 204-line `%` provenance/gap
header plus the locked directive skeleton (`:- module(cu229_scalus_merkle_patricia_forestry,
[forestry_verify/1]).` / `:- use_module(cardano_plutus_v3).` / `:- plutus(v3).` /
`:- export_validator(forestry_verify/1).`) with **no clause** — the exported entry has
no solution in any context, and "a solution accepts; no solution rejects" (Phase 8
authority LD-D1) makes that the fail-closed rejection path.

## Six scored classes

### 1. Fidelity (blocking) — PASS

Every policy-bearing element of the source is either traceable in the artifact header
with accurate line citations or recorded as a gap in the header and in LIMITATIONS.md
(cardalog section). I read the source in full and checked every citation:

- Public operations with exact line cites — header :27-30 vs source: `isEmpty` :48,
  `has` :51-52, `verifyMembership` :55-59, `verifyNonMembership` :62-66, `insert`
  :71-78, `delete` :83-90, `update` :94-104, `empty` :107, `apply` gate :111-113 —
  all nine line ranges match the source exactly.
- Six `require` gates: five operation gates (:55-59, :62-66, :71-78, :83-90, :94-104)
  plus the constructor 32-byte gate (:111-113), and the two internal disequality
  gates `branch != neighbor.nibble` (:182, :303) — all named in the header (:40-44,
  :84-85, :111-113). All six error strings are quoted **verbatim** in the header
  (:112-116) against source :58, :66, :77, :89, :102, :112 — byte-identical.
- Pure queries `isEmpty` (:48) / `has` (:52) correctly characterized as
  equality-carrying but require-free (header :44-45); the seven `==` sites :48, :52,
  :57, :66, :77, :89, :101 all listed (header :83-84) — verified against the source.
- Walk internals: `cursor + 1 + skip` at :131, :136, :141, :213, :241, :250, :261 and
  `nextCursor - 1` at :144, :157, :179, :253, :280, :301 (header :79-81) — all
  thirteen sites verified in the source. `doBranch` :150-170, `doFork` :172-192,
  `doCombined`/`doBranch2`/`doFork2` :201-308, the 64-byte `excl[32] || incl[32]`
  convention :194-195, the Fork last-step `skip == BigInt(0)` arm :219-239 (:223 for
  the test), and the Leaf last-step neighbor promotion :247-259 (header :36-40, :94)
  — all accurate.
- Types: `Neighbor(nibble, prefix, root)` :23-28, `ProofStep` three variants in
  declaration order :33-36, `Proof = List[ProofStep]` :41, FromData/ToData derives
  :27-28/:33, `Blake2b256DigestSize = 32` :20, case class :13, `@Compile` :15-16 —
  all verified (header :20-33).
- The un-pinned sibling dependency `Merkling.scala` is cited, not translated (the
  CU-085 `utils.ak` sibling-citation practice — verified: CU-085's header cites
  `utils.ak:18-26/:23/:24`). Its sha256
  `bc89972a4e66ce29e0df131e6cc4caa0c7662db53403bc306602bfcf687bdc39` claimed in the
  header (:53-55) **re-verified this session — matches**. Its cited facts check out:
  NullHash = 64 hex zeros at :13, NullHash2/4/8 :17-22, combine/combine3 :25-30,
  suffix :33-43, nibbles :56-62, nibble :65-68, `branch <= 7` at :93, `me < 8` at
  :141, ladders :85-205 (file is 205 lines).
- No silent simplification: nothing was translated at all, and the gap enumeration
  (header :66-117, items 1-9: hashing, bytestring builtins, arithmetic/equality,
  recursion, branching, Data-typed proof walk, root equality, boolean-vs-value
  returns, require strings) is exhaustive against my full read of the source — I
  found no source construct outside it.
- Purpose (A9): the source declares no validator/datum/redeemer/purpose, and the
  artifact fabricates none — with no clause there is no head, hence no
  purpose-narrowing construct (header :196-200). Consistent with same-repo CU-227
  and same-wave CU-228.
- State transitions (`insert`/`delete`/`update` return new roots) recorded as gap 8
  with the CU-089 boolean-predicate note — verified CU-089's header carries that
  note ("Horn policy predicate is boolean", CU-089 `.clog:74`).

### 2. Surface legality (blocking) — PASS

- Every code form is locked-fixture-attested: `module/2` with export list
  (`test/family/locked_fc01/family_vesting_claim.clog:1`), `use_module(cardano_plutus_v3)`
  (fixture:2), `plutus(v3)` (fixture:5), `export_validator(forestry_verify/1)`
  (fixture:6), percent comments only (fixture:9; CLG-01 — grep for `/*`, `*/`, `#`,
  `//` in the artifact returns nothing).
- Omitted fixture directives are each justified in-header: no datum module (the
  library declares no datum schema; CLG-15 "datum schemas come only from imported
  datum modules"), no `traversal_bound` (no enumeration exists — unused bounds are
  located errors, LD-D2), no LD-D3 directives (no user-defined relations).
- The clauseless exported entry is sanctioned: CLG-17 ("When the whole policy is
  inexpressible, reject-all and no-export are permitted postures") and the Phase 8
  authority ("a solution accepts; no solution rejects", LD-D1 — extracted from
  PHASE8-DESIGN-ACTIONS.html this session). Accepted precedent is exact: CU-104
  (W3 r1 ACCEPT) and CU-108 (W3 r1 ACCEPT) are clauseless `module + use_module +
  plutus + export_validator` cardalog artifacts — verified by extracting their code
  lines; same-repo CU-227 (W3 r2 ACCEPT) and same-wave CU-228 share the shape.
- No invented syntax, no cross-language leakage, no pseudo-imports, no embedded
  UPLC (A7). Not a mint-forms composition — the wave-noted FC04 mint-grammar
  failure mode does not apply (no mint shell, no FC04 context forms).
- No tag facts kept, with the recorded reason that the source has no redeemer
  (header :186-190); CU-104/CU-108 also keep none — precedent-consistent.

### 3. Idiomaticity (quality) — PASS

- Module name `cu229_scalus_merkle_patricia_forestry` follows the unit-slug
  convention of the accepted same-shape artifacts (`cu104_…`, `cu108_…`, `cu227_…`,
  `cu228_…`) — CLG-02/CLG-14.
- Entry atom `forestry_verify` is lowercase snake_case and policy-descriptive
  (CLG-14); naming carries no semantics per the authority boundary gate
  ("Entry selection remains independent of the atom"). LIMITATIONS.md discloses the
  choice as a lane uncertainty (item 2) next to CU-228's `verify_membership` —
  acceptable, no rewrite required.
- Long prose header matches the family's accepted practice for gapped whole-policy
  artifacts (CU-227 header 122 lines, CU-228 155 lines, both the same structure:
  provenance block → source description → gap enumeration → posture → skeleton notes).
- No non-idiomatic-but-legal construct exists to rewrite: the code surface is four
  directives.

### 4. Honesty (blocking) — PASS

Every testable claim in the header and companions was audited; none overstated, none
fabricated:

- Artifact and source sha256 (header :1, :6) — re-hashed, both match.
- "Sweep finds zero blake/keccak/sha256 tokens in code lines" (header :69-71) —
  **reproduced**: extracted all non-`%` code lines from all 114 `.clog` artifacts
  (4,000 lines) → `grep -icE 'blake|keccak|sha256'` = 0.
- "Zero slice/append/cons/index/lengthOf tokens in code lines" (:77-79) —
  reproduced: strict grep for the five builtin names = 0 hits.
- "Zero == or unification-= tokens in code lines" (:85-86) — reproduced, including
  rule bodies (not just directive lines): 0 hits.
- "No accepted cardalog artifact omits export_validator (sweep: 109/109)" (:139-140)
  — reproduced over today's superset: 114/114 `.clog` files contain
  `export_validator`.
- "The attested comparisons are >= over ground relation outputs (locked fixture
  family_vesting_claim.clog:20)" (:86-87) — verified: fixture line 20 is
  `From >= Deadline.`
- "The only hash-flavored relations anywhere are the pre-lock FC06
  redeemer-preimage views tx_redeemer_sha256/1 and tx_signed_by/1" (:70-72) —
  verified present at `examples/family/contracts/FC06-htlc-hashlock/cardalog/port.clog:2-3`.
  (Minor precision nit: FC06 `dispatch.clog:12` also declares pre-lock `sha256_eq/2`,
  which the enumeration omits; it is likewise a redeemer-preimage view and does not
  change the conclusion that no arbitrary-bytes hashing exists. Non-blocking.)
- Precedent citations all real: CU-104/CU-108 whole-policy reject-all (coverage.jsonl:
  ACCEPT W3 r1), CU-017 pilot reject-all leg (ACCEPT pilot r2), CU-085 (ACCEPT W4 r1),
  CU-227 (ACCEPT W3 r2), CU-228 same-wave queued sibling (honestly labeled as such,
  not credited as accepted). CU-019 "no fabricated hex" disposition and CU-089
  boolean note verified in those artifacts.
- The lane honestly reported it did NOT run the parse route (LIMITATIONS cardalog
  item: "Route check NOT run per work order"); the VERIFICATION.md cardalog record is
  the controller's mechanical gate — and it matches my independent reproduction (below).
- Net acceptance relation stated as required by CLG-17: "strictly stronger than the
  source … must not be deployed in the source's place as a functioning trie gate"
  (header :142-151, LIMITATIONS :61). Same language as the CU-228 sibling.

Non-blocking observations for the controller (not honesty breaks):
1. **"109" count**: the header's sweep counts 109 accepted artifacts; today there are
   114 `.clog` files (100 accepted-state cardalog rows + 14 W5 authored-pending). The
   number is a session-time snapshot from before the concurrent W5 lanes finished; the
   substance holds over the full 114 superset (verified above).
2. **Sibling-timing claim**: "No other sibling artifact existed at writing time
   (checked this session)" (header :176-177) — file mtimes in the unit directory are
   pascard 12:15, abas 12:18, karda 12:19, clog 12:21, cabol 12:49, so the abas/karda
   files landed minutes before the .clog's final write. Intra-session check time
   cannot be recovered from mtimes, so the claim is not disproved; but the abas and
   karda siblings ultimately took different postures (spending shell / no-export per
   LIMITATIONS) and are not named in the sibling-divergence note — the note routes
   posture reconciliation to the controller, which is where CLG-17/CLG-18 put it.

### 5. License/provenance (blocking) — PASS

Header carries all A1 fields with correct values: unit-id, corpus-row CC-0229,
repo `scalus3/scalus`, pin `ea3f939bdc3beb9e7390b4609c46420d3a53c8e6`, source path,
source sha256 (re-verified), license Apache-2.0 (permissive — no GPL/AGPL hygiene
issue, A8), base commit `2c2700dcc…` (matches campaign pin and coverage.jsonl), date
2026-09-29, lane `w5-cu-0229-cardalog` (matches the coverage.jsonl lane field).
`reviewer: queued` is the correct spelling for a first-round artifact (coverage row:
review "queued (W5 round 1)", reviewer "queued", review-log.jsonl has zero CU-229
entries — this is the first review).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cardalog section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. Independently
reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.clog:206:50-206:50: invalid character '['
EXIT=1
```

Line 206 column 50 is the `[` of the `module/2` export list — the same locked-form
rejection class as the HARNESS.md baseline (the locked fixture itself fails at 1:33
`invalid character '['`). Per the surface-baseline caveat this is evidence, not a
defect. The VERIFICATION.md diagnostic is recorded truncated (ends `…clog:2`), a
faithful prefix of the true line; exit code and state match exactly. (Minor note,
non-blocking: the full span `206:50-206:50: invalid character '['` is not in the
record.)

### A6 determination

`a6_confirmed = true`:
(a) every locked-surface form the artifact uses is authority-sanctioned (class 2
above: fixture-attested directives + CLG-17-sanctioned clauseless reject-all with
accepted CU-104/CU-108 precedent), and
(b) the parse failure is reproduced this session and was logged in VERIFICATION.md.

## Checks run (this session, by me)

1. `shasum -a 256` on the artifact and on MerklePatriciaForestry.scala and
   Merkling.scala (corpus read-only tree) — all three match their recorded values.
2. Full read of MerklePatriciaForestry.scala (309 lines) and Merkling.scala (lines
   1-145 + length check), with line-citation verification against the header.
3. `_build/install/default/bin/cardalog check <artifact>` from the repo root —
   exit 1, diagnostic above.
4. Sweep over all 114 `.clog` artifacts (code lines only, `%` comments stripped):
   zero blake/keccak/sha256 tokens, zero bytestring-builtin tokens, zero `==`/
   unification-`=` tokens, 114/114 contain `export_validator`.
5. Read of the locked fixture `test/family/locked_fc01/family_vesting_claim.clog`
   (20 lines) and grep of the FC06 cardalog files; LD-D1/LD-D2 text extracted from
   `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.
6. Code-line extraction of CU-104/CU-108/CU-227/CU-228 `.clog` (clauseless skeleton
   confirmed); coverage.jsonl states for CU-017/085/089/104/108/227/228; targeted
   greps of CU-085 (utils.ak cites), CU-019 (no fabricated hex), CU-089 (boolean
   note), CU-227 (require-string record).
7. review-log.jsonl and reviews/w5-r1/ checked: no prior CU-229 review — round 1.
8. Foreign-comment-marker grep on the artifact (`/*`, `*/`, `#`, `//`): none.

## What I did NOT check

- The translator's self-report (not in the repo; bias control — never requested or
  reconstructed).
- Any build: no `dune build`, no `make`. I ran the prebuilt
  `_build/install/default/bin/cardalog` exactly as the review instruction specified;
  whether that binary is fresh relative to the base commit is not verified here.
- The exact session-time artifact count "109" (unrecoverable post-hoc; the 114-file
  superset sweep is recorded instead). Intra-session ordering of the five sibling
  lanes (mtime evidence only, above).
- The other four CU-229 language artifacts (pascard/abas/karda/cabol) beyond what
  the companions disclose — out of scope for this per-language review.
- FC00-FC05/FC07 cardalog examples were not read in full; I read FC06 directly and
  relied on the style guide's verbatim quotations of FC01-FC05 (each quotation used
  here was checked against its cited file where load-bearing: fixture, FC06).
- The pascard surface's own rule inventory (PAS-15(4) etc.) — the pascard sibling's
  fail-open rationale was cross-checked only against the controller-assembled
  LIMITATIONS.md, not against the pascard style guide.
- Semantic execution of anything: no corpus code was executed; the corpus tree was
  only read and hashed.

## Verdict

**ACCEPT** — zero blocking findings across the six classes; record as
**accepted-pending-route** (a6_confirmed = true; the pre-lock `check` route rejects
the locked `module/2` export-list form, as it does the byte-locked fixture itself).
The three non-blocking observations (109-count snapshot, sha256_eq/2 enumeration nit,
sibling-divergence disclosure naming only pascard) are recorded for the controller
and require no revise round.
