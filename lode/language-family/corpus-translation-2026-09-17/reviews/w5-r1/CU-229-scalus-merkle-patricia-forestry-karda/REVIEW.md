# Senior review — CU-229-scalus-merkle-patricia-forestry × karda (W5 round 1)

- **Verdict:** ACCEPT (accepted-pending-route recording available: a6_confirmed = true and the route rejects)
- **Reviewer identity:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md); date 2026-09-29; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W5 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.karda` (sha256 `8c1030ce54263d2073869cbdaa38e87669d7fa5385affb2088d65c02437170ac`, verified this session).
- **Source of record:** `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/trie/MerklePatriciaForestry.scala` at scalus3/scalus ea3f939bdc3b (sha256 `56150c73c41559139a5bb5964eba21969666cd225861e1cd9702859ac15bebb3`, verified this session), read in full (309 lines).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned:
slash comments at line start (locked fixture `test/family/locked_fc01/family_vesting_claim.karda:1`; KRD-02), q-shaped
named lambdas `name:{[p;q] binding:expr; binding };` (fixture:3-7; KRD-15 sanctioned list), equality `=` and
inequality `<>` comparisons (KRD-15 list "comparisons"; `<>` is campaign-attested as code in the W4-r2-ACCEPTED
CU-088 karda artifact, `CU-088-linked-list.karda:154` `movedCount:+/0<>quantities;`), arbitrary-precision integer
literal `32` (KRD-12), and no entry registered — the sanctioned KRD-17 no-export posture for library rows
(style guide KRD-17: "no-export as withholding the `exportValidator` registration — DO (CU-084/CU-201 karda)";
accepted W4-r1 CU-085 karda is the same posture). (b) The parse failure is reproduced and logged: my own run of
`_build/install/default/bin/karda check <artifact>` exited 1 with first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character` — identical to the VERIFICATION.md karda
entry, and identical to the locked fixture's own baseline rejection (I ran the fixture too: same exit, same
diagnostic), so the rejection is the pre-lock route, not the artifact.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing decision of the source is traced, and the subtle ones are rendered correctly:

| Source decision | Source lines | Artifact rendering | Verified |
|---|---|---|---|
| `isEmpty`: root == NullHash | 48 (const at Merkling.scala:13) | `isEmpty:{[root;nullHash] emptyState:root=nullHash; emptyState };` (artifact:197-199) | read both files |
| `has`: including(key,value,proof) == root | 50-52 | `proofRootMatches` (artifact:164-166) | read |
| `verifyMembership`: same equality under require, "Membership verification failed" | 54-59 | `proofRootMatches`; message quoted in header (artifact:55-56) | read |
| `verifyNonMembership`: excl half of doCombined(path, NullHash, 0, proof) sliced 32 == root, "Non-membership verification failed" | 61-66 | `proofRootMatches`; header records the excluding half and the NullHash-as-value detail (artifact:57-60); message quoted | read |
| `insert`: require **exclRoot** == root, "Invalid proof or element exists" | 68-78 | `proofRootMatches`, header: "insert (line 77, excluding half, …)" (artifact:153-155); message quoted | read |
| `delete`: require **inclRoot** == root, "Invalid proof or element missing" | 80-90 | `proofRootMatches`, header: "delete (line 89, including half, …)" (artifact:155-156); message quoted | read |
| `update` precondition: including(key, oldValue, proof) == root, "Invalid proof or old value missing" | 92-104 | `proofRootMatches` (artifact:156-158); message quoted (artifact:65-66); new-trie continuation recorded as value plumbing (artifact:159-163) | read |
| `apply`: lengthOfByteString(root) == 32, "Root must be 32 bytes" | 109-113, const line 20 | `digestRootWellFormed:{[rootByteLength] wellFormed:rootByteLength=32; …}` (artifact:185-187); 32 is the source's own Blake2b256DigestSize; message quoted (artifact:68-69) | read |
| `doFork` require branch != neighbor.nibble (+ shared copy in doFork2) | 182, 303 | `forkNibblesDistinct:{[branch;neighborNibble] distinct:branch<>neighborNibble; …}` (artifact:175-177); both sites cited (artifact:168-170) | read |

The insert/delete excluding-vs-including halves are the one easily-inverted policy point; the artifact gets both
right. All five require messages are quoted verbatim somewhere in the header comments (artifact lines 55-56,
59-60, 62-63, 65-66, 68-69 checked against source lines 58, 66, 77, 89, 102, 112). Every derivation leg —
blake2b_256 hashing, byte-string length/index/slice/append/cons, nibble arithmetic, the recursive
doIncluding/doCombined walk, ProofStep constructor dispatch, FromData/ToData wire types, NullHash-family
constants — is recorded as contract in both the header mapping section (artifact:81-125) and the karda
LIMITATIONS section (LIMITATIONS.md:48-53), with no weaker surrogate substituted. Purpose is `none` and not
swapped: the source declares no validator (verified — one `@Compile` library object, source:15-16), matching the
accepted CU-085 library-row disposition. State transitions (new tries returned by insert/delete/update) are
recorded as value plumbing with exact source line cites (artifact:159-163).

