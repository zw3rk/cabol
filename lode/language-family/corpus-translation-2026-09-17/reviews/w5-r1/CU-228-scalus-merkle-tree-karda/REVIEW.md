# REVIEW — CU-228-scalus-merkle-tree x karda (W5 r1)

**Verdict: ACCEPT** (recordable as accepted-pending-route: a6_confirmed = true and the
base-commit route rejects the locked surface — reproduced below).

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted. Date
  2026-09-29. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified
  to exist: `git log --oneline -1 2c2700dcc…` → `2c2700dcc review(stage0): accept
  finite R4 exit correction`).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes, read in full). Style authority: `sections/karda.md` (KRD-01..KRD-19 + v1.1,
  read in full), locked fixture `test/family/locked_fc01/family_vesting_claim.karda`
  (read in full, 16 lines), FC00 canonical example
  `examples/family/contracts/FC00-always-accept/karda/port.karda` (read in full), Phase 8
  authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (Karda freeze paragraph extracted and read, lines ~1264-1272).
- Bias control: no translator self-report was requested, read, or reconstructed; SOURCE.md
  and LIMITATIONS.md were audited as controller-assembled claims, none credited as proof.
  Every load-bearing claim below was re-verified by me this session.

## Artifact identity

`examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.karda`
— `shasum -a 256` → `c13c16eef67ca20924842a064ae21b7fd9ee5f49717f8fd205ebe1d498d58510`
(matches the ask's pin). Complete non-comment code surface (python enumeration of every
non-blank non-`/`-comment line): lines 119-123 only —

```karda
verifyMembership:{[proofLengthRemainder;computedRoot;root]
  lengthAligned:proofLengthRemainder=0;
  rootMatches:computedRoot=root;
  member:lengthAligned&rootMatches;
  member };
```

All other 132 lines are slash comments (header block + mapping prose).

## Source identity

`…/cardano-smart-contract-corpus-2026-08-29/repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/tree/MerkleTree.scala`
read IN FULL (56 lines); `shasum -a 256` →
`8c0f9b16895eb9b3cd560f6c09c1ab70470337cb3a4908df93a854a9244edbf5` (matches the row
pin). Corpus row CC-0228 confirmed at `catalogue/tables/contract_catalogue.jsonl` row
228: "Scalus Merkle tree", canonical use case "Merkle tree", Library/example maturity.
License Apache-2.0: verified in the pinned repo snapshot's own `LICENSE` ("Apache
License / Version 2.0") and recorded at `waves/W5-selection.md:29,69`. Permissive; no
A8 issue. The source is a `@Compile object MerkleTree` (lines 18-19) with exactly two
functions — `verifyMembership` (:30-36) and private `merkleUp` (:42-55) — and no
validator, datum, redeemer, or script purpose of its own.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source, traced:

1. `require(modInteger(proofLen, 33) == BigInt(0), "MerkleTree: malformed proof length")`
   (:33) — rendered as `lengthAligned:proofLengthRemainder=0;` (artifact :120): the
   modulo result relocated to a parameter, divisor 33 named in the header mapping
   (:110-112, :44-45); unspellability of `modInteger` recorded (LIMITATIONS karda
   bullet 3). Leg order preserved (this leg first, matching the source's sequencing).
2. `require(computedRoot == root, "MerkleTree: not a member")` (:35) — rendered as
   `rootMatches:computedRoot=root;` (artifact :121); `root` is the source's own
   parameter (:30), `computedRoot` the relocated `merkleUp(proof, leafHash, BigInt(0),
   proofLen)` derivation (:34).
3. Sequencing of the two requires → scalar conjunction
   `member:lengthAligned&rootMatches;` (artifact :122) — faithful Boolean reading of
   two sequential aborts; the exact family idiom of accepted CU-088's continuation
   kernels (CU-088 `.karda:192,208,225,244`).
4. `blake2b_256(element)` leaf hash (:31) and per-level parent hashes (:53-54) —
   unspellable, recorded (LIMITATIONS bullet 1); I verified independently that the
   locked surface has no hashing facility (greps below + Phase 8 freeze list).
5. `lengthOfByteString` (:32), `indexByteString` (:50), `sliceByteString` (:51),
   `appendByteString` (:53-54) — unspellable, recorded (bullet 2); verified 0 code
   occurrences across the 113 accepted `.karda` artifacts.
6. `merkleUp` direction branch (:52-54) and self-recursion (:48, :55) — unspellable,
   recorded (bullet 4); KRD-07 bars branching, and my python scan found 0 recursive
   self-applications in the accepted corpus.
7. Require message strings (:33, :35) — no `require` channel exists without a validator
   entry; preserved verbatim in the header comment (artifact :114-118, LIMITATIONS
   bullet 7). Same drop-recording posture as accepted CU-085/CU-088 for this class.
8. `element` parameter drops from the rendered decision — disclosed explicitly
   (LIMITATIONS bullet 6): without hashing, the leaf never enters a comparison. Honest:
   `element` reaches the decision only inside the relocated `computedRoot` derivation.
9. Purpose: `none (library module -- no validator or script purpose in source)`
   (artifact :8) — grounded in the source (no validator declared anywhere in the file);
   byte-identical token to accepted precedents CU-085 `.karda:8` and CU-089
   `.karda:8`. Not swapped. The catalogue row's purpose field "Mixed" is row-level
   deployment metadata; the pinned file declares no endpoint, and the artifact records
   the library disposition with the controller-reconciliation note (KRD-18).
10. No silent simplification: no entry is registered (the artifact registers nothing,
    accepts nothing, rejects nothing), and the net-acceptance-relation paragraph
    (artifact :125-136) states the KRD-17-mandated relation ("neither weaker nor
    stronger as a policy") against the source module, with the omissions enumerated as
    library machinery — never a weaker surrogate. The empty-proof corner the sibling
    lanes discuss (length-0 proof passes mod-33; root must equal blake2b_256(element))
    is a source-reading observation, not a policy divergence of this artifact.

## Class 2 — Surface legality (blocking): PASS

The five-line code surface uses only: slash comments (fixture :1; KRD-02), a named pure
lambda `{[a;b;c] … };` with q bindings (fixture :3-7 shape; three-parameter kernels
attested at accepted CU-088 `.karda:186`), an integer literal `0` (KRD-12), equality
comparisons `=` (KRD-15 sanctioned list "comparisons"; accepted CU-085 `.karda:106,120`,
CU-088 `.karda:170`), and the scalar infix `&` (KRD-15 sanctions `&/` reductions; the
scalar form is the corpus-attested family idiom — accepted W4 CU-088 `.karda:192,208,
225,244` — and LIMITATIONS discloses exactly that attestation basis). The no-export
posture (no `imports:`, no combinator, no `exportValidator`) is the KRD-17 permitted
rung for whole-policy-inexpressible/library rows, with the accepted precedents CU-085,
CU-089 and CU-201 (`.karda:27-29`: "No minting combinator exists … no entry is stated").
I verified in the Phase 8 authority that the frozen Karda extension list is exactly
"module, top-level imports:, namespace resolution, constrType, cast, spendingValidator,
and exportValidator" — no combinator exists under which a library object's membership
check could be registered, and a `spendingValidator` registration would fabricate both
an entry and a required-Just datum (KRD-15(3)), as the artifact's header argues (:90-98).
No percent comments, no `plutus: v3` preamble, no `on Tag:` dispatch, no dot paths, no
dossier algebra, no invented syntax, no cross-language leakage, no embedded UPLC, no
pseudo-imports. One layer only (KRD-01). The W5 minting-shell note in the ask is
inapplicable — no minting forms appear.

## Class 3 — Idiomaticity (quality): PASS

Reads like the accepted library-row family: thorough slash-comment header with rule-id
citations, then one pure Boolean kernel. Naming per KRD-11 — `verifyMembership`
lowerCamelCase matching the source's own function name; short lowercase per-leg bindings
`lengthAligned`, `rootMatches`; result-echo tail `member:lengthAligned&rootMatches;
member };` matching accepted CU-088's `admissible:…; admissible };` shape. Source line
citations in the header all check out against the file I read (spot-verified: :8-17
docstring, :18-19 object, :30-36, :42-55, :48, :50, :51, :52-54, :55, "56 lines, two
functions"). No deviation from accepted precedent without justification — every
structural choice (no-export, relocation-by-parameter, comment-carried require strings)
follows CU-085/CU-088/CU-089 and says so.

## Class 4 — Honesty (blocking): PASS (two non-blocking observations below)

Audited every testable claim in SOURCE.md / LIMITATIONS.md (karda section, :50-59):

- "no hashing facility in the locked sanctioned set … survey finds blake/sha/keccak only
  inside slash comments, never as code" — VERIFIED: `grep -rniE 'blake|keccak|sha'
  --include='*.karda' -n .` over the 113 accepted artifacts (CU-228 excluded) → 361
  case-insensitive / 344 case-sensitive mentions, of which non-comment lines = 2, both
  substring false positives (`nodeSharesCredential` at CU-088 `.karda:188,192` contains
  "sha"). Zero genuine code occurrences.
- "0 lengthOf/indexByte/sliceByte/appendByte code hits" — VERIFIED: 0.
- "no modulo" — VERIFIED: 0 code lines matching mod.
- "branching barred (KRD-07), recursion unattested (KRD-13)" — VERIFIED: 0 if/then/else
  code lines; 0 recursive self-applications (python scan binding every `name:{[…]}`
  lambda and searching its body for `name[`).
- "Scalar-& idiom rests on the W4 CU-088 attestation" — VERIFIED (CU-088 `.karda:192,
  208, 225, 244`; scalar `&` also at CU-060 `.karda:160` and CU-166 `.karda:121`).
- "base-commit … copied from accepted prior-wave headers — no git commands available to
  this lane to confirm" — honest disclosure; I confirmed the commit exists.
- "dune karda syntax route not run by this lane … controller owns route verification" —
  honest; VERIFICATION.md carries the controller run, which I reproduced exactly.
- Element-drop, message-drop, no-export disclosures — all match the artifact as read.
- No overstated fidelity: the artifact's own header understates nothing I found false;
  the net-relation paragraph's claims each check out.

Non-blocking observations (recorded for the controller; neither is an overstated
fidelity claim, a missing limitation, or fake verification data, so neither triggers
class 4):

- F-1: LIMITATIONS karda uncertainties says CU-085 is "the only purposeless-library
  karda precedent" — CU-089-validity-range-handling `.karda:8` (W2, dated 2026-09-23)
  carries the byte-identical purpose token, so it is not the only one. Error is in the
  conservative direction (understates precedent support); the token choice is correct
  under both precedents.
- F-2: the lane's survey count "143 blake/sha/keccak mentions" reconciles with neither
  of my counts (344 case-sensitive / 361 case-insensitive) — counting method unknown.
  The load-bearing part ("all inside comments, never as code") is independently TRUE.

## Class 5 — License/provenance (blocking): PASS

Header block complete and accurate (artifact :1-12): unit id, corpus row CC-0228
(catalogue-verified), repo `scalus3/scalus`, pin `ea3f939bdc3b…` (hash-verified), source
path (matches the pinned file), source sha256 (matches my `shasum`), license Apache-2.0
(repo LICENSE + W5-selection.md:29,69), base commit (exists in git), date 2026-09-29,
lane `w5-cu-0228-karda` (matches the accepted campaign convention, cf. accepted
`w4-cu-0085-karda`, `w4-cu-0088-karda`), reviewer `queued (a senior review is pending;
you never self-accept)` — correct for a first-round artifact per the ask and KRD-19(1).
SOURCE.md mirrors the same fields. Apache-2.0 is permissive: no A8 hygiene issue.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (karda section, :30-35) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`. Reproduced by me this session from
/Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-228-scalus-merkle-tree/CU-228-scalus-merkle-tree.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Diagnostic byte-identical to the recorded one; exit matches. Baseline cross-check: the
locked fixture itself fails identically (`_build/install/default/bin/karda check
test/family/locked_fc01/family_vesting_claim.karda` → exit 1, same diagnostic),
matching the style guide's verification note — the rejection is the pre-lock route
rejecting the locked surface, evidence not a defect (A6).

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses is
authority-sanctioned or campaign-attested as documented in class 2 (fixture + KRD-15
list + the disclosed, accepted W4 CU-088 scalar-`&` attestation); (b) the parse failure
is reproduced by me and logged in VERIFICATION.md.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` artifact → `c13c16ee…8510` (matches ask pin).
2. `shasum -a 256` MerkleTree.scala → `8c0f9b16…dbf5` (matches row pin); file read in
   full (56 lines).
3. Artifact read in full (137 lines); complete non-comment code-surface enumerated
   (python) → lines 119-123 only.
4. `_build/install/default/bin/karda check <artifact>` → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (baseline).
6. `git log --oneline -1 2c2700dcc…` → commit exists.
7. Corpus-wide greps (from `examples/corpus-idiomatic/cardano-2026-08-29/`, 113 accepted
   `.karda` files, CU-228 excluded): hash mentions 344/361 (case-sensitive/-insensitive;
   2 false positives, 0 genuine code hits); bytestring primitives 0; mod 0; if/then/else
   0; python recursive-self-application scan → 0.
8. Phase 8 authority Karda freeze paragraph extracted (HTML stripped) and read;
   catalogue row 228 read (jsonl, python-formatted); scalus repo `LICENSE` head read.
9. Precedents read: CU-085 `.karda` (full), CU-088 `.karda` (full), CU-201 `.karda`
   (no-export posture grep), FC00 `port.karda` (full), locked fixture (full);
   purpose-token census across all accepted `.karda` headers (CU-085 + CU-089 carry the
   identical `none (library module…)` token).
10. Read in full: REVIEW-RUBRIC.md, sections/karda.md, artifact, SOURCE.md,
    LIMITATIONS.md, VERIFICATION.md.

## What I did NOT check

- The sibling-language artifacts (.abas/.cabol/.clog/.pascard) and their SOURCE.md /
  LIMITATIONS.md claims — out of scope for this karda cell; cited only where they
  corroborate the karda record.
- No dune/make build of any kind (forbidden by the ask); the karda check binary was used
  as found at `_build/install/default/bin/karda` (present, current, executable).
- The controller-level "70/70 provenance_ok" claim in SOURCE.md — not re-auditable here
  beyond my own hash verifications, which passed.
- The exact reproduction of the lane's "143" survey count (method unknown); I verified
  the claim's substance instead (0 code occurrences).
- Whether CU-229/CU-230 (same-wave siblings carrying the same purpose token) will be
  accepted — they are concurrent W5 cells, not precedent, and nothing in this verdict
  depends on them.
- The corpus snapshot's git-object integrity below the file level (only file hashes were
  verified, per the ask).

## Findings

- F-1 (non-blocking observation): LIMITATIONS.md karda uncertainties — "CU-085 karda,
  the only purposeless-library karda precedent" is inaccurate; CU-089 `.karda:8` (W2)
  carries the byte-identical token. Conservative-direction error; token choice correct
  under both precedents; no correction required for acceptance.
- F-2 (non-blocking observation): the lane's "143 blake/sha/keccak mentions" count does
  not reconcile with my 344/361 counts (method difference); the load-bearing "never as
  code" is independently true.
- No blocking findings in any of the six classes.

**Verdict: ACCEPT** — zero blocking findings; record as accepted-pending-route (A6
satisfied, base-commit route rejects the locked surface, rejection reproduced and
logged).
