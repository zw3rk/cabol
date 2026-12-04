# VERDICT: ACCEPT — CU-053-cip-113-programmable-tokens-platform × adabasic (W3 round 1)

- **Verdict:** ACCEPT (zero blocking findings across all six rubric classes)
- **a6_confirmed:** true — every locked-surface form in the artifact is fixture/Phase-8/style-guide
  sanctioned, and the parse failure is reproduced by me and logged in VERIFICATION.md
- **Recommended recording:** `accepted-pending-route` (the pre-lock `parse` route rejects the locked
  `TARGET PlutusV3` spelling; that rejection is the A6 evidence, not a defect)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fallback law: CLAUDE.md, packet section 2). Review date 2026-09-27
  (dispatch); session ran 2026-09-28 host time.
- **Campaign base commit (surface pin):** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; repo HEAD at
  review: 57449e0d3d593febc0ac1da489f616cb3fc1544f (`git rev-parse HEAD`, my run)
- **Round:** W3 review round 1 (campaign plan T-21). `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
  carries zero CU-053 rows and no prior CU-053-adabasic dossier exists under `reviews/` (my reads)
  → round 1 → the `queued` reviewer token is the correct form (ABA-24(1); see O-1 for the gloss).

## 0. Verdict in one paragraph

The source is the CIP-113 freeze-and-seize blacklist minting policy — a linked list of sanctioned
key hashes owned by a one-shot UTxO-bound mint, extended/shrunk only by a manager-signed, strictly
ordered insert/remove (blacklist_mint.ak, 146 lines, read in full, hash verified by me). None of its
policy surface is renderable on the locked AdaBasic surface: the minting purpose itself has no
boundary construct (ABA-20 row 1 — only `SPENDING CONTEXT` is sanctioned), and every leg needs
transaction input/output enumeration, mint/value inspection, inline-datum decode of other UTxOs,
bytestring length/ordering, exactly-N list shapes, or redeemer field binding — all pre-lock or
unattested (ABA-08/13/16/20). The artifact therefore renders exactly the expressible remainder —
the LD-A4 bare `SELECT CASE REDEEMER` dispatch over the source's three constructor variants — with
one quoted fail-closed `REJECT` per leg plus `CASE ELSE` (ABA-22 rung (b); the CU-017 ladder and
CU-201 accepted fail-closed minting record are the direct precedents, both read this session), and
carries the whole owed policy as a line-cited header record whose every citation I verified against
my own full reads of blacklist_mint.ak and its three lib helpers (linked_list.ak, types.ak,
utils.ak at the pinned commit). The parameters utxo_ref/manager_pkh are recorded, not relocated and
not fabricated as literals — the correct ABA-24(3)/FAM-2 declination for a datum-less mint policy.
Provenance, hashes, lane id, wave scope, and the mechanical parse gate all reproduce exactly. Two
non-blocking observations (O-1 reviewer-token gloss, pre-adjudicated in W1 and in this round's
CU-051 dossier; O-2 a comment-level conflation of redeemer totality with the source's
purpose-level `else(_)` totality) are recorded below; neither touches capability, acceptance, or
verification data.

## 1. Fidelity (blocking) — PASS, zero findings

Source read in full: `src/substandards/freeze-and-seize/validators/blacklist_mint.ak` at pin
`e63fa0af433e`, 146 lines, sha256 verified by me (`77bcafff…6327`, matches the ask, the artifact
header `:6`, SOURCE.md:9, and units.jsonl). The three helper modules the policy leans on were also
read in full at the same pin (lib/linked_list.ak 211 lines, lib/types.ak 117 lines, lib/utils.ak
131 lines) — the artifact's out-of-path disclosure (`.abas:29-31`, LIMITATIONS:48) is accurate.
Element-by-element — every row verified against my own reads of the cited lines:

| Source element (blacklist_mint.ak unless noted) | Disposition in artifact | Evidence |
|---|---|---|
| Validator head `blacklist_mint(utxo_ref: OutputReference, manager_pkh: ByteArray)` (:21) | Recorded; not instantiated — no locked parameter form, no sanctioned literal spelling, and no datum exists to relocate into (a mint policy reads no script datum; relocation would change the trust model) — the ABA-24(3)/FAM-2/ABA-16 declination; no hash or output-ref fabricated | `.abas:20-21, 89-93`; LIMITATIONS:42 |
| Mint purpose `mint(redeemer, policy_id, self)` (:22) | Not renderable: only `SPENDING CONTEXT` is sanctioned (ABA-20 row 1: "never write `MINTING CONTEXT …` by analogy"); re-heading as spending would swap the purpose (A9). Rendered as a disclosed fail-closed record — the accepted CU-201 minting convention (pilot) and this round's CU-051/CU-052 shape; header `purpose:` field keeps the source's minting purpose | `.abas:8, 21-22, 74-78`; LIMITATIONS:41 |
| `collect_node_ios(self, policy_id)` (:24; linked_list.ak:77-108) | Recorded with exact semantics (node IOs = inputs/outputs carrying any token of this policy; when a node input exists, all node outputs sit at the first node input's address — verified against linked_list.ak:82-107); leg gap (no tx IO access, ABA-08) | `.abas:24-28`; LIMITATIONS:43 |
| BlacklistInit (:27-35): one-shot `utxo_ref` spent (:28-32); `validate_blacklist_init` (linked_list.ak:136-155) = no node inputs (:148), exactly one output validating as a node via `validate_blacklist_node_output` (linked_list.ak:47-74: exactly two unique tokens :55, exactly one policy token qty 1 named node key or the empty origin name :57-71, inline BlacklistNode decode :52/:62, key<next by `bytearray_lt` :65 / utils.ak:103-105), origin key empty (types.ak:8, `#""`), next = 30-byte all-ff sentinel (linked_list.ak:151 — I counted 60 hex chars = 30 bytes), origin mint `has_nft` (:153) | Every leg recorded in the header with these exact citations, all verified; inexpressible (no input/output/value/bytestring access) → fail-closed | `.abas:34-46, 113-118`; LIMITATIONS:43 |
| BlacklistInsert { key } (:37-88): manager signs (:39-43); exactly one covering input with inline BlacklistNode datum (:46-48); single mint `has_nft` named key (:51); every node output validated (:54-58); one updated covering node covering.key→key (:62-66; linked_list.ak:204-210 `node.key == original_key && node.next == insert_key`); one inserted node key→covering.next (:68-74; linked_list.ak:195-201); conjunction (:75-87): key 28 bytes (:77), signed, single mint, `covering.key < key < covering.next` (:81-82), exactly two node outputs (:84) | Every leg recorded with exact citations and the correct strict-order direction (both `bytearray_lt` args checked); redeemer `key` field unbindable (only the LD-A4 bare REDEEMER selection is sanctioned, ABA-20); fail-closed | `.abas:47-59, 119-126`; LIMITATIONS:44 |
| BlacklistRemove { key } (:90-139): manager signs (:92-96); node inputs decode to exactly two inline datums (:98-108); exactly one node output, itself validated (:111-113); burn exactly one named key (`quantity_of == -1`, :116-117); merge disjunction — node_a removed: `{key = node_b.key, next = node_a.next}` + `node_b.next == key`; node_b removed: mirror; else `fail @"Neither input matches the key to remove"` (:120-130); conjunction with exactly two node inputs (:132-138, :136) | Every leg recorded including the failure label verbatim; fail-closed | `.abas:60-70, 127-133`; LIMITATIONS:45 |
| Redeemer schema `BlacklistRedeemer = BlacklistInit \| BlacklistInsert { key } \| BlacklistRemove { key }` (types.ak:99-106 — verified exact) | **Rendered**: LD-A4 bare CASE labels using the source's own constructor names; key fields recorded as unbindable | `.abas:22-23, 111-133` |
| `else(_) { fail }` (:143-145) — non-Mint purposes fail | Recorded; see O-2 for the comment's wording | `.abas:71-72, 134-135` |
| Net acceptance relation | Stated in header and LIMITATIONS: "strictly stronger — this artifact accepts nothing, while the source conditionally accepts the one-shot init and the manager-signed, correctly ordered insert and remove" — accurate (every CASE arm REJECTs) | `.abas:100-103`; LIMITATIONS:47 |

