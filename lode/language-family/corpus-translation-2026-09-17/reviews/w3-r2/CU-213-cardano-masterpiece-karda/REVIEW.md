# Senior review — CU-213-cardano-masterpiece × karda (W3 round 2, FINAL per L-5)

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed true, route rejects as
documented) — **a6_confirmed: true** (with the execution caveat of F-2 below,
disclosed in full)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md).
- Date: 2026-09-28. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 2 (campaign plan
  T-21/L-5 — second and final revise round).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.karda`
  (sha256 `e9603b22e04f7d3bd3fb868c4c2e13dab7404ee7da8b6273a6d79ef51b729022` —
  verified this session, matches the ask).
- Corpus source of record: `HarmonicLabs/the-cardano-masterpiece` @
  `9b10fa17dd0fbb3cd3e71fe7fcdf7b1351a4fcab`, `src/masterpiece.pebble`
  (sha256 `c752827bbcfd6fddb1b64904477e9c8a931a52e0301323aa482353f9c7e6f81c` —
  verified this session; read in full, 393 lines).
- Bias control: the translator's and reviser's self-reports are not in the repo and
  were not requested or reconstructed. SOURCE.md, LIMITATIONS.md and VERIFICATION.md
  were audited claim-by-claim against reality; none of their claims was credited as
  proof.

---

## 0. Round-1 corrections — verification on the current bytes

- **F-1 (`==` → `=` at artifact :114): applied-exactly.**
  - `git diff fca30f675 b91113cfa -- <artifact>` shows exactly two hunks; the guard
    hunk is `-\u00a0require["root version must be 1";(datum\`version)==1];` →
    `+  require["root version must be 1";(datum\`version)=1];` — the round-1
    correction string verbatim.
  - Byte-level on current file: `sed -n '110,121p' … | cat -A` renders line 114 as
    `  require["root version must be 1";(datum\`version)=1];$` — single `=`.
  - `grep -n '==' <artifact>` exits 1: zero `==` anywhere in the file, comments
    included.
  - `git show fca30f675:<artifact> | shasum -a 256` = `b733238b…9928` — exactly the
    hash round-1 verified, so the diff base is the bytes round-1 reviewed.
- **O-1 (posture-premise reword): applied-exactly.** The second diff hunk replaces
  "syncs at least one leaf CID into the continuation and repins the image URI" with
  the exact clause round-1 suggested: "either syncs leaf CIDs or must reproduce the
  root datum verbatim -- a continuation this surface cannot verify either"
  (artifact :80-83). I also re-derived the premise: the pinned ABI's
  `mpCommit = (refIdxs) => DataConstr(0, [DataList(…)])`
  (`offchain/contracts.ts:225-226`) accepts an empty list, and with
  `commitRefIdxs = []` the walk (`:204-235`) degenerates to CID-list equality plus
  the reproduced-root asserts (`:237-248`) — so the reworded disjunction is true,
  not merely inserted.

The revision touched nothing else: two hunks, both mandated. No new defects
introduced by the revision itself (line 1 — the only line the route's rejection
touches — is byte-identical pre/post revision).

## 1. Class 1 — Fidelity (blocking, A2/A9): **no finding**

Scored afresh against my own full read of `masterpiece.pebble`:

- **Subject legitimacy:** `RootNft.commit` is a genuine spending endpoint
  (`:176 spend commit(`). Purpose `spending` preserved, never swapped; the MINTING
  `init` drop is honestly recorded (LIMITATIONS karda bullet 1, with KRD-15(2) and
  the CU-084/CU-201 posture).
- **The stated guard traces to real policy:** version pinned to 1 at genesis
  (`:154 assert ver == 1`) and on every continuing root (`:244 assert newVer == 1`).
  The transposition onto the **spent** datum is disclosed in the header (:51-57)
  AND LIMITATIONS ("Transposition: … recorded deviation") and is sound: the (100)
  reference NFT is minted only by the one-shot `init` (genesis-UtxO consumption
  `:108`, `ver == 1` asserted `:154`), the root evolves only via `commit` (unique
  continuing root `:189-193` with `newVer == 1`), and `edit`/`hatch` cannot touch it
  (they require leaf/nursery markers `:274`, `:356`). On every source-admissible
  history the spent root carries version 1 — the guard rejects nothing the source
  accepts. Moot in effect under the `0b` posture.
- **Dropped legs all recorded with accurate citations.** I re-verified every source
  line the header and the LIMITATIONS karda section cite against my full read:
  init `:103-161` (exact mint `:113-117`, nursery/root output `:119-158`, genesis
  CID `:146-152`), genuine-root `:186`/`:189-193`, leaf markers `:218`/`:274`/`:356`,
  CID walk `:204-235`, metadata lookups `:246-248`, ipfs import `:40` +
  `wholeImageCidOf` `:76-89`, all-white chunk `:69-72`, edit `:264-336`
  (stewardship `:301-305`, cidV1Raw `:289`, byte slices `:328-334`), hatch
  `:345-391` (marker/continuation `:356-386`), token names `:48-59`, params
  `:93-95`, RootState `:62-65`, RootNft fields `:163-169`. All match. Each dropped
  leg needs views outside the KRD-15 sanctioned set (output/value/reference-input/
  map/bytes views, redeemer access) — genuine expressibility gaps, recorded not
  silenced.
- **Datum module record independently corroborated:** the pinned repo's offchain ABI
  `rootDatum` builds `DataConstr(0, [DataMap(…), DataI(1), DataConstr(0,
  [DataList(leafCids), DataB(rawCid)])])` (`offchain/contracts.ts:177-196`, comment
  block `:166-169`) — constr tag 0, fields metadata/version/extra in source order,
  extra = [leafsCids list, rawCid bytes]. The header's tag-0 record is fact.
  `MasterpieceDatumV1` resolves nowhere at the base commit (grep over `src/` and
  `test/`: zero hits), matching the document-not-emit convention of the ~65
  accepted corpus karda artifacts and the round-1-ACCEPTed CU-211/CU-164
  (`VestingDatumV1` likewise unresolved); the gap is recorded in LIMITATIONS.
- **Constants:** the artifact follows the governing code constants (84 leaves,
  1008 wide, 12 rows/leaf, 12096-byte chunks, `:43-46`) over the stale file-top
  prose (128/1024/8/8192, `:1-38`) and records the discrepancy — verified correct
  in both directions (`CHUNK_SIZE = LINE_LENGTH * ROWS_PER_LEAF` = 12096).

## 2. Class 2 — Surface legality (blocking, A3/A7): **no finding** (F-1 resolved)

Every form in the file, checked against the authorities this session:

- Slash comments only (KRD-02); `grep -nE 'plutus:|on Tag:|ctx:|%|assert'` exits 1 —
  no pre-lock vocabulary, no percent comments (KRD-01).
- `imports:\`PlutusV3\`MasterpieceDatumV1;` (:107) — fixture :2 form.
- `commitLogic:{[tx;datum] … };` (:110-121) — fixture :3-7 form, lowerCamelCase
  (KRD-11).
- `require["root version must be 1";(datum\`version)=1];` (:114) — fixture :4 form;
  parenthesized symbol-key lookup left of an infix operator (KRD-06). The `=`
  spelling is sanctioned: the route's operator token set is
  `[=; <>; <; >; <=; >=]` (`src/karda/surface.ml:417`, read this session); the FC
  canonical examples spell q equality `=` — FC04 `port.karda:14`
  (`by_index: tx\`inputs\`index = 0`), `:16` (`authority_once: (+/ int' authority_matches) = 1`),
  `:22` (`current_quantity = 1`), FC05 `claim.karda:9` (`matches: credentials = "ben"`) —
  and `grep -rn '==' examples/family/contracts/*/karda/` exits 1 (zero `==` in any
  FC karda file). KRD-15 sanctions "comparisons" on the locked surface. This is the
  first corpus karda `require` to use `=` (grep across all corpus `.karda`), i.e. a
  sanctioned first use, not a new invention — and it is exactly round-1's mandated
  correction.
- `0b` final Boolean atom (:120) under KRD-17(b) fail-closed; `0b`-ending karda
  artifacts number 30 in the corpus, and the require-guard-plus-`0b` shape has
  same-corpus ACCEPT precedent (CU-211, CU-164 — both "ACCEPT (W1 round 2, FINAL)",
  accepted-pending-route, per coverage.jsonl read this session).
- `compiledValidator:PlutusV3.spendingValidator[…];` (:125-128) — fixture :10-13;
  `PlutusV3.exportValidator[\`compiledValidator;compiledValidator];` (:131) —
  fixture :16, KRD-05.
- No minting forms are attempted (karda has no minting combinator, KRD-15(2)); the
  W3 v3-pragma-plus-mint-forms trap cannot arise. No identity/bytes literal is
  embedded (KRD-12/KRD-19(3)); no foreign ipfs/rect import (A7).

## 3. Class 3 — Idiomaticity (quality, A4): **no finding**

Four-part skeleton in fixture order; provenance slash-header; mapping/subject/
posture/module-record paragraphs in the W3 CU-211/CU-212 house style; distinct
require message; explicit entry registration. The unused `tx` parameter is correct,
not an omission — the source's commit is permissionless and timeless (no
`requiredSigners`, no validity read anywhere in `:179-248`) — and the header says so
and invents no surrogate condition (KRD-09, KRD-10 anti-surrogate rule). Subject
choice (commit as the CIP-68 anchor; edit/hatch/init dropped) is disclosed in
header and LIMITATIONS per the CU-212 multi-endpoint convention; the unit directory
holds exactly one `.karda` (verified by ls), so the one-file-interlock claim holds.

## 4. Class 4 — Honesty (blocking, A2/A10): **no blocking finding; O-2 (non-blocking)**

- SOURCE.md: karda purpose "spending" matches artifact :8; provenance fields match
  my own hash runs; "Provenance verified by lane: yes" is consistent with the
  verified source hash.
- LIMITATIONS karda section: every gap claim audited holds (each maps to a real
  KRD-15 unsanctioned family); the required net-acceptance-relation sentence is
  present and correct ("strictly stronger — accepts nothing the source accepts and
  nothing it rejects" — true of a policy ending `0b`); the O-1-affected posture
  premise is now accurate post-reword.
- VERIFICATION.md karda row is genuine in shape (command/exit/state/diagnostic,
  re-gated post-revision) — but see F-2: I could not re-execute it myself.
- **O-2 — stale lane fingerprint in LIMITATIONS.md (non-blocking).** The karda
  lane-uncertainties paragraph still ends "Artifact sha256
  b733238beef2086612ec866de42f9984486052ed2ad6807721b9ff7ea6b9e928" — the
  pre-revision hash. The current bytes are `e9603b22…`, which the controller did
  correctly refresh into coverage.jsonl (`artifact_sha256` matches my run) and the
  gate re-run; only this one LIMITATIONS line lags (the revise commit b91113cfa
  rewrote the cabol/cardalog sections of this LIMITATIONS but not the karda note).
  It is a stale bookkeeping fingerprint, not overstated fidelity, a missing
  limitation, or fake verification data — none of the class-4 REJECT triggers. The
  controller should refresh that line when recording this verdict (I am barred from
  editing it). Relatedly, the header `date:` field remains the translation date
  2026-09-27 while the revision is recorded as `w3-r1-revise (2026-09-28)` in the
  ledger — the provenance chain stays intact through the ledger.

## 5. Class 5 — License/provenance (blocking, A1/A8): **no finding**

Header block complete and correct: unit id, corpus row CC-0213, repo, commit, path,
source sha256 (matches my verification), license `unknown` — verified afresh: no
LICENSE/COPYING anywhere in the pinned tree for the repo's own code (`find` over the
tree; the only LICENSE file is a vendored dependency under `aiken-port/build/`;
no `license` field in any of the three package.json files) — purpose, base commit,
date, lane `w3-cu-0213-karda`. The lane matches the ledger row
(`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, read-only: CU-213 karda row
lane `w3-cu-0213-karda`, review "REVISE (W3 round 1)", state revise-needed, revision
w3-r1-revise 2026-09-28). Reviewer field `queued` plus prose is correct for an
unaccepted artifact (KRD-19(1); the ask confirms this for the round). No GPL/AGPL
hygiene issue (license unknown, recorded as such).

## 6. Class 6 — Parse evidence (blocking, A5/A6): **gate recorded and corroborated; my own re-run blocked — F-2 (environment, not the artifact)**

**F-2 — the named check could not be executed this session; recorded as a finding
per the ask ("if a parse command reports a missing or stale executable, record that
as a finding instead of building"):**

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.karda
zsh: no such file or directory: _build/install/default/bin/karda   → exit 127
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
zsh: no such file or directory: _build/install/default/bin/karda   → exit 127
```

`_build/install/default/bin/karda` is a **broken symbolic link** —
`file` reports "broken symbolic link to ../../../default/src/karda/karda_main.exe";
the target is absent while all four peers resolve (cabol, pascard, adabasic,
cardalog targets all exist). No dune build or make was run (forbidden); no alternate
karda executable exists in the repo (searched lode/, scripts/, .grok/, executable
files named karda* outside src/).

**A6 determination — a6_confirmed: true**, on this basis, stated in full:

1. **Every locked-surface form the artifact uses is authority-sanctioned** — my own
   inspection (§2), against the locked fixture (sha256 verified
   `ad279f33…d0b6153`, matching the style-guide pin), the FC canonical examples,
   the route token set, and the style-guide rule ids.
2. **The parse failure is logged** in VERIFICATION.md (exit 1, state
   parse-rejected-route-prelock, diagnostic `karda syntax line 1, column 1-line 1,
   column 1: unexpected character`, re-gated post w3-r1-revise 2026-09-28 — commit
   b91113cfa, whose message records re-gating all 24 changed artifacts) and in the
   coverage.jsonl row (parse_exit 1, same diagnostic).
3. **The failure is reproduced** — not by me (F-2), but by: (i) the round-1
   reviewer's independent run of the identical command on this unit's pre-revision
   bytes (r1 dossier §6, exit 1, diagnostic verbatim); (ii) the style guide's
   HARNESS baseline (2026-09-22) recording the identical diagnostic for the locked
   fixture itself — proving the rejection is route-level pre-lock behavior, not
   artifact-specific; (iii) determinism: the rejection sits at line 1 column 1 (the
   leading `/`), and the revision's two hunks touch only lines 78-84 and 114 —
   line 1 is byte-identical pre/post revision, so the r1 reproduction covers the r2
   bytes exactly.

I credit none of VERIFICATION.md's rows as proof; the conjunction above rests on my
inspection plus the r1 dossier reproduction and the style-guide baseline, both of
which the ask itself put in front of me. The controller re-verifies routes at the
wave integration gate (style guide §Verification note); F-2 should be cleared there
by restoring the karda binary.

---

## Verdict summary

| # | Class | Finding | Disposition |
|---|---|---|---|
| — | 2 Surface legality | (r1 F-1: `==` at :114) | **resolved** — applied exactly; zero `==` remains |
| — | 4 Honesty | (r1 O-1: posture premise) | **resolved** — reword applied; premise re-derived true |
| F-2 | 6 Parse evidence (environment) | `_build/install/default/bin/karda` is a broken symlink (target missing); the named gate command could not be executed this session (exit 127 on artifact and fixture alike) | not an artifact defect; recorded per the ask; gate otherwise logged + corroborated (r1 reproduction, fixture baseline, line-1 determinism, ledger) |
| O-2 | 4 Honesty (bookkeeping) | LIMITATIONS karda lane-note carries the stale pre-revision artifact sha256 `b733238b…` (current `e9603b22…`, correctly refreshed in coverage.jsonl) | non-blocking; controller should refresh that line when recording the verdict |

**ACCEPT — accepted-pending-route.** Zero findings in classes 1-3 and 5; class 4
and 6 carry only the non-blocking O-2 and the environment-level F-2. The F-1
correction landed exactly and introduced no new defects; the artifact is
fixture-faithful, honestly limited, correctly provenanced, and every form it uses
is authority-sanctioned with the route rejection documented, corroborated, and —
post-fix — deterministic. FINAL at this round per L-5.

## Checks run

1. `shasum -a 256` artifact → `e9603b22e04f7d3bd3fb868c4c2e13dab7404ee7da8b6273a6d79ef51b729022` (matches ask).
2. `shasum -a 256` corpus source `masterpiece.pebble` → `c752827bbcfd6fddb1b64904477e9c8a931a52e0301323aa482353f9c7e6f81c` (matches expected); source read in full (393 lines).
3. Artifact read in full (131 lines); line-by-line audit against the locked fixture (sha256 verified against the style-guide pin), style-guide KRD-01..KRD-19, and the Phase 8 authority (spot-checked: "Karda actions" section present, `spendingValidator`/`spendingValidatorApply` forms quoted).
4. Round-1 corrections verified on bytes: `git diff fca30f675 b91113cfa` (exactly the two mandated hunks), `cat -A` of the guard block, `grep -n '=='` (exit 1), `git show fca30f675:<artifact> | shasum` (= round-1's `b733238b…`); working tree clean for the unit (`git status` — current bytes are the committed post-revision state).
5. `offchain/contracts.ts` (pinned repo) read — `rootDatum`/`mpCommit` corroborate the datum record (Constr 0 [Map, I 1, Constr 0 [List, B]]) and the O-1 reword's premise (empty redeemer list legal).
6. License checks: `find` over the pinned tree for LICENSE/COPYING (only vendored `aiken-port/build/.../LICENSE`); `grep '"license"'` over the three package.json files (none).
7. Gate reproduction attempt: `_build/install/default/bin/karda check` on artifact and fixture → exit 127, broken symlink (F-2); symlink/target inspection; peer-binary comparison; alternate-executable search. No build run.
8. Operator/equality authorities: `src/karda/surface.ml:417` token set; FC04 `port.karda:12-24` and FC05 `claim.karda:7-11` read; `grep -rn '==' examples/family/contracts/*/karda/` (exit 1).
9. Corpus precedent greps: `^  0b$` endings (30 files), require+0b both (CU-211, CU-164 — both W1-r2 FINAL ACCEPT), `)=` in require lines (this artifact only — sanctioned first use).
10. Pre-lock vocabulary grep on the artifact (`plutus:|on Tag:|ctx:|%|assert`) → exit 1; unit directory listing (exactly one `.karda`).
11. coverage.jsonl (read-only, repo root): CU-213 karda row — artifact_sha256 matches current bytes, lane matches header, parse_exit 1/diagnostic matches, review/revision/state consistent with this round.

## Not checked

- The karda gate was **not executed** by me (F-2: broken symlink; builds forbidden).
  a6_confirmed therefore does not rest on my own execution — see §6 for the exact
  basis. The controller's wave integration gate re-verifies routes.
- No dune build or make was run (forbidden by the ask).
- The four sibling-language artifacts of CU-213 are out of scope; only their
  SOURCE.md/LIMITATIONS rows were read.
- Whether `MasterpieceDatumV1` resolves in a future installed module set was not
  verified (no installed module set contains it at the base commit; the
  document-not-emit convention matches accepted CU-006/CU-211/CU-164 precedent and
  the record's content is ABI-corroborated).
- The empty-commit admissibility reading is static analysis of the Pebble source
  and ABI; no corpus or contract code was executed (corpus root is read-only).
- Campaign-ledger unit-level provenance pre-resolution ("120/120 provenance_ok")
  was not re-verified beyond this unit.
