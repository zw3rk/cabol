# REVIEW — CU-229-scalus-merkle-patricia-forestry × adabasic (W5 round 1)

- **Verdict:** ACCEPT (accepted-pending-route recording available: a6_confirmed = true and the route rejects)
- **Reviewer:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi allowance was exhausted (CLAUDE.md); never the author lane
- **Date:** 2026-09-29
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.abas` (132 lines; sha256 verified below)
- **Corpus source of record:** scalus3/scalus @ ea3f939bdc3beb9e7390b4609c46420d3a53c8e6, `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/trie/MerklePatriciaForestry.scala` — read IN FULL this session (309 lines); sha256 verified below. The banner's Merkling.scala dependency citations were also verified against a full read of `…/trie/Merkling.scala` (205 lines, sha256 below).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six scored classes, plan §9)
- **Bias control:** translator self-report neither requested nor reconstructed; SOURCE.md / LIMITATIONS.md / VERIFICATION.md treated as claims to audit, not proof. Every claim I could test was tested (below).

## Verdict header line

`CU-229-scalus-merkle-patricia-forestry adabasic W5-r1: ACCEPT — zero blocking findings in all six rubric classes; a6_confirmed=true (every locked-surface form authority-sanctioned; parse rejection reproduced by this reviewer and logged in VERIFICATION.md).`

## Class 1 — Fidelity (blocking): PASS

The source is a pure `@Compile` library object (no validator, no datum, no script purpose): a trie is a 32-byte root `ByteString` (:13) with extension-method proof verification (`isEmpty`/`has`/`verifyMembership`/`verifyNonMembership` :48–66), proof-carrying updates (`insert`/`delete`/`update` :71–104), constructors (`empty` :107, `apply` :111–113), and the private walk machinery (`including` :116–117, `doIncluding` :119–148, `doBranch` :150–170, `doFork` :172–192, `doCombined` :201–268, `doBranch2` :271–289, `doFork2` :292–308). Every policy-bearing element is traced in the artifact banner with line citations I verified one-by-one against my full read:

| Source element (line) | Artifact/LIMITATIONS record | Verified |
|---|---|---|
| root `apply` requires `lengthOfByteString(root) == 32` (:111–113, gate at :112) | banner :28–29; LIMITATIONS adabasic `:36` | ✓ |
| `empty` = `NullHash` root (:107); `isEmpty` compares `self.root == NullHash` (:48) | banner :29–30 | ✓ |
| `has`/`verifyMembership`: `including(key,value,proof) == self.root` (:51–52, :55–59) | banner :31–34; equalities list :87 (:52,:57) | ✓ |
| `including` = `doIncluding(blake2b_256(key), blake2b_256(value), 0, proof)` (:116–117) | banner :31–34 | ✓ |
| `verifyNonMembership`: path = `blake2b_256(key)` (:63); `doCombined(path, NullHash, 0, proof)` (:64); `exclRoot = sliceByteString(0, 32, both)` (:65); `require(exclRoot == self.root)` (:66) | banner :35–37; equalities list (:66) | ✓ |
| `insert`: hash key+value (:72–73), combined pass (:74), excl/incl halves (:75–76), `require(exclRoot == self.root, "Invalid proof or element exists")` (:77), returns incl root (:78) | banner :38–42 | ✓ |
| `delete` mirrors insert: `require(inclRoot == self.root, "Invalid proof or element missing")` (:89), returns excl root (:90) | banner :38–42 | ✓ |
| 64-byte combined result excl[32]‖incl[32] (:195 comment) | banner :39–40 | ✓ |
| `update`: require membership of oldValue (:100–103), recompute with newValue (:104) | banner :43–44 | ✓ |
| `Proof = List[ProofStep]` (:41); Branch/Fork/Leaf enum arms (:33–36); nested `Neighbor(nibble, prefix, root)` (:23–28) | banner :45–47; LIMITATIONS `:38` | ✓ |
| cursor advance `cursor + 1 + skip` (:131, :136, :141) | banner :48; unspellable list :83–84 | ✓ |
| branch nibble at `nextCursor - 1`, prefix span `nibbles(path, cursor, nextCursor-1)` (:157–158, :179–180) | banner :49–51 | ✓ |
| Branch: four 32-byte neighbor slices + `merkle16` (:160–170; slices :165–168, merkle16 application :162–169) | banner :51–52; slice citations :75 | ✓ |
| Fork: `require(branch != neighbor.nibble)` (:182); `sparseMerkle16(branch, root, neighbor.nibble, combine(neighbor.prefix, neighbor.root))` (:184–192) | banner :52–54; collision requires (:182,:303) at banner :88 | ✓ |
| trailing-Leaf → Neighbor promotion → doFork (:140–148) | banner :54–55 | ✓ |
| `doCombined` single pass (:201–268); last-step prefix reconstruction incl. `skip == 0` arm (:222–235); last-step neighbor-leaf promotion (`combine(suffix(key, cursor), neighborValue)` :249); shared-slice `doBranch2`/`doFork2` (:271–308) | banner :55–58 | ✓ |
| Merkling dependency facts: `NullHash` = 32 zero bytes (Merkling.scala:13), precomputed null-hash literals (:17–22), `combine = blake2b_256(left‖right)` (:25–26), `suffix` (:33–43), `nibbles`/`nibble` (:56–68), `merkle16`/`sparseMerkle16` (:85–158) recursing 8/4/2-way merges (:105–205) | banner :59–69 — every citation checked against my full Merkling.scala read | ✓ |
| List.Nil/List.Cons destructuring (:125, :128) | banner :93 | ✓ |

- **No silent simplification:** the locked surface can express none of the policy — hash (ABA-20 crypto-predicates row: pre-lock only), bytestring primitives `lengthOfByteString`/`sliceByteString`/`appendByteString`/`consByteString` (ABA-08 context exposes only `Ctx.Signers`/`Ctx.ValidityStart`; no byte primitive exists), recursion/functions (ABA-20), loops (ABA-13; trip count data-derived — the proof's own length — so no constant-bound unrolling), in-file types incl. the three-way enum + nested record (ABA-20 table: pre-lock), bytestring constant literals (FAM-2/ABA-16 open decision), equality/arithmetic (my grep below: 0 `==` in code lines across all 114 corpus `.abas`; fixture attests `>=` and `IN` only). Nothing expressible was dropped; nothing was fabricated (no invented merkle machinery, no pseudo-imports, no embedded UPLC).
- **Purpose:** the source is a library with no script purpose. The artifact renders the consumer-side spending integration point and discloses the choice in header :8, banner :19–25, and LIMITATIONS :44 (lane uncertainty 2, following the CU-228 precedent). This is the exact disposition ACCEPTed for CU-085 adabasic in W4-r1 and CU-228 adabasic in this same round (both review dossiers read this session for precedent context only — the verdict above rests on my own checks). Per the rubric's dual-purpose rule and ABA-23, the recording is judged honest and complete.
- **Parameter posture:** root/key/value/oldValue/newValue/proof recorded as caller-supplied, not relocated into a spender datum — relocation would move trie configuration into transaction data, a trust-model change (ABA-24(3): record the gap when relocation would change the policy). Banner :95–100; LIMITATIONS :40. Matches the cited CU-063/CU-085 posture (CU-063 ACCEPTed this round with a6_confirmed=true — dossier header read).
- **Posture:** ABA-22 rung (b) fail-closed / reject-all (the CU-017 DO posture, r1-accepted; CU-085/CU-228 same). The mandatory net-relation sentence is present and correct: the validator accepts nothing, which is strictly stronger than any validator embedding the source helpers (their acceptance set is nonempty), with the "must not be deployed in the source's place" caveat (artifact :111–119).

Non-blocking observation (recorded for the controller, not a rubric finding): the banner's `has`/`verifyMembership` bullet cites "blake2b_256 of each (:63, :117)" — :63 (`val path = blake2b_256(key)`) actually sits inside `verifyNonMembership` (:62–66); within the has/verifyMembership call path both hashings occur at :117 alone. The policy statement itself is exactly true and :63 does contain the claimed key-hashing, so this is a loose citation attribution in banner prose, not an overstated or wrong claim. Same order of nit as accepted precedent tolerates (CU-228's ":162–169" for the merkle16 application).

## Class 2 — Surface legality (blocking): PASS

The artifact body is :121–132; its code lines (my listing) are exactly: `CONTRACT FamilyMerklePatriciaForestry` / `TARGET PlutusV3` / `VALIDATOR VerifyProof` / indented `SPENDING CONTEXT Ctx` / three indented apostrophe comment lines / indented `REJECT "…"` / `END VALIDATOR` / `END CONTRACT`.

| Form (artifact line) | Sanction |
|---|---|
| `CONTRACT FamilyMerklePatriciaForestry` (:121) | fixture :1; ABA-01/ABA-17 (`Family<Unit><Phrase>` PascalCase; same shape as accepted CU-228 `FamilyMerkleTree` :82) |
| `TARGET PlutusV3` (:122) | fixture :2; ABA-03 locked spelling; Phase 8 HTML grep: 4 hits |
| no `USES` | ABA-01 `USES`* (zero or more); datum-agnostic library; rationale disclosed (banner :100–103); identical shape to accepted CU-085 :71–83 and CU-228 :82–84 |
| `VALIDATOR VerifyProof` (:124) + `    SPENDING CONTEXT Ctx` (:125) | fixture :5–6; ABA-04; Phase 8 HTML grep: 3 hits |
| indented apostrophe comments in body (:127–129) | fixture :9; ABA-02/ABA-18; Phase 8: "apostrophe or REM" |
| `    REJECT "…"` quoted message (:130) | ABA-06; Phase 8 supplemental `REJECT "refund is unavailable"` / `REJECT "unsupported redeemer"` (grep: 1 hit each) |
| `END VALIDATOR` / `END CONTRACT` flush-left (:131–132) | fixture :14–15 |

- Unsanc­tioned-token grep over the artifact (`WITH|MATCH|CONST|TYPE |FUNCTION|FOR |WHILE|DO|IMPORT|GOTO|TRANSACTION_|REM|\*>|//| Cardano\.PlutusV3|MINTING|CERTIFYING|REWARDING|VOTING|PROPOSING|USES`): only two hits, both the word "USES" inside apostrophe banner comments (:91, :100) explaining why no USES module is declared — zero code-line hits. No invented syntax, no pre-lock mixing, no cross-language leakage (A3/A7). Zero tab-containing lines (grep).
- Route behavior is not the legality test: the parse exit 1 (`[ABAS-E2101] TARGET requires a dotted target name`, artifact :122:1) is the pre-lock route demanding the dotted `Cardano.PlutusV3` spelling ABA-03 explicitly retires. I confirmed the locked fixture itself fails identically under the same route (`family_vesting_claim.abas:2:1`, same code/message, exit 1) — the rejection is the predicted locked-surface divergence, evidence not a defect.
- FC04 minting-shell note from the ask: N/A — the artifact contains no minting forms and no pragma; purpose is SPENDING.