## Class 2 — Surface legality (blocking): PASS

The code surface is exactly 16 lines / four kernels (extracted mechanically: `grep -v "^/"` shows only the four
lambda blocks; zero tabs; zero percent-comment lines). Forms used: slash comments, q bindings/lambdas, `=`,
`<>`, integer literal `32`, Boolean binding result — each sanctioned per the A6 paragraph above. No invented
syntax, no dossier algebra (KRD-13), no pre-lock forms (`plutus: v3`, `on Tag:`, percent headers — KRD-01),
no cross-language leakage, no fabricated imports or entry (nothing is imported; exportValidator deliberately
withheld under KRD-17 no-export, with the KRD-15(2)/(3) reasoning stated in the header, artifact:130-139).
No minting-shell composition is involved (no mint forms at all).

## Class 3 — Idiomaticity (quality): PASS (one non-blocking note)

The kernel shape (`name:{[params] leg:expr; leg };` returning one scalar Boolean) is exactly the accepted
family idiom — W4-r1-ACCEPTED CU-085 (`delegatedInputMatch`, CU-085.karda:105-108) and W4-r2-ACCEPTED CU-088
(`rootElementMatchesKey`, CU-088.karda:169-171). Naming per KRD-11 (lowerCamelCase kernels, short lowercase
per-leg bindings: `rootMatches`, `distinct`, `wellFormed`, `emptyState`). The four-kernel selection (each
distinct source decision as code, including the thin `isEmpty`/`digestRootWellFormed` predicates) is the
CU-085/088-precedent choice and is self-flagged in LIMITATIONS.md:56. Non-blocking note (N3 below): the header
sentence "The source's require messages have no combinator require to carry them here" (artifact:146-148) is
loose prose — `require` exists on the locked surface; what is absent is a registered policy context in which it
would be ledger-meaningful. The wording is identical in spirit to the same-wave CU-228 twin and resolves
unambiguously in context; no rewrite required.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated, none fabricated:

- Header line-citation sweep: every source line number cited in the artifact header was checked against the
  file read in full (object 15-16, root wrapper 13, const 20, Neighbor 23-28, ProofStep 33-36, Proof 38-41,
  isEmpty 48, has 50-52, verifyMembership 54-59, verifyNonMembership 61-66, insert 68-78, delete 80-90,
  update 92-104, empty 107, apply 109-113, including 115-117, doIncluding 119-148, doBranch 150-170, doFork
  172-192, doCombined 197-268, Fork-last-step 218-239, Leaf-last-step 245-259, doBranch2 270-289, doFork2
  292-308, comment 194-195, per-use builtin cites 63/72-74/84-86/117, 65/75-76/87-88/165-168/278-285/299-300,
  208/230/239/259/286-288/305-307, 225/232, 112, 182, 303) — all accurate. "309 lines" matches the file.
- Merkling.scala dependency claims (NullHash line 13 = 32 zero bytes; combine = blake2b_256(appendByteString(l,r))
  lines 25-30; suffix/nibble/nibbles lines 33-68 with modInteger/quotientInteger; merkle2..16 lines 85-132;
  sparseMerkle16..4 lines 135-205; NullHash2/4/8 lines 13-22) — all verified against
  `…/crypto/trie/Merkling.scala` at the same commit, read in full this session.
- Authority citations (constrType one-constructor form 947-953; attested field types PubKeyHash/POSIXTime
  956-959; frozen extension list 1266-1270; constant-literal open decision 1280-1282; located refusals 871-875;
  require semantics 936-940) — all verified by extracting those lines from PHASE8-DESIGN-ACTIONS.html.