No silent simplification found: the one rendered shape (redeemer dispatch) is faithful, every
dropped leg is loudly recorded in both the header banner and LIMITATIONS with the leg's own
semantics, and nothing accept-shaped is invented (no signer or validity constraint appears that
the source does not state — the source states none). Purpose handling judged per the ask's rule
(recording, not gap): the minting purpose is preserved in the header field, the unrenderability is
disclosed at `.abas:74-78`, and the rendered validator is explicitly framed as "a fail-closed
record of the owed policy, not a deployable replacement" — since it accepts nothing, it cannot
function as a swapped-purpose substitute. This is the same disposition accepted for CU-201 (pilot)
and CU-051 (this round, W3).

## 2. Surface legality (blocking) — PASS, zero findings

Complete statement inventory (my grep/awk sweep — the file's only non-comment, non-blank lines;
138 lines total):

| Form | Artifact line | Sanction |
|---|---|---|
| `CONTRACT FamilyBlacklistMint` | 105 | fixture:1 `CONTRACT FamilyVestingClaim`; ABA-01, ABA-17 |
| `TARGET PlutusV3` | 106 | fixture:2; ABA-03 locked spelling (the pre-lock dotted `Cardano.PlutusV3` is the DON'T — FC04 port:2, my read) |
| (no `USES` line) | — | ABA-01 marks `USES*` optional; accepted CU-201 precedent ships none (no datum is read — a mint policy has none) |
| `VALIDATOR BlacklistMint` | 108 | fixture:5; ABA-04, ABA-17 |
| `    SPENDING CONTEXT Ctx` | 109 | fixture:6; ABA-04; Phase 8 LD-A3 |
| `    SELECT CASE REDEEMER` | 111 | LD-A4 supplemental form (phase8-action-ledger.json actions[13], my read); ABA-12 |
| `        CASE BlacklistInit` / `CASE BlacklistInsert` / `CASE BlacklistRemove` | 112/119/127 | LD-A4 bare-variant `CASE Claim` shape; the source's own constructor names (types.ak:99-106) |
| `            REJECT "blacklist init cannot be verified"` (and insert/remove) | 118/126/133 | ABA-06 DO (quoted message); LD-A4 `REJECT "refund is unavailable"`; CU-017 message convention |
| `        CASE ELSE` + `REJECT "unsupported redeemer"` | 134-135 | LD-A4 verbatim; ABA-12 explicit totality; CU-017:64-65 |
| `    END SELECT` / `END VALIDATOR` / `END CONTRACT` | 136-138 | LD-A4; fixture:14-15; ABA-01 |

- Every path terminates explicitly (ABA-05): each CASE arm ends in `REJECT`.
- No invented syntax, no pseudo-keyword blocks, no `WITH` nesting, no `MATCH`/`WHEN`, no
  `MINTING CONTEXT` (ABA-20 row 1), no `CONST`/`DIM`, no builtins, no `USES` import of an
  unprovided module — my leakage grep over the whole file matched `{…}`/variant prose only inside
  `' ` comment lines (23, 42, 47, 60, 65-67) describing the Aiken source's record shapes; the
  statement surface is exactly the sixteen sanctioned forms above. No non-ASCII bytes (my sweep).
- W3-specific mint-forms hazard: n/a — the artifact contains no mint forms at all, so no
  v3-pragma-plus-mint-forms composition exists (contrast FC04 pre-lock port, my read:
  `MINTING` boundary, `CONST AuthorityTxId`, `TRANSACTION_AUTHORITY_SPENT`,
  `TRANSACTION_MINTS_EXACTLY_ONE` — all correctly absent here).
- Route behavior is not the legality test (ask): the rejection at `.abas:106:1` is the locked
  `TARGET PlutusV3` spelling meeting the pre-lock route — evidence, not a defect (§6).
- A7: nothing fabricated — no identity or output-reference literal, no pseudo-imports, no
  embedded UPLC.

## 3. Idiomaticity (quality) — PASS, zero findings; two observations (O-1/O-2, non-blocking)

- Naming per ABA-17: `Family<Unit><Phrase>` → `FamilyBlacklistMint`; one PascalCase role/action
  validator name `BlacklistMint`; short context name `Ctx`; keywords uppercase.
- Layout per ABA-18: apostrophe comments only, one statement per line, four-space indent per
  level, no tabs, no trailing whitespace, no CR (my byte sweeps; `wc -l` = 138).
- Comment discipline matches the accepted campaign idiom exactly: lowercase provenance block
  before `CONTRACT` (uniform across pilot CU-201/CU-017 and all W3 siblings — my census), owed-policy
  banner with per-leg source line citations, expressibility paragraph, posture sentence ("every leg
  fails closed (REJECT), one message per leg"), and net acceptance relation — the CU-017/CU-052
  pattern.
- Posture: fail-closed per leg is ABA-22 rung (b), the highest rung available — rung (a)
  expressible-subset is empty beyond the dispatch skeleton (nothing of any leg's conditions is
  spellable), and rung (c) fail-open is prohibited because each leg authorizes a real state
  transition (init/extend/shrink of the sanction list), exactly as LIMITATIONS:46 argues. Message
  set mirrors CU-017's "… cannot be verified" convention verbatim in structure.

**O-1 (observation, non-blocking).** Reviewer token `.abas:12` reads
`queued (a senior review is pending; you never self-accept)` rather than the bare literal
`queued`. The leading token is `queued`, no reviewer id is claimed, nothing is self-accepted, and
this is round 1 (zero CU-053 rows in review-log.jsonl — my grep) — ABA-24(1)'s substance holds.
The gloss was adjudicated acceptable repeatedly in W1 (CU-025-cardalog REVIEW.md:140-142 O-2;
CU-037-karda REVIEW.md:114 O-3, "19/34 karda headers share the exact parenthetical" — both read
by me this session) and again this round (CU-051-adabasic REVIEW.md O-1); my census: 77 campaign
`.abas` headers bare, 5 glossed (CU-051/053/147/149/213). LIMITATIONS:51 discloses it. Controller
may trim at integration; no rewrite demanded.

**O-2 (observation, non-blocking).** Header `.abas:71-72` (and LIMITATIONS:46 echoing it) maps
the source's purpose-level catch-all — `else(_) { fail }` (:143-145), the arm that fails every
non-Mint script purpose — onto the redeemer-level `CASE ELSE` ("CASE ELSE below carries that
totality"). The two dispatch dimensions are distinct: `CASE ELSE` catches unknown redeemers, not
other purposes. The claim is immaterial in effect — the artifact rejects unconditionally, so it
does fail for every purpose, the totality being carried by the whole validator rather than by
`CASE ELSE` specifically — and the purpose gap itself is loudly disclosed at `.abas:74-78`, so
nothing is overstated about capability or acceptance. The same-wave sibling CU-052 worded the
same source feature more carefully (".abas:82-84: the SPENDING boundary here likewise rejects any
non-spending execution at the boundary"). Wording refinement only; no rewrite demanded.

No deviation from an accepted precedent without recorded justification was found beyond O-1
(pre-adjudicated and disclosed).

## 4. Honesty (blocking) — PASS, zero findings

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited; none overstated,
none fabricated:

- **Hashes:** artifact sha256 `a40c27f5…e5b8` (my `shasum` — matches the ask and coverage.jsonl);
  source sha256 `77bcafff…6327` (my `shasum` — matches the ask, header `:6`, SOURCE.md:9,
  units.jsonl). SOURCE.md's "Provenance verified by lane: yes" is corroborated.
- **Lane id:** `w3-cu-0053-adabasic` (`.abas:11`) matches coverage.jsonl's adabasic row verbatim
  (my read) — ABA-24(2).
- **Wave/category/scope:** SOURCE.md "Token / policy framework / W3" matches units.jsonl
  (`"category": "Token / policy framework"`, `"wave": "W3"`) and W3-selection.md:91 (row 16,
  main path blacklist_mint.ak, kyc substandards as variants) — my reads. The artifact covers
  exactly the source-of-record file; the multi-script split (blacklist spend, kyc, kyc-extended)
  is the selection's own recorded disposition, not a silent drop by the lane.
- **Header banner line citations:** every source-line reference in `.abas:14-103` checked against
  my full reads — validator bounds 21-146, init 27-35 (utxo_ref check 28-32, validate call :34),
  insert 37-88 (signature 39-43, covering input 46-48, has_nft :51, validated outputs 54-58,
  updated 62-66, inserted 68-74, conjunction 75-87 with 28-byte :77, ordering :81-82, two-outputs
  :84), remove 90-139 (signature 92-96, two datums 98-108, one output 111-113, burn 116-117,
  merge 120-130, conjunction 132-138), else 143-145 — all exact. Helper citations all exact:
  linked_list.ak:77-108/136-155/150-151/153/47-74/195-201/204-210, types.ak:99-106/:8,
  utils.ak:103-105 (each verified against the pinned bytes; the sentinel literal on :151 is
  60 hex chars = 30 bytes by my count, matching the header's "30-byte all-ff sentinel" and
  LIMITATIONS:51's "60 hex chars").
- **LIMITATIONS adabasic section (:41-51) claim-by-claim:** every ABA-rule cite checks against
  the style guide (ABA-20 minting row for :41; ABA-16/FAM-2/ABA-24(3) for :42; ABA-20's
  iteration/value/bytestring/redeemer-binding rows for :43-45; ABA-22 rung (b) for :46). The
  out-of-path helper disclosure (:48) is true (files exist at the pin, my reads). The stdlib
  claim in :51 is true: freeze-and-seize/aiken.toml pins `aiken-lang/stdlib` `v3.0.0` (my read)
  and no `pub fn has_nft` definition exists anywhere in the corpus checkout (my grep) — the
  helper is used (blacklist_mint.ak:51, linked_list.ak:131,153) but externally provided. The
  net-relation sentence (:47) is present and accurate.
- **Parse evidence:** the lane's "Parse route not run (ask forbids parsers/compilers)" (:49) is
  consistent with VERIFICATION.md being the controller's mechanical gate — and that gate record is
  genuine: my own run of the prescribed command reproduces exit 1 and the identical first
  diagnostic line, byte for byte (§6).
- **No overstatement found:** the artifact claims nothing expressible beyond the reject-all
  dispatch, claims no deployment fitness ("not a deployable replacement"), and invents no
  verification. The Init-leg phrasing "mints exactly the origin token" mirrors the source's own
  comment (linked_list.ak:130 "exactly one origin token and no other tokens from this policy");
  the check-vs-comment nuance is honestly disclosed in LIMITATIONS:51's has_nft uncertainty note.

## 5. License/provenance (blocking) — PASS, zero findings

Field-by-field (`.abas:1-12` vs the dispatch data, units.jsonl, coverage.jsonl, and my hashes):

| Field | Header value | Verdict |
|---|---|---|
| unit-id | CU-053-cip-113-programmable-tokens-platform | ✓ units.jsonl `unit_id` |
| corpus-row | CC-0053 | ✓ units.jsonl `contract_id`, row_number 53 |
| source-repo | cardano-foundation/cip113-programmable-tokens-platform | ✓ |
| source-commit | e63fa0af433ee39b2069521c2dd7579e1c919f89 | ✓ units.jsonl + local pin dir `e63fa0af433e` |
| source-path | src/substandards/freeze-and-seize/validators/blacklist_mint.ak | ✓ |
| source-sha256 | 77bcafff…6327 | ✓ **my shasum of the corpus file matches** |
| license | Apache-2.0 | ✓ units.jsonl `"license": "Apache-2.0"`; permissive, no GPL/AGPL concern (A8) |
| purpose | minting | ✓ the source's sole purpose (`mint(…)` :22), accurately stated; the unrenderability is disclosed in-banner |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | ✓ dispatch pin; matches coverage.jsonl `baseline_pin` |
| date | 2026-09-27 | ✓ W3 review-window date; matches SOURCE.md:12 and VERIFICATION.md:3 |
| lane | w3-cu-0053-adabasic | ✓ coverage.jsonl verbatim (my read) |
| reviewer | queued (+ gloss) | ✓ correct for round 1 (zero CU-053 rows in review-log.jsonl, no prior dossier — my reads); see O-1 |

SOURCE.md carries the same A1 dataset correctly (row id, contract, category/wave, repo, pin, path,
sha256, license, base commit, date, per-language artifact paths; the adabasic row's path and
`minting` purpose match the artifact's bytes — my checks). Header keys are the campaign's
lowercase short form, uniform across every accepted artifact I censused (pilot CU-017/CU-201
through all W3 siblings) — ABA-02's PascalCase template keys are convention, not syntax.

## 6. Parse evidence (blocking) — PASS, zero findings; A6 reproduced

My run, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.abas
→ examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.abas:106:1: [ABAS-E2101] TARGET requires a dotted target name
→ EXIT=1
```

- Matches VERIFICATION.md's adabasic record (line 28) exactly: same command route
  (`dune exec adabasic -- parse`, executed via the installed binary — the ask's prescribed
  reproduction), exit 1, mechanical state `parse-rejected-route-prelock`, and the identical first
  diagnostic line. Matches coverage.jsonl's adabasic row (parse_exit 1, same diagnostic prefix
  `…abas:106:1: [ABAS-E2101] TA`, gate_verdict OK) — my read.
- The rejected form is `TARGET PlutusV3` (`.abas:106`) — the LOCKED spelling (fixture:2, ABA-03
  DO); the pre-lock route demands the dotted `Cardano.PlutusV3` (ABA-03 DON'T). Anchor: the locked
  fixture itself fails the same way under the same binary — my run:
  `test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted
  target name`, exit 1. This is precisely the locked-surface-vs-pre-lock-route divergence the ask
  describes as evidence, not a defect.
- **A6 determination:** every locked-surface form in the artifact is authority-sanctioned (§2
  table) AND the parse failure is reproduced by me and logged in VERIFICATION.md →
  **a6_confirmed = true** → ACCEPT maps to `accepted-pending-route`.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless absolute)

1. `shasum -a 256` artifact → `a40c27f52459e589dc9d3bcf2ff302a0bc07a5de26b0d14c397efa3b56a6e5b8` (matches ask + coverage.jsonl)
2. `shasum -a 256` corpus source `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/…/blacklist_mint.ak` → `77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327` (matches ask + header + SOURCE.md + units.jsonl); file read in full (146 lines)
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…f649d9` (matches style-guide tier-1 pin)
4. Read in full, same pin: `lib/linked_list.ak` (211 lines), `lib/types.ak` (117 lines), `lib/utils.ak` (131 lines); every helper line-range cited by the artifact verified
5. `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.abas` → exit 1, diagnostic `.abas:106:1: [ABAS-E2101] TARGET requires a dotted target name` (A6 reproduction; byte-identical to VERIFICATION.md:28)
6. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, same E2101 at :2:1 (locked-surface anchor)
7. Ledger audits (READ ONLY): units.jsonl CC-0053 row; coverage.jsonl CU-053 adabasic row; review-log.jsonl → zero CU-053 rows (round-1 determination)
8. Line-citation audit: every blacklist_mint.ak line reference in the artifact banner (`.abas:14-103`) checked against my full source read (§1 table)
9. Statement/whitespace census: non-comment statement enumeration (exactly the sixteen sanctioned forms), leakage grep (`*>`, `%`, braces, `MATCH`/`WHEN`/`WITH`/`CONST`/`MINTING`/`FOR EACH`/`GOTO`/`PROGRAM`/`PARAMS`/`TRANSACTION_*`/`OUTPUT_PAID`/`SHA2`/`IMPORT`/`BEGIN` — matches only in comment prose), non-ASCII sweep, tabs/trailing-space/CR sweeps (none), `wc -l` → 138
10. Sentinel byte count: `sed -n '151p' lib/linked_list.ak | tr -cd 'f' | wc -c` → 60 (= 30 bytes)
11. `cat freeze-and-seize/aiken.toml` → `aiken-lang/stdlib` `v3.0.0` pin; `grep -rln "pub fn has_nft"` over the pinned repo → no definition (used-only, external stdlib)
12. Phase 8 authority: `phase8-action-ledger.json` actions[13] (LD-A4 `SELECT CASE REDEEMER … CASE ELSE REJECT "unsupported redeemer" END SELECT` sanction) and actions[11] — my reads
13. Precedent reads: CU-201 (accepted pilot minting fail-closed record — the direct structural precedent), CU-017 (accepted pilot per-leg reject ladder), CU-052 (same-wave sibling, same convention), FC04 adabasic port (pre-lock contrast), W1 CU-025-cardalog and CU-037-karda REVIEW.md (reviewer-token gloss adjudications, first-hand), CU-051-adabasic W3-r1 REVIEW.md (same-round calibration only — verdict formed independently)
14. Convention censuses: reviewer tokens across all campaign `.abas` (77 bare / 5 glossed); lowercase header keys uniform across pilot + W3
15. `git rev-parse HEAD` → 57449e0d3d593febc0ac1da489f616cb3fc1544f (recorded above)

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the parse gate used the existing
  `_build/install/default/bin/adabasic` binary as instructed. It was present and functional.
- I did not verify SOURCE.md's campaign-wide "120/120 provenance_ok" boilerplate beyond this unit
  (artifact + source hashes verified; the 120-lane claim is controller-level).
- I could not read the W3 dispatch ask itself (not in the repo); the lane's claims about it
  (e.g., "the ask forbids parsers/compilers") are corroborated only indirectly — by the ask given
  to me, which forbids the same for review, and by VERIFICATION.md's gate being controller-run.
  Immaterial to the verdict either way.
- I did not review the content of the four sibling-language artifacts (out of scope; hashed only
  for SHA256SUMS integrity) — their reviews belong to their own reviewers.
- I did not execute any corpus code (hard law) and did not compile the Aiken source or fetch
  aiken-lang/stdlib v3.0.0; `has_nft` semantics were read from the pinned repo's usage and
  comments, with the uncertainty disclosed by the lane in LIMITATIONS:51.
- I did not check route behavior beyond the prescribed `parse` reproduction (route semantics are
  the controller's check per the plan; A3 was judged by sanction, not route acceptance).
- The repo's other substandard validators (blacklist_spend.ak, kyc, kyc-extended) were not read:
  the wave selection records them as split-out variants (W3-selection.md:91, units.jsonl notes),
  outside this unit's source of record.

## Bias-control attestation

The translator's self-report was not in the repo and was not requested or reconstructed. The
unit's SOURCE.md and LIMITATIONS.md were treated as claims under audit: every claim I could test
was tested (§4); none was credited as proof. Verdict formed from the artifact bytes, the pinned
corpus source (plus its three cited helper modules), the style authorities, and my own command
runs listed above.