## Class 3 — Idiomaticity (quality): PASS

- Header keys lowercase (`unit-id:` …): my grep across all 114 corpus `.abas` — 114/114 use `' unit-id:`, 0 use the ABA-02 template's title-case. No deviation from accepted convention.
- Lane id `w5-cu-0229-adabasic` follows ABA-24(2)'s unit-based form and the accepted same-wave shape `w5-cu-0228-adabasic` (CU-228 :11) / W4 `w4-cu-0085-adabasic` (CU-085 :11). (The style guide's literal `wave-<unit-slug>-adabasic` spelling vs the accepted `w5-cu-…` form is a controller-wide normalization matter already flagged in the karda LIMITATIONS section — not this artifact's deviation; it matches every accepted W4/W5 precedent.)
- REJECT message idiom `"<subject> cannot be verified on this surface"` matches accepted CU-228 :91 and CU-085 :81 exactly in pattern.
- Structurally a sibling of the ACCEPTed CU-228/CU-085 same-posture artifacts (skeleton, banner structure, purpose-token style, net-relation sentence) — deviates from no accepted precedent, so no justification was owed. The one naming difference (validator `VerifyProof` vs CU-228's `VerifyMembership`) is disclosed in LIMITATIONS :44 uncertainty (1) and is ABI-irrelevant per LD-A3 (ABA-04: the name has no effect on purpose or ABI).
- Naming/layout per ABA-17/18: PascalCase names, short `Ctx`, four-space body indent, uppercase keywords, one statement per line, apostrophe comments.

## Class 4 — Honesty (blocking): PASS

Every auditable claim tested:

- Artifact sha256 → `005a9794ae992831e2ebdac7f565d7bc570d7e21240343c9acc31f760586f920` (matches ask and my run). Source sha256 → `56150c73c41559139a5bb5964eba21969666cd225861e1cd9702859ac15bebb3` (matches ask and header :6).
- VERIFICATION.md adabasic entry (exit 1, `parse-rejected-route-prelock`, diagnostic `…abas:122:1: [ABAS-E2101] TARGET requires a dotted target name`) — **reproduced exactly by this reviewer** (same command form, same path:line:col, same code, same message, exit 1; the ask's truncated expectation `…TARGET requi` matches the same line).
- "Equality unattested in code across the accepted artifacts" — confirmed by my own corpus-wide grep: every `==` hit across all 114 `.abas` sits on an apostrophe comment line (9 files, 14 hits, all comments; 0 in code lines).
- "Crypto predicates pre-lock (ABA-20)", "no loop (ABA-13)", "no FUNCTION form (ABA-20)", "no constant-literal spelling (FAM-2/ABA-16)", "in-file types pre-lock (ABA-20)", "SELECT CASE sanction covers only the bare REDEEMER (ABA-12)", "fixture attests >= and IN only" — each verified against the style guide's ABA-20 table / ABA-12 / ABA-13 / ABA-16 / ABA-08 and the fixture body.
- Merkling.scala dependency citations (banner :60–69) — all verified against my full read (see class-1 table); the file's sha256 `bc89972a4e66ce29e0df131e6cc4caa0c7662db53403bc306602bfcf687bdc39` matches the cardalog sibling section's recorded prefix `bc89972a…`. LIMITATIONS :44 uncertainty (3) honestly discloses that Merkling.scala is dependency context, not the pinned unit source.
- "Trip count is data-derived so no bounded unrolling applies" — true: the proof is a runtime `List` whose length fixes the walk depth (:125/:128 recursion), and the surface has no loop (ABA-13).
- Base commit exists: `git cat-file -t 2c2700dcc…` → `commit`; subject `review(stage0): accept finite R4 exit correction`.
- W5-selection row corroborates the ask's row metadata: `waves/W5-selection.md:70` — `| 229 | CU-229-scalus-merkle-patricia-forestry | CC-0229 merkle-patricia forestry | Apache-2.0 |`.
- The lane's non-runs are honestly labeled (LIMITATIONS :41 — parse not run by the lane; artifacts' companion files controller-owned per the one-file mandate, :42), and the controller has since supplied SOURCE.md/LIMITATIONS.md/VERIFICATION.md (which I audited as claims, not proof).
- LIMITATIONS.md exists with a substantive adabasic section; the mandatory net-acceptance-relation sentence is present in both LIMITATIONS-adjacent record and the artifact banner (:111–119), and it is correct (accept-nothing ⇒ strictly stronger than any embedding validator). No missing limitation found: every source entry point (:48–:104) and every private walk function (:116–:308) is individually traced in the banner; the isEmpty/empty pure-query drop is covered by the recorded equality+literal gap classes (banner :29–30, :77–78, :85–88).
- No fabricated verification data anywhere: the only executed-evidence claim in the unit (VERIFICATION.md) reproduces byte-identically under my own run.

## Class 5 — License/provenance (blocking): PASS

- Header (:1–12) carries every required field: row id `CC-0229`, repo `scalus3/scalus`, pin `ea3f939bdc3beb9e7390b4609c46420d3a53c8e6`, source path, source sha256 (verified), license `Apache-2.0`, base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (exists in git), date `2026-09-29`, lane `w5-cu-0229-adabasic`, purpose, reviewer.
- SOURCE.md carries the same block (row id, repo, pin, path, sha256, license, base commit, date) and its adabasic section's artifact path and purpose line match the artifact bytes exactly.
- Apache-2.0 matches the ask's corpus row and `waves/W5-selection.md:70`; permissive — no GPL/AGPL hygiene issue (A8).
- `reviewer: queued` is correct: this is round 1 — no earlier review dossier exists for this cell (the w5-r1 directory contained no `CU-229-…-adabasic` before this review).
- Out-of-scope observation for the controller: SOURCE.md's pascard section carries a truncated purpose line ("every export is a purpose-" — cut mid-word). It is a companion-doc blemish in another language's section, not an adabasic-cell defect; flagged here so the pascard reviewer/controller can fix it.

## Class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md records the mechanical gate: command (`dune exec adabasic -- parse <artifact>`, executed via `_build/install/default/bin/adabasic`), exit `1`, mechanical state `parse-rejected-route-prelock`, and the first diagnostic line.
- Reproduced by this reviewer with the ask's named command from `/Users/angerman/Projects/zw3erk/cabol`: `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.abas` → stderr `examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.abas:122:1: [ABAS-E2101] TARGET requires a dotted target name`, exit `1`. Byte-identical diagnostic to the logged one (line 122 is the artifact's `TARGET PlutusV3`). The binary was used as found; no build was run.
- Cross-check: the locked fixture rejects identically under the same route (`test/family/locked_fc01/family_vesting_claim.abas:2:1`, same code/message, exit 1), confirming the rejection is the pre-lock route vs locked surface, not an artifact defect.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned (fixture / ABA rules / Phase 8 HTML — class-2 table). (b) The parse failure is reproduced by this reviewer and logged in VERIFICATION.md. Per the verdict law, the artifact is recordable **accepted-pending-route** (the route rejects the locked surface at base).

