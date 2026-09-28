# Senior review — CU-213-cardano-masterpiece × karda (W3 round 1)

**VERDICT: REVISE** — **a6_confirmed: false**

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2).
- Date: 2026-09-27. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
  W3 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.karda`
  (sha256 `b733238beef2086612ec866de42f9984486052ed2ad6807721b9ff7ea6b9e928` — verified this session).
- Corpus source of record: `HarmonicLabs/the-cardano-masterpiece` @
  `9b10fa17dd0fbb3cd3e71fe7fcdf7b1351a4fcab`, `src/masterpiece.pebble`
  (sha256 `c752827bbcfd6fddb1b64904477e9c8a931a52e0301323aa482353f9c7e6f81c` — verified
  this session; read in full, 393 lines).
- Bias control: the translator's self-report was not in the repo and was not requested or
  reconstructed. SOURCE.md and LIMITATIONS.md were audited claim-by-claim against reality;
  none of their claims was credited as proof.

---

## 1. Class 2 — Surface legality (blocking, A3/A7): **FINDING F-1 → REVISE**

**The artifact's only policy-bearing code line uses an unsanctioned operator spelling:
`==`.**

- Artifact `CU-213-cardano-masterpiece.karda:114`:
  `require["root version must be 1";(datum`version)==1];`
- No authority sanctions `==` on the locked Karda surface:
  - Locked fixture `test/family/locked_fc01/family_vesting_claim.karda:4-5` uses only
    `in` and `>=` (fixture sha256 verified `ad279f33…d0b6153`, matches the style guide's pin).
  - The FC canonical examples spell q equality **`=`**:
    `examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda:14`
    (`by_index: tx\`inputs\`index = 0`), `:16` (`authority_once: (+/ int' authority_matches) = 1`),
    `:22` (`current_quantity = 1`), and
    `examples/family/contracts/FC05-vault-claim-cancel/karda/claim.karda:9`
    (`matches: credentials = "ben"`). Zero occurrences of `==` in any FC karda file.
  - The karda route's own operator token set is `[=; <>; <; >; <=; >=]` — no `==`
    (`src/karda/surface.ml:417`).
  - Across all ~65 accepted corpus `.karda` artifacts, code uses only `>` (12×) and
    `>=` (7×) in `require` lines; `==` appears in exactly one artifact's code — this one
    (the `==` hits elsewhere are comment prose quoting source code).
  - The Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, "Karda actions"): "All policy
    expressions remain q-shaped"; the migration ledger
    (`lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`) and
    campaign `HARNESS.md` contain no `==` sanction (grep, zero hits each).
- The spelling is Pebble's own equality operator carried over verbatim — the source pins
  the version with `assert ver == 1` (`src/masterpiece.pebble:154`) and
  `assert newVer == 1` (`:244`). This is exactly the cross-language leakage class 2 exists
  to catch, and it sits in the file's sole stated guard (KRD-15's "record, never invent"
  and the plan §3 "no invented syntax" law).

**Exact correction (mandatory), artifact line 114:**

```
  require["root version must be 1";(datum`version)=1];