- Survey claim ("blake/sha256/keccak … 161 raw grep hits, zero as code after comment stripping over 109 accepted
  karda artifacts", LIMITATIONS.md:48): the operative half reproduced exactly — after stripping slash comments
  from ALL 114 current karda corpus artifacts, hash-term occurrences as code = 0, and byte-builtin
  (lengthOfByteString/indexByteString/sliceByteString/appendByteString/consByteString) occurrences as code = 0.
  The raw counts have drifted (114 artifacts / 172 raw hits now) because W5 lanes kept landing artifacts after
  the lane's survey ran; the drift is corpus movement, not misreporting (see N1).
- CU-147 precedent quote ("the two-constructor IDState enum has no attested constrType") verified verbatim at
  `CU-147-plutus-apps-use-case-prism.karda:71`.
- Parse evidence: reproduced exactly (see Class 6).
- The karda LIMITATIONS section honestly flags its own uncertainties (kernel count selection, lane-id spelling,
  reviewer field) rather than hiding them.

## Class 5 — License/provenance (blocking): PASS

The artifact header (lines 1-12) carries all twelve A1 keys: unit-id CU-229-scalus-merkle-patricia-forestry,
corpus-row CC-0229 (verified against the corpus catalogue row: "Scalus Merkle Patricia Forestry", category
Merkle Patricia Forestry), source-repo scalus3/scalus, source-commit ea3f939bdc3b…, source-path (matches the
pinned file), source-sha256 (verified by shasum), license Apache-2.0 (verified against the corpus license
record `licenses/scalus3/scalus/ea3f939bdc3b/LICENSE` — Apache License), purpose none, base-commit
2c2700dcc… (present in history: "review(stage0): accept finite R4 exit correction"), date 2026-09-29, lane
w5-cu-0229-karda, reviewer `queued` — correct for a first-round artifact per the review-field law (this unit
has no prior review-log entry; verified). Apache-2.0 is permissive; no GPL/AGPL hygiene issue. Lane-id spelling
note N2 below is disclosed in LIMITATIONS itself.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (karda block, lines 30-35) records command `dune exec karda -- check <artifact>` via
`_build/install/default/bin/karda`, exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`. I reproduced it myself:
`_build/install/default/bin/karda check examples/.../CU-229-...karda` from the repo root → exit 1, stdout
`karda syntax line 1, column 1-line 1, column 1: unexpected character` — identical. The locked fixture
baseline rejected identically (same command on `test/family/locked_fc01/family_vesting_claim.karda` → exit 1,
same diagnostic), confirming the pre-lock-route explanation. `check` (not `parse`) is the correct karda
subcommand per the style guide's verification note.

## Findings (all non-blocking notes; none drives REVISE)

- **N1 (honesty note, no action):** The karda survey's raw counts (109 artifacts / 161 hits) no longer
  reproduce exactly (now 114 / 172) because concurrent W5 lanes added artifacts after the survey ran. The
  claim's operative content — hash terms and byte builtins appear only inside slash comments, never as code —
  reproduces exactly at 0 over all 114 artifacts. Evidence: commands in "Checks run" 8-9.
- **N2 (convention note, no action):** Lane id `w5-cu-0229-karda` differs from KRD-19(2)'s literal
  `wave-<unit-slug>-karda` spelling but matches the accepted W4 convention (CU-085 `w4-cu-0085-karda`,
  CU-088 `w4-cu-0088-karda`, both ACCEPT) and the same-wave CU-228 twin; the deviation is self-disclosed in
  LIMITATIONS.md:56 for controller normalization.
- **N3 (prose note, no action):** "no combinator require to carry them here" (artifact:146-148) is loose —
  `require` is locked-surface sanctioned (fixture:4); what the kernels lack is a registered policy context.
  Convention-consistent with the accepted family idiom; suggested non-blocking tightening: "no registered
  policy context in which require would carry them".

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` → `8c1030ce54263d2073869cbdaa38e87669d7fa5385affb2088d65c02437170ac` (matches ask).
2. `shasum -a 256 <corpus source>` → `56150c73c41559139a5bb5964eba21969666cd225861e1cd9702859ac15bebb3` (matches corpus row of record).
3. Read the corpus source IN FULL (309 lines) and swept every header line-citation against it.
4. Read Merkling.scala in full at the same pinned commit; verified all six cited-fact clusters.
5. Extracted PHASE8-DESIGN-ACTIONS.html lines 871-875, 936-940, 947-953, 956-964, 1266-1270, 1280-1282 (tags stripped) and matched them to the artifact's citations.
6. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.karda` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
7. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic (route baseline).
8. Hash-term survey reproduction: for each of the 114 `examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda`, `sed -E 's/(^|[[:space:]])\/.*$/\1/'` (strip slash comments) then `grep -E "blake|sha256|keccak"` → 0 occurrences as code.
9. Byte-builtin survey: same stripping, `grep -E "lengthOfByteString|indexByteString|sliceByteString|appendByteString|consByteString"` → 0 occurrences as code.
10. Code-surface extraction: `grep -v "^/" <artifact>` → exactly the four kernel blocks (16 lines); tab count 0; `^%` count 0.
11. `grep "IDState" CU-147…karda` → precedent quote verified verbatim at :71.
12. review-log.jsonl (read-only): CU-085 karda ACCEPT (w4-r1, 2026-09-28), CU-088 karda REVISE→ACCEPT (w4-r1/r2, 2026-09-28) — idiom and `<>` sanction; zero CU-229 entries (this is round 1).
13. Corpus catalogue + license record (read-only): CC-0229 row fields and Apache-2.0 at licenses/scalus3/scalus/ea3f939bdc3b/LICENSE.
14. `git rev-parse HEAD` → d34e1361c (working tree); base pin 2c2700dcc present in history.

## What I did NOT check

- The "70/70 provenance_ok" controller counter in SOURCE.md — a controller wave-gate claim with no per-cell ledger access from here; not a karda-lane fidelity claim.
- The unit's other four language artifacts (cabol/pascard/adabasic/cardalog) — out of scope for this per-artifact review; their sibling dossiers are separate.
- Merkling.scala's own sha256 — it is not the pinned source of record (the artifact cites it for facts only; every cited fact was verified against its content).
- Any behavioral/semantic execution of the artifact — no route exists at this commit that accepts the locked surface (the fixture itself is rejected), so no run-time gate is possible; legality was judged by sanction per the rubric's A3 rule, not by route acceptance.
- The translator's self-report — not in the repo, not requested, not reconstructed (plan §9 bias control); SOURCE.md/LIMITATIONS.md claims were audited against reality and credited only where independently verified.
