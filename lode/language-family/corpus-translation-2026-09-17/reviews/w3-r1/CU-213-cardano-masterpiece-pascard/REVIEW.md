# Senior review — CU-213-cardano-masterpiece × pascard (W3, round 1)

**VERDICT: ACCEPT** (plain accept — the artifact parses clean on the current
route; accepted-pending-route is not needed)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max. Review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md,
  DEFECT-REMEDIATION-PACKET-2026-09-27.md §2). Date 2026-09-27 (review session
  2026-09-28). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
  Campaign plan T-21, W3 review round 1. Reviewer is not the author lane.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.pascard`
- **a6_confirmed: true** — every form the artifact uses is authority-sanctioned
  (FC04-verbatim canonical minting shell, identical to accepted CU-137), and
  the parse gate is reproduced and logged below (the artifact is
  route-register and parses clean; there is no parse failure to log).

## Hashes (run this session, `shasum -a 256`)

- Artifact `d89a406d58ccf49f1a1a9389f203b3664fd0755c14f5ade8eadff3c72ad8e663`
  — matches the ask's expected hash.
- Corpus source `…/repositories/HarmonicLabs/the-cardano-masterpiece/9b10fa17dd0f/src/masterpiece.pebble`
  `c752827bbcfd6fddb1b64904477e9c8a931a52e0301323aa482353f9c7e6f81c` — matches
  the ask's expected hash; file read IN FULL this session (393 lines).
- Locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`
  `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` — matches
  the style guide's `3a8ae2ce…` prefix.

## Class 1 — Fidelity (blocking): PASS

The source is a four-entry Pebble contract (`mint init` :103-161; `RootNft.commit`
:176-249; `LeafNode.edit` :264-336; `Nursery.hatch` :345-391). The artifact
renders the minting genesis under `purpose minting` — the source's own purpose
for that entry (`mint init`), never swapped (A9 ✓). Every policy-bearing element
of the source is either traceable in the artifact or recorded in LIMITATIONS.md
(pascard section); nothing silently simplified:

- **Genesis pin** (source :108 `assert tx.inputs[genesisUtxoIdx].ref ==
  this.genesisUtxo`) → artifact :82 `require Context.Tx.AuthoritySpent("<64-zero
  hex>", 0)`. The parameter `genesisUtxo: TxOutRef` (:94) has no form on a
  minting endpoint (no datum to relocate to), so the disclosed 64-zero
  placeholder is the PAS-21(3) disclosed-placeholder branch (CU-019's 56-zero
  key-hash const is the pinned analog; CU-137 carries the byte-identical
  64-zero AuthoritySpent literal). Header :24-27 states it is an instantiation
  placeholder, not a source value. The membership-vs-positional-index delta is
  disclosed (LIMITATIONS pascard bullet "AuthoritySpent pins the genesis
  reference by membership…"). Placeholder index-0 assumption disclosed in lane
  uncertainties.
- **Exact mint** (:113-117, 84 leaf markers + (100) + (222) = 86 units — count
  re-verified at :113-116 against `N_LEAFS = 84` at :43): recorded inexpressible
  (PAS-11 forbids expected-mint value comparison; PAS-15(12) Value ops).
  `MintsExactlyOne()` deliberately NOT added — correct fidelity call: the guard
  would reject the source's own 86-unit genesis transaction; the CU-104
  precedent cited is real (CU-104 `.pascard` header :22-24 records exactly this
  multi-unit rationale; verified this session).
- **Genesis output checks** (:119-158): recorded inexpressible (PAS-12 no output
  scan; PAS-15(8) no Option/map lookup; no byte hashing/concat). Accurate —
  none of these forms exist in either sanctioned register.
- **commit / edit / hatch**: recorded untranslated with per-leg, line-cited
  descriptions I verified against the source (reference-input cursor walk
  :204-235; stewardship ref-input + signer membership :294-307; per-row
  byte-slice walk :314-335; marker conservation :352-390). Parameters
  `stewardshipContractHash`/`bmpHeader` recorded unconsumed, nothing fabricated.
- **Constants/literals**: 84/12/1008/12096 verified at :43-46; the stale
  1024×1024/128-leaf/8192-B header comments (:1-38 and scattered, e.g. :99,
  :252, :340) against the governing code constants is accurately documented in
  header :3-6 and LIMITATIONS; token-name/metadata byte literals recorded as
  no-const-form gaps.
- **Net acceptance relation** stated per PAS-19: minting leg weaker, spending
  legs stronger — I judge this compound claim accurate for the final bytes (a
  substituted-in genesis ref accepts any shape; every spending invocation of a
  minting-purpose script rejects structurally).

## Class 2 — Surface legality (blocking): PASS

Final shell is exactly the canonical W3 minting shell the review ask sanctions
(program / `params Context` / `purpose minting` / `begin`, **no** `plutus v3`
pragma):

- FC04 `examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:1-4`
  is the identical shell; the require form is FC04:5 verbatim
  (`Context.Tx.AuthoritySpent("<64-hex>", 0)`; PAS-11 DO).
- Accepted W3 precedents CU-020 and (byte-identical modulo program name)
  CU-137 carry the same shell; CU-137's require line is character-identical to
  CU-213's including the 64-zero literal.
- The 64-hex literal is exactly 64 chars (measured with awk/`length()`).
- No `uses`, no foreign entry points, no embedded UPLC, no invented helpers
  (A7 ✓); bare final `accept`, `require …;` guard punctuation per PAS-07.
- Phase 8 authority `PHASE8-DESIGN-ACTIONS.html`: grepped — it contains no
  mention of `AuthoritySpent`/`MintsExactlyOne`, so their sanction rests on the
  FC04 example + style guide PAS-11 + the accepted CU-020/CU-137 shapes (which
  the W3 review ask itself names as the sanctioning precedent set). Recorded as
  checked-and-absent, not assumed.

## Class 3 — Idiomaticity (quality): PASS

- Program name `CardanoMasterpiece` = unit slug in PascalCase (PAS-14);
  `(** … *)` provenance header with all A1 fields (PAS-02); role shell identical
  to the closest accepted precedent (CU-137) — no unexplained deviation from
  campaign convention (the one deviation from FC04, omitting
  `MintsExactlyOne()`, is precedent-backed by CU-104 and fidelity-correct,
  disclosed in header and LIMITATIONS).
- Cosmetic observation (non-blocking): header :52 and LIMITATIONS cite
  "PAS-15(6),(8),(11)" / "PAS-15(6),(11)" for byte-slice/list gaps — lists are
  PAS-15(9), and byte-slicing has no numbered item (it is a golden-law gap).
  The gap claims themselves are true; only the rule numbering is loose.

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md/LIMITATIONS.md (pascard) claim audited; none
overstated, none fabricated:

- Hash claims re-verified by me (above). "86 units" re-derived from :113-116 +
  :43. Constants and stale-comment discrepancy verified at :43-46 vs :1-38.
  Entry line-ranges verified. CU-201 and CU-104 precedent citations verified
  real (CU-201 `.pascard:31-39` era-first minting shell with
  AuthoritySpent; CU-104 header :22-24 multi-unit rationale).
- "Parse gate NOT run - the ask forbids running parsers; the controller
  verifies. Hash check WAS run and matched" — consistent with VERIFICATION.md
  being controller-run; nothing misrepresented as lane-executed.
- License "unknown": full-tree `find` over the pinned repo found no top-level
  LICENSE/COPYING (only the vendored `aiken-port/build/packages/aiken-lang-stdlib/LICENSE`,
  which licenses the stdlib, not this repo) and no `"license"` key in
  package.json — "unknown" is accurate; the W3 unknown-license rows carry the
  recorded 2026-09-23 user authorization (waves/W3-selection.md :39,182).
- VERIFICATION.md pascard data reproduced exactly (see Class 6).

## Class 5 — License/provenance (blocking): PASS

Artifact header :65-76 carries unit-id, corpus-row, repo, commit, path,
source-sha256, license, purpose, base-commit, date, lane; `reviewer: queued` is
correct for a first review round (PAS-21(1)). Lane id `w3-cu-0213-pascard`
matches the wave-unit-language convention and the sibling W3 lanes (CU-020
`w3-cu-0020-pascard`, CU-104 `w3-cu-0104-pascard`). SOURCE.md A1 block complete
(:3-12); corpus row data cross-checked against
`catalogue/tables/contract_catalogue.jsonl` (CC-0213, Cardano Masterpiece,
Pebble, Minting + spending) and `waves/W3-selection.md` :99 (row 24, W3,
unknown license user-authorized). "W1-candidate" in SOURCE.md :5 is the
selection doc's own promoted-row terminology (W3-selection :44), not a wave
mismatch.
- Non-blocking observation: SOURCE.md :26 pascard purpose annotation reads
  "**Purpose (header):** Source is a four" — a truncated controller-assembled
  sentence. The artifact's own header field (`purpose: minting`) is correct and
  unambiguous, and purpose is not a class-5 required SOURCE.md field, so this
  does not block; the controller should complete the sentence (e.g. "minting —
  source init rendered; three spending entries gapped").

## Class 6 — Parse evidence (blocking): PASS

Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`, exactly as the
ask names it:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.pascard
name: CardanoMasterpiece
params: [Context]
body: [require; accept]
EXIT=0
```

Matches VERIFICATION.md pascard (exit 0, parsed-clean, first diagnostic
`name: CardanoMasterpiece`). The binary is a live symlink into
`_build/default` and ran without staleness complaints; no build was attempted
(per the ask).

## Controller gate-fix audit (disclosed r1 normalization)

The disclosed fix (dropped `plutus v3` pragma, moved `params Context` before
`purpose minting`) is a route-shell-only edit: the two policy-bearing lines
(the `AuthoritySpent` require and the bare `accept`) are exactly the lane's
disclosed policy, and the final shell matches accepted CU-020/CU-137 verbatim
— the unique sanctioned repair for the known v3-pragma-plus-mint-forms grammar
failure. I judge the normalization preserves the lane's expressed policy and
introduced/masked no finding: my independent parse, shell comparison, and
source-fidelity audit above are all run on the final bytes. Limitation: the
pre-fix bytes are not separately recoverable — `git log` shows the artifact
only in commit `fca30f675` ("W3 wave authoring (T-19) … controller r1 gate
passed") and `git diff HEAD` on the path is empty, so the fix landed inside
that commit; recorded as not checked rather than assumed.

## Checks run this session

1. `shasum -a 256` on artifact, corpus source, locked fixture (all match; see above).
2. Full read of `src/masterpiece.pebble` (393 lines).
3. Full reads of artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. `shasum`/awk length check of the 64-hex AuthoritySpent literal (64 chars).
5. Reads: REVIEW-RUBRIC.md, sections/pascard.md (all PAS rules),
   locked_fc01 fixture, FC04 port.pascard, CU-201/CU-020/CU-137/CU-104
   artifacts.
6. `_build/install/default/bin/pascard parse <artifact>` from repo root —
   exit 0, `name: CardanoMasterpiece` (full output above).
7. `git log`/`git diff HEAD`/`git status` (read-only) on the artifact path.
8. Catalogue cross-check (`contract_catalogue.jsonl`,
   `contract-source-map.jsonl`, `waves/W3-selection.md`).
9. Full-tree `find` for LICENSE/COPYING in the pinned repo + package.json
   license-key grep.
10. `grep` of PHASE8-DESIGN-ACTIONS.html for AuthoritySpent/MintsExactlyOne
    (absent — recorded).

## What I did NOT check

- The unit's other four language artifacts (cabol/adabasic/karda/cardalog) —
  out of scope for this pascard review; their LIMITATIONS sections were used
  only where they bear on shared unit facts (license).
- Any execution/semantics of the compiled artifact beyond the parse gate
  (campaign gate is parse-level; no interpreter run).
- The translator's self-report (not in the repo; per bias control it was
  neither requested nor reconstructed — SOURCE.md/LIMITATIONS.md were audited
  as controller-assembled claims, none credited as proof).
- The pre-controller-fix artifact bytes (not recoverable from git; see
  gate-fix audit).
- Off-chain ABI claims in sibling-language LIMITATIONS sections
  (offchain/contracts.ts tag numbering) — irrelevant to the pascard artifact,
  which binds no redeemer.

## Findings summary

Blocking findings: none. Non-blocking observations for the controller:
1. SOURCE.md :26 pascard purpose annotation truncated ("Source is a four") —
   complete it controller-side; artifact header already correct.
2. Loose PAS-15 rule numbering for list/byte-slice gaps (PAS-15(11) cited
   where (9) fits; byte-slicing is a golden-law gap with no numbered item) in
   artifact header :52 and LIMITATIONS pascard — true gaps, imprecise citation;
   fix only if the ledger is touched anyway.

**Verdict: ACCEPT** — the artifact may be recorded accepted (a6_confirmed
true; route parses clean, so plain accept, not accepted-pending-route).