```

citing the FC04 equality spelling (`port.karda:14,16,22`) and the route's operator set.

Everything else in the file is sanctioned and fixture-shaped: `imports:`PlutusV3`MasterpieceDatumV1;`
(:107, fixture :2 form), `commitLogic:{[tx;datum] … };` (:110-121, fixture :3-7 form,
lowerCamelCase per KRD-11), parenthesized symbol-key lookup left of an infix operator
(KRD-06), `0b` final Boolean atom under the KRD-17(b) fail-closed posture, the
`spendingValidator[MasterpieceDatumV1.RootNft; commitLogic]` combinator application
(:125-128, fixture :10-13 form), and the two-argument
`exportValidator[\`compiledValidator;compiledValidator]` registration (:131, fixture :16,
KRD-05). All comments are q slash comments (KRD-02); no pre-lock vocabulary (`plutus: v3`
preamble, `on Tag:` dispatch, percent comments) appears (KRD-01), and no minting forms are
attempted — the W3 v3-pragma-plus-mint-forms trap does not arise on this artifact because
karda has no minting combinator at all (KRD-15(2)) and the artifact registers only a
spending entry.

## 2. Class 1 — Fidelity (blocking, A2/A9): **no finding**

- **Subject legitimacy:** `RootNft.commit` is a genuine spending endpoint of the source
  (`src/masterpiece.pebble:176` `spend commit(`). Purpose `spending` is preserved, never
  swapped; the MINTING `init` drop is honestly recorded (`LIMITATIONS.md` karda section,
  first bullet, with KRD-15(2) and the CU-084/CU-201 posture).
- **The stated guard traces:** the version pin is real policy — `:154` (`assert ver == 1`,
  genesis) and `:244` (`assert newVer == 1`, every continuing root). The transposition onto
  the **spent** datum is disclosed in the header (:51-57) AND LIMITATIONS ("Transposition:
  … recorded deviation"), and is sound: the root UTxO exists only via `init` (which mints
  the (100) reference NFT once, `:113-140`) and evolves only via `commit` (which requires
  `newVer == 1`); `edit`/`hatch` cannot touch it (they require leaf/nursery markers,
  `:274`, `:356`). So on every source-admissible history the spent root carries version 1
  and the transposed guard rejects nothing the source accepts. Moot in effect anyway under
  the `0b` posture.
- **Dropped legs all recorded, with accurate line citations:** I re-verified every source
  line the header and LIMITATIONS cite against my full read of `masterpiece.pebble` —
  exact-mint `:113-117`, genuine-root checks `:186`/`:189-193`, leaf-marker checks
  `:218`/`:274`/`:356`, CID-sync walk `:204-235`, metadata lookups `:246-248`, ipfs helpers
  `:40`/`:76-89`, all-white chunk `:69-72`, edit body `:269-335`, hatch body `:346-390`,
  token names `:48-59`, params `:93-95`, `cidV1Raw` `:289`, stewardship refs `:301-305`,
  byte slices `:328-334`. All match. Each dropped leg is a genuine expressibility gap of
  the locked surface (input/output/value/reference-input/map/bytes views and redeemer
  access are outside the KRD-15 sanctioned set).
- **Datum module record independently corroborated:** the pinned repo's own offchain ABI
  `offchain/contracts.ts` `rootDatum` builds `new DataConstr(0, [DataMap(...), new DataI(1),
  new DataConstr(0, [DataList(leafCids), DataB(rawCid)])])` — confirming the artifact's
  record of RootNft as constr tag 0 with fields metadata, version (bare integer), extra
  (nested [leafsCids list, rawCid bytes]) in source order (`masterpiece.pebble:165-169`,
  `:62-65`). The header's tag-0 claim is fact, not just declaration-order inference.
- **Constants:** the artifact follows the governing code constants (84 leaves, 1008 wide,
  12 rows/leaf, 12096-byte chunks, `:43-46`) over the stale file-top prose (128/1024/8/8192,
  `:1-38`), and records the discrepancy — verified correct in both directions.

## 3. Class 3 — Idiomaticity (quality, A4): **no finding beyond F-1**

The file reads like the fixture and the accepted CU-211/CU-212 family: four-part skeleton,
provenance slash-header, mapping/subject/posture paragraphs, module-record paragraph,
guard with distinct message, explicit entry registration. The unused `tx` parameter in
`commitLogic:{[tx;datum]` is correct, not an omission: the source's commit is
permissionless and timeless — no `requiredSigners` and no validity read anywhere in its
body (`:179-248`) — and the header says so and invents no surrogate condition (KRD-09,
KRD-10 anti-surrogate rule, correctly cited). The subject-choice disclosure (commit as
CIP-68 anchor, edit/hatch/init dropped) follows the CU-212 multi-endpoint convention; the
one-file-per-unit structure is the campaign reality (every unit dir has exactly one
`.karda`), so the "one-file interlock" claim holds.

## 4. Class 4 — Honesty (blocking, A2/A10): **no blocking finding; one non-blocking observation (O-1)**

- VERIFICATION.md's karda row is genuine — reproduced exactly this session (see §6).
- Every testable SOURCE.md/LIMITATIONS.md claim audited holds: provenance fields match
  my own hash runs; "Purpose (header): spending" matches artifact :8; the LIMITATIONS
  gaps match the sanctioned-set audit above; no identity/bytes literal is embedded in the
  artifact (KRD-12/KRD-19(3) compliance — the file contains no key hashes and no token-name
  byte strings); no foreign ipfs/rect imports appear (A7 — only the PlutusV3 adapter and
  the datum module are imported); the lane's "Route check NOT run" statement is consistent
  with campaign law (lanes never run parsers; the controller's VERIFICATION.md run exists
  and reproduces).
- **O-1 — comment precision (non-blocking).** Header :81-84 asserts "Every
  source-admissible commit syncs at least one leaf CID into the continuation and repins
  the image URI". A no-op commit appears source-admissible: with `commitRefIdxs = []`,
  `remaining = 0` throughout (`:204-235`), the walk asserts only that the continuing CID
  list equals the spent one elementwise, and a faithfully reproduced root datum
  (same leafsCids, same rawCid, same metadata) passes every remaining assert (`:237-248`;
  the redeemer encoding `mpCommit = new DataConstr(0, [new DataList(...)])` in
  `offchain/contracts.ts` accepts an empty list). The fail-closed conclusion is unaffected
  — an identity commit is equally unverifiable on this surface (verifying datum
  reproduction needs the output/inline-datum views recorded as gaps) — and the net-relation
  sentence in LIMITATIONS ("rejects every commit; … accepts nothing the source accepts and
  nothing it rejects") remains true. Since the file must be touched for F-1 anyway, the
  revise lane should reword that clause (e.g. "Every source-admissible commit either syncs
  leaf CIDs or must reproduce the root datum verbatim — a continuation this surface cannot
  verify either"). Not itself a REVISE trigger: it misstates a premise of a posture
  argument, not the fidelity of what is rendered.

## 5. Class 5 — License/provenance (blocking, A1/A8): **no finding**

Header block complete and correct: unit id, corpus row CC-0213, repo, commit, path,
source sha256 (matches my verification), license `unknown` (verified: no LICENSE/COPYING
file anywhere in the pinned tree — `find … -iname "*license*" -o -iname "COPYING*"`
returned nothing), purpose, base commit, date 2026-09-27, lane `w3-cu-0213-karda` — which
**matches** the ledger row (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-213
karda row lane `w3-cu-0213-karda`; read-only check), so the CU-212-style lane mismatch
does not arise. Reviewer field `queued` is correct for a first-round artifact (KRD-19(1)).
No GPL/AGPL hygiene issue (license unknown, recorded as such).

## 6. Class 6 — Parse evidence (blocking, A5/A6): **gate present and reproduced; A6 fails only on F-1**

Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

Exit 1 and diagnostic match VERIFICATION.md's karda row verbatim. Baseline reproduction:
the locked fixture itself gets the identical rejection
(`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
→ same diagnostic, exit 1), confirming this is the documented pre-lock-route behavior
(style guide §Verification note, HARNESS baseline 2026-09-22), not an artifact-specific
defect. **a6_confirmed is nonetheless false**: the A6 conjunction requires *every*
locked-surface form the artifact uses to be authority-sanctioned, and the `==` of finding
F-1 is not.

---

## Verdict summary

| # | Class | Finding | Disposition |
|---|---|---|---|
| F-1 | 2 Surface legality | `==` at artifact :114 — unsanctioned operator spelling (Pebble leakage) in the sole stated guard | blocking → REVISE; correction `==` → `=` |
| O-1 | 4 Honesty (precision) | "Every source-admissible commit syncs at least one leaf CID" overlooks the no-op commit (empty `commitRefIdxs`, reproduced datum); posture conclusion unaffected | non-blocking; reword in the same revise touch |

**REVISE** — one exact correction (artifact line 114:
`require["root version must be 1";(datum\`version)=1];`), plus the O-1 rewording while the
file is open. No honesty, fidelity, license, or parse-evidence breach; the artifact is
otherwise fixture-faithful, honestly limited, and correctly provenanced. After the
correction lands, this artifact qualifies as accepted-pending-route on A6 grounds (the
route rejection is documented, reproduced, and — post-fix — every form is sanctioned).

## Checks run

1. `shasum -a 256` artifact → `b733238beef2086612ec866de42f9984486052ed2ad6807721b9ff7ea6b9e928` (matches ask).
2. `shasum -a 256` corpus source → `c752827bbcfd6fddb1b64904477e9c8a931a52e0301323aa482353f9c7e6f81c` (matches expected); source read in full (393 lines).
3. Artifact read in full (131 lines); structure audited line-by-line against the locked fixture, the Phase 8 authority quotes, and style-guide rules KRD-01..KRD-19.
4. Every source-line citation in the artifact header and LIMITATIONS karda section re-verified against the full source read (all accurate).
5. `offchain/contracts.ts` (pinned repo) read — `rootDatum`/`mpCommit` corroborate the datum record and the O-1 analysis.
6. License absence check: `find` over the pinned repo tree for LICENSE/COPYING → none.
7. Parse gate reproduction: `karda check` on the artifact (exit 1, diagnostic verbatim per VERIFICATION.md) and on the locked fixture (identical; fixture sha256 matches style-guide pin).
8. Comparison-operator inventory: `require`-line operators across all corpus `.karda` artifacts; `==`/`=` code uses across FC00–FC07 karda files; `src/karda/surface.ml:417` operator token set; grep of migration ledger and HARNESS.md for `==` sanction (none).
9. coverage.jsonl (read-only): CU-213 karda row lane `w3-cu-0213-karda` matches the artifact header.

## Not checked

- No dune build or make was run (forbidden by the ask); the existing
  `_build/install/default/bin/karda` was used as-is — it was present and functional.
- The four sibling-language artifacts of CU-213 (cabol/pascard/adabasic/cardalog) are out
  of scope for this review; only their SOURCE.md rows were read.
- Whether `MasterpieceDatumV1` resolves in a future installed module set was not verified
  (no installed module set exists at the base commit; the document-not-emit module-record
  convention matches all ~65 accepted corpus karda artifacts and CU-006/CU-211 precedent,
  and the record's content is independently corroborated by the offchain ABI — treated as
  campaign convention, not fabrication).
- The empty-commit admissibility reading (O-1) is static analysis of the Pebble source; no
  corpus or contract code was executed (law: corpus root is read-only).
- The campaign ledger's unit-level provenance pre-resolution ("120/120 provenance_ok") was
  not re-verified beyond this unit.