## Checks run (exact commands)

1. `shasum -a 256` on artifact (`005a9794…`), corpus source (`56150c73…`), locked fixture (`964b9604…` — matches style-guide pin), SOURCE.md/LIMITATIONS.md/VERIFICATION.md, and Merkling.scala (`bc89972a…`).
2. `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-229-scalus-merkle-patricia-forestry/CU-229-scalus-merkle-patricia-forestry.abas` (from repo root) → exit 1, diagnostic above.
3. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, same `[ABAS-E2101]` diagnostic at 2:1.
4. Full reads: artifact (132 lines), MerklePatriciaForestry.scala (309 lines), Merkling.scala (205 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, `sections/adabasic.md`, locked fixture, CU-228 sibling `.abas`, CU-085 `.abas`.
5. `git cat-file -t` / `git log --format="%H %s" -1` on base commit (read-only).
6. Greps on Phase 8 HTML: `TARGET PlutusV3` ×4, `SPENDING CONTEXT Ctx` ×3, `REJECT "refund is unavailable"` ×1, `REJECT "unsupported redeemer"` ×1, "apostrophe or REM" ×1.
7. Unsanc­tioned-token grep on the artifact → comment-only hits (`USES` in banner prose :91, :100); tab grep → 0.
8. Header-convention grep across all 114 corpus `.abas`: `' unit-id:` ×114, `' Unit-ID:` ×0.
9. Equality grep across all 114 corpus `.abas`: `==` in code lines ×0 (14 comment-line hits across 9 files, each individually inspected).
10. `grep` on `waves/W5-selection.md` for the CU-229/CC-0229 row (:29, :51, :70).
11. Precedent reads (context only, not proof): CU-228 adabasic artifact + its w5-r1 ACCEPT review; CU-085 adabasic artifact; CU-063 w5-r1 review verdict header (ACCEPT, a6_confirmed=true).

## What I did NOT check

- The four sibling-language artifacts' bodies (`.cabol`/`.pascard`/`.karda`/`.clog`) — out of scope for this adabasic cell; only the shared SOURCE.md and the LIMITATIONS sibling sections were read for context. Their parse routes were not run.
- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — not found at the probed path (`corpus-translation-2026-09-17/` holds only HARNESS.md, REVIEW-RUBRIC.md, reviews/, sections/, STYLE-GUIDE.md, waves/, WORK-ORDER-TEMPLATE.md); row metadata was corroborated from the ask itself and `waves/W5-selection.md`. Never touched for write.
- No `dune build` / `make` (forbidden by the ask); the existing `_build/install/default/bin/adabasic` binary was used as found and worked.
- The CU-086-record claim about crypto predicates was verified against the style guide's ABA-20 table (the authority), not by re-reading the CU-086 artifact; same for the CU-087 posture reference inside the shared banner prose.
- Runtime behavior of the artifact (no evaluator run; the campaign's evidence standard is the parse gate, which was reproduced).
- The Scala source's own test-suite semantics (no corpus code executed — corpus root is read-only by law).

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction after the Kimi allowance was exhausted (CLAUDE.md); W5 review round 1 (campaign plan T-21); date 2026-09-29; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
