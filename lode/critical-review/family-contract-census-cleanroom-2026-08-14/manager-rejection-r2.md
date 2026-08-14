# Manager review: C32 clean-room census candidate R2

Date: 2026-08-14

Verdict: **REJECTED after independent Sol xhigh review**

## Candidate

- Controller base: `62afc303bcd59ecc82c1c33d93becb28b9b26471`
- Candidate tip: `ea967f2d02e10d2e5db5649a55178da53d8534e6`
- Branch: `language/c32-census-cleanroom-r2-20260814`
- Worktree:
  `/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r2-20260814`
- Candidate commits:
  - `9c743bb43` Add FC00-FC07 family coverage census authority
  - `397c3aa8f` Enforce Karda census ownership boundary
  - `ea967f2d0` Record deferred Karda parser boundary
- Push/deployment: none

The three candidate commits are forensic-only. Do not integrate them. The
candidate has useful inventory data, but its promotion checker can accept
fabricated L4 evidence. Green nominal commands are therefore not acceptance.

## Independent Sol xhigh result

- Model: `gpt-5.6-sol`
- Effort: `xhigh`
- Mode: read-only, ephemeral
- Started: `2026-08-14T07:30:01Z`
- Finished: `2026-08-14T07:43:12Z`
- Exit: 0
- Preserved response: `sol-xhigh-final-review-r2.md`
- Preserved response: 7,314 bytes,
  SHA-256 `c9891980df66aa8cab31f549d516f9967060c9a71def1aa7eaa18198474d399d`
- Raw response: 7,313 bytes,
  SHA-256 `ff123c7992d8c9b88bc86d8f5c98dab695d73b163df2b21d936fc65c3710591e`
- Raw events: 939,056 bytes,
  SHA-256 `5e3633654331d8f894700b3cb2f5ef0635265c043f1ff08ed31702dc7addc527`
- Raw stderr: 0 bytes,
  SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`

The response is preserved verbatim except for the repository's conventional
final newline. The raw byte count and digest above bind the original output.

Sol verdict: **FAIL**. It independently reproduced the two most serious
manager findings and found additional authority defects.

## Blocking findings

### 1. Fabricated evidence promotes a live cell to L4

The production audit accepts shape-correct but unauthenticated evidence:

- any 40 hexadecimal characters as `reviewed_commit`;
- arbitrary 64-character artifact, outcome, and boundary digests;
- a self-authored route receipt;
- one ordinary tracked README reused as the dossier and every L4 fact;
- `synthetic=false` as an authored Boolean rather than a derived property.

After recomputing stored manifest digests, FC00/PasCard promoted to L4 and the
normal `--audit` command exited 0. The hidden `--allow-synthetic` switch was not
used. This is a production promotion backdoor.

### 2. The semantic/vector authority is incomplete

The manifest contains 113 vectors, but its required-case table is authored by
the same authority that the checker validates. A required-control census found
16 missing controls. Examples include FC01 deadline-minus-one, FC02 missing
`!` and extra NUL, FC04 authority and quantity isolation, FC05 independent
time/payment failures, FC06 minus-one and plus-one signer controls, and FC07
separate datum/redeemer noninterference. FC05 is also split into claim and
cancel implementations although the frozen policy specifies one validator with
redeemer dispatch.

### 3. Language ownership can be relabeled

The checker does not derive a source's language from its tracked path and
extension. Relabeling prohibited `.karda` source `SRC-066` as PasCard, then
recomputing the corpus digest, made the real audit exit 0. The generated report
still printed a hard-coded Karda count. This bypasses the Karda no-table gate.

### 4. Invalid authority can look like expected incompleteness

Nested manifest types are used before strict validation. Setting
`legacy_snapshot` to null causes an uncaught `TypeError`. Direct completeness
exits 1, and the Make wrapper maps that to `EXPECTED-INCOMPLETE` instead of an
audit error. Malformed authority and honest L0 incompleteness are not disjoint.

### 5. Equal-byte source collisions are not mandatory

The census contains eight equal-byte source pairs with no `duplicate_of` link.
The checker verifies a link only if the manifest author supplies one; it does
not independently derive byte-collision groups and require an explicit equality
classification.

### 6. Several negative tests miss their stated seam

The candidate's symlink cases can fail at path normalization before testing the
symlink boundary. Some digest mutations also stale a live source digest, so the
intended isolated gate is not established. The synthetic L4 fixture shows only
that a hidden flag allows ceremonial evidence; it does not protect the normal
audit path that accepted the fabricated non-synthetic L4 mutation.

## Confirmed useful facts

- Live frontend inventory: PasCard 49, AdaBasic 22, Karda 19, CardaLog 17.
- Authority inventory: 107 frontend sources plus eight CABOL sources = 115.
- Reference inventory: ten tracked Aiken sources.
- Matrix: 32 ordered policy/language cells, all honestly L0.
- All ten policy variants include six ABI boundary categories.
- Every live byte count and SHA-256 matched.
- Recomputed roots matched the candidate:
  - semantic:
    `e33271ea4a57d098d44ed7c67c38d0732d346adafc3c4b571f6a2af97b148a8f`
  - vector:
    `3a10c68f35399f56740c7317ab467baf4ea7a17c55699eee7245600dade621c2`
  - corpus:
    `1d3212b7ad3436af98474f8f04ad5651f8163e9490325d5fc370bdf98c701861`
- The Karda classifier correctly recognized the 11 live retired-table sources
  and removed their policy, variant, implementation, and true-to-form claims.
- The generated report clearly says that the public Karda compiler still
  accepts the retired table syntax.
- The four legacy snapshot hashes remained exact.
- The candidate diff stayed inside its ACL, changed no frontend/product file,
  had no attribution trailers, and passed `git diff --check`.

These facts are useful for a later clean-room rebuild. They do not make the
candidate checker safe to integrate.

## Manager command outcomes

- Python compile: exit 0.
- C32 self-test: exit 0, 46 reported mutations.
- C32 audit: exit 0.
- C32 generated check: exit 0.
- Direct completeness: exit 1, expected incomplete for the valid L0 authority.
- Make completeness: exit 2, expected RED for the valid L0 authority.
- Direct malformed authority: exit 2 for the tested schema mutation.
- Make malformed authority: exit 2 with `AUDIT-ERROR` for that mutation.
- Sol's `legacy_snapshot=null` mutation: direct exit 1 with uncaught
  `TypeError`; Make exit 2 with the wrong `EXPECTED-INCOMPLETE` marker.
- Fabricated non-synthetic L4 mutation: exit 0, blocking bug.
- Karda-to-PasCard relabel mutation: exit 0, blocking bug.
- Legacy generated audit and hash checks: exit 0.
- Legacy full self-test: exit 2 because the clean worktree can build
  `src/pascard/pascard_main.exe` but `dune exec --no-build -- pascard` cannot
  find the public install alias. This appears to be a pre-existing legacy test
  seam, not proof that the candidate is valid.
- `git diff --check`: exit 0.

## Luna evidence

Two actual Luna implementation attempts were used. No third attempt is
authorized.

Attempt 1:

- Log root: `/tmp/cabol-c32-census-r2-luna-direct-attempt1-20260814`
- Original tip `ffa23fcd`; rebased equivalent `9c743bb43`
- Response: 1,801 bytes,
  SHA-256 `d5f3bf08227abe6d7c141e97c9399530d6261ce75c09bd65813249144631a106`
- Metadata: 642 bytes,
  SHA-256 `d0be62e65c4e6bff206f1dd4cf252df26e295b52e4497e2752545cd70a1a6d9e`
- Stderr: 73,358 bytes,
  SHA-256 `f8b25f676d8778cc96f65cbcd4c80d4e44b4c4d3bc03710f89117195e5e4a6d7`
- Events: 736,270 bytes,
  SHA-256 `b23e96d1972f2a5e81f8a79318b09467b5c8ca6262e074f888476d189ddfce14`
- Manager rejection: retired Karda table rows still carried policy ownership.

Attempt 2:

- Log root: `/tmp/cabol-c32-census-r2-luna-direct-attempt2-20260814`
- Original tip `1617ebcb`; rebased equivalent `397c3aa8f`
- Response: 1,064 bytes,
  SHA-256 `daa643245f02cc0261284178253a27f5d8801bc2dbf6191f24b347f4e2a81b2c`
- Metadata: 730 bytes,
  SHA-256 `028a69af15c0f7fb00d3f4253526d2e86d069d15271236a172af0b57a6c2fd9b`
- Stderr: 3,094 bytes,
  SHA-256 `7185d5b52a2654717188bd7117943670c89a0cb05d070728add95861256d61bb`
- Events: 398,239 bytes,
  SHA-256 `65ee18fb776314beb1869164ae086c69aa93c7f54a883291fac06ea4d36e3e36`
- Manager acceptance of the narrow Karda association repair did not accept the
  complete candidate.

The earlier Copilot adapter quota response and stale Codex adapter flag failure
occurred before model execution. They are adapter diagnostics, not Luna
implementation attempts.

## Clean-room R3 architecture recommendation

Do not salvage this checker. Build R3 from the frozen review and the verified
inventory facts, not from the rejected implementation.

1. Freeze policies and required vectors in checker-owned typed constants. The
   manifest can supply observed cases, but it must not define its own required
   cases. Include every frozen isolated semantic control before level logic.
2. Derive language, scope, and kind from an independently enumerated tracked
   path inventory. Treat the manifest values as assertions that must match the
   derivation. Derive source counts in the report; never hard-code them.
3. Make evidence references content-addressed and externally bound. A review
   must name a real ancestor commit, bind the exact reviewed diff/tree and
   source/policy roots, use a distinct tracked dossier, and carry a separately
   generated review receipt. A manifest Boolean cannot declare evidence real.
4. Derive L1-L4 only from validated live files and receipts. Remove
   `--allow-synthetic` from the production checker. Put synthetic promotion
   tests in a separate test-only module that calls pure derivation functions.
5. Give the validator one typed error boundary. Parse and validate every nested
   type before table construction. Use distinct direct exits: 0 complete, 1
   honest incomplete, 2 invalid authority. Make must preserve those classes in
   text even though GNU Make itself normalizes failed recipes.
6. Derive equal-byte groups independently and require each collision group to
   have an explicit reviewed duplicate/equivalence classification.
7. Use real isolated mutations: valid symlink paths for the symlink gate,
   otherwise-fresh digests for digest gates, one artifact held constant across
   L3 vectors, and an end-to-end forged-L4 negative through the normal audit.
8. Generate the coverage report, language status, and specification views from
   one accepted authority. Check all generated views for drift.

R3 should stop after a correct 115-row, 32-cell L0 census if genuine external
review/route/artifact receipts do not yet exist. Honest L0 is the expected
result. Promotion infrastructure must reject ceremonial evidence before any
frontend coverage work uses it.

## Claim boundary

- Accepted FC00-FC07 matrix: absent; this candidate is not integrated.
- Candidate-local matrix: 32/32 L0 only.
- Karda language decision: SQL/table syntax is retired from Karda and reserved
  for a future separate CardaSQL language.
- Karda public parser: still accepts retired table syntax; parser removal R3 is
  DEFERRED after two GLM dispatches failed before implementation.
- No existing language-coverage counter changes.
- No push or deployment.
