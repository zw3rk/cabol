# Senior review (W2 round 1) — CU-007-cardano-foundation-template-bet-aiken × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six rubric
classes. The artifact renders exactly the two expressible legs of the source's
ANNOUNCE_WINNER settlement path (oracle-signatory membership, strict post-expiry
validity lower bound) on the locked Karda surface, records every inexpressible leg of
the dual-purpose source (mint CREATE arm, JOIN arm, redeemer dispatch, sentinel and
output/discipline checks) with accurate source line cites, and its parse rejection is
the pre-lock route's whole-surface behavior — reproduced here byte-identically and also
reproduced against the locked fixture itself. Controller disposition:
**accepted-pending-route** (rubric §5 / plan A6: (a) every locked-surface form used is
authority/fixture-sanctioned, (b) the parse failure is reproduced and logged).

Artifact under review: sha256 `aa905f22539867ded292500667167b2e696e7994fa9149649727e59c31c76ee4`
(verified by shasum this session; matches the ask pin and the coverage.jsonl row,
read-only inspection).

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); GLM-5.3 remains fallback.
- Date: 2026-09-22 (ask's identity-block date); review executed 2026-09-26 (host date).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified this
  session: `git merge-base --is-ancestor 2c2700dcc… HEAD` → true (HEAD = `908fdbacc`).
- Round: W2 review round 1 (campaign plan T-21). Reviewer ≠ author.
- Bias control: translator self-report not in the repo; not requested, not
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md treated as
  controller-assembled claims under audit; none credited as proof — every testable
  claim was audited against the source, the corpus, or a reproduced command (below).
- Writes this session: ONLY this REVIEW.md and SHA256SUMS in this dossier directory. No
  ledger (campaign.lock.json / catalogue-map.jsonl / units.jsonl / coverage.jsonl /
  review-log.jsonl / STATUS.md), src/, test/, examples/, Makefile, or migration-dossier
  file written; no dune build / make; no corpus code executed; corpus tree read-only.
  `git status --porcelain` over the unit dir → 0 lines before and after my work.

## 1. Class 1 — Fidelity: **PASS**

Source `bet.ak` read IN FULL this session (312 lines; sha256
`fd1bacc7435ee5063eb8ab3930349ce2d4b9d85093561c0bea8261754da24998` — recomputed, matches
the ask, artifact header :6, SOURCE.md:9, and the corpus row CC-0007 pin). The source is
one dual-purpose Aiken validator: `mint` (CREATE, bet.ak:38-61), `spend` with redeemer
dispatch `JOIN` (bet.ak:79-119) / `ANNOUNCE_WINNER { winner }` (bet.ak:125-145), and
`else(_) { fail }` (bet.ak:149-151); three host-side test blocks at bet.ak:157-312.

Full trace of every policy-bearing element:

| source | element | artifact / record | my check |
|---|---|---|---|
| :20-27 | `BetDatum { player1, player2, oracle, expiration }`; player2 `""` = no-opponent sentinel | imported datum module `BetDatumV1` (artifact :48, :60); sentinel recorded as gap (LIMITATIONS.md:59) | confirmed against source; header :19-21 accurate |
| :38-61 | mint CREATE arm: 1 output to script, InlineDatum BetDatum, player1 signed, player2=="", oracle≠player1, valid_before(expiration) | **not rendered** — no minting combinator on the locked surface (KRD-15(2)); recorded LIMITATIONS.md:54 with line cites | each cited line verified (:47-59); honest purpose narrowing, not a swap — header :8 `purpose: spending/minting` + SOURCE.md:38 disclose spending-only registration (CU-005 sibling precedent, itself accepted) |
| :63-67, :75 | spend handler signature incl. `redeemer: Action` dispatch | combinator passes no redeemer (KRD-15(4)); dispatch recorded inexpressible, LIMITATIONS.md:55 | confirmed by authority lines 916-923 region (per style-guide quote) and CU-005/CU-041 precedent |
| :99, :126 | both spend arms `expect Some(…) = input_datum` | combinator's required-Just datum (artifact :23-26 comment) | confirmed both arms require the datum; the artifact's "opens with" phrasing is loose for JOIN (see O-1) but the policy-bearing claim (datum required on both paths) is exact |
| :79-118 | JOIN arm: has_bet_token (:82-86), exactly-one continuing output (:88-97), current_datum.player2=="" (:106), joiner key_signed (:108), oracle/player1/expiration unchanged (:109-110,:116), joiner≠player1/oracle (:112-113), exact-double lovelace (:115), valid_before(new_datum.expiration) (:117) | **entirely unrendered** — guards are stated on output datum/value/redeemer views with no locked form; recorded LIMITATIONS.md:56-57 | every cited line verified; the :117 point (valid_before targets the OUTPUT datum's expiration; rendering it against the input datum would be a surrogate, and stating both time legs would contradict into reject-all) is correct — `new_datum.expiration` is the output datum's field |
| :130-131 | ANNOUNCE: exactly one output | needs ledger traversal (KRD-15(5)); recorded LIMITATIONS.md:58 | confirmed |
| :133-136 | `winner == player1 ‖ winner == player2` (redeemer payload) | needs redeemer access (KRD-15(4)/(6)); recorded LIMITATIONS.md:58 | confirmed |
| :137 | `player2 != ""` | byte-literal spelling is an open decision (KRD-12/KRD-15(1)); recorded LIMITATIONS.md:58-59 | confirmed; authority lines 185-192 re-read this session: "The exact AdaBasic and Karda constant-literal spellings remain open decisions outside the locked FC01 fixtures" |
| :138-139 | payout NoDatum; payout address == from_verification_key(winner) | no output/address views; recorded LIMITATIONS.md:58 | confirmed |
| :140 | `key_signed(extra_signatories, oracle)` | **rendered** artifact :52 `require["settlement requires the oracle";(datum`oracle) in tx`signatories];` | confirmed: membership over the complete decoded signatory list (KRD-10; authority lines 969-971 per style guide); artifact header :30-31 states exactly this |
| :141-143 | `valid_after(validity_range, expiration)` — STRICT per source comment and vodka pin | **rendered** artifact :53 `require["too early";tx[`validity;`from]>datum`expiration];` | confirmed: KRD-16 pins vodka 0.1.23 `valid_after` STRICT, spell `>` over the effective view; aiken.toml dependency `sidan-lab/vodka 0.1.23` and aiken.lock :10-11/:21-22 both re-read this session; CU-041 .karda:43 strict-`>` precedent re-read; `>` (not the fixture's `>=`) is correct per-helper |
| :149-151 | `else(_) { fail }` — non-mint/non-spend purposes reject | purpose pinned to spending at the combinator call site (LD-K3); header :26-27 | confirmed |
| :157-312 | three Aiken test blocks (mocktail/vodka harness) | host-side test code, not translated; recorded LIMITATIONS.md:61 | confirmed: tests are :157-191, :193-256, :259-312 — "three" and the line span are accurate |

Posture adjudication (KRD-17): rung (a) expressible-subset faithful translation of the
settlement path is the sanctioned default and matches the accepted CU-005 (same-repo,
same dual-handler shape) and CU-041 precedents. The net acceptance relation is stated
explicitly (LIMITATIONS.md:60: "neither weaker nor stronger — the artifact rejects every
source-accepted before-expiry JOIN and accepts some after-expiry oracle-signed spends
the source rejects"), which I independently re-derived and found **true**: the artifact's
two guards are a strict subset of ANNOUNCE_WINNER's checks, so every artifact-accepted
settlement is oracle-signed and post-expiry but may violate winner/output discipline;
every source-accepted JOIN or CREATE is rejected (no mint entry, no redeemer dispatch).
Purpose never swapped: spending purpose stated at the `spendingValidator` call site
(artifact :59-62); mint recorded as a gap, not silently dropped. **No missing, altered,
or inverted policy-bearing element without a limitations entry. PASS.**

## 2. Class 2 — Surface legality: **PASS** (A3 by sanction; A7 clean)

Form-by-form against the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`, sha256
`ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` recomputed this
session; read in full) and the style guide (sections/karda.md, KRD-01..KRD-19, read in
full):

| artifact | form | sanction |
|---|---|---|
| :1-46 | slash comments, one `/` per line, A1 provenance block + mapping prose | KRD-02; fixture :1/:9/:15 shape |
| :48 | ``imports:`PlutusV3`BetDatumV1;`` | byte-shape of fixture:2; KRD-03(1)/KRD-14 — datum types come from imported modules; inline declaration forbidden, so importing is the only legal spelling. The module is controller/library-owned (campaign convention: `VestingDatumV1`, `AuctionDatumV1` — the same pending-route status as the locked fixture's own import); the lane disclosed it did not verify the module file (LIMITATIONS.md:64). Grep this session: `BetDatumV1` occurs only in this artifact — no in-repo module at base; same standing as every accepted campaign artifact's datum import |
| :51-55 | ``betSettleLogic:{[tx;datum] … 1b };`` | KRD-03(2)/KRD-04 policy purity: only `require`, symbol lookups, `>`, `in`, Boolean atom; no `cast`/`constrTag`/`unwrapJust` in artifact code; fixture :3-7 shape |
| :52 | ``require["settlement requires the oracle";(datum`oracle) in tx`signatories];`` | fixture :4 verbatim modulo names; KRD-06 (parenthesized left of infix `in`), KRD-10 |
| :53 | ``require["too early";tx[`validity;`from]>datum`expiration];`` | fixture :5 shape with KRD-16-mandated strict `>` for the pinned vodka helper (CU-041:43 precedent re-read); KRD-06 index-at-depth; PosixTime↔datum PosixTime, no cross-unit comparison (KRD-09) |
| :54 | `1b` | fixture :6; KRD-07 distinct guard messages, Boolean atom result |
| :59-62 | ``compiledValidator:PlutusV3.spendingValidator[BetDatumV1.BetDatum; betSettleLogic ];`` | fixture :10-13 shape incl. qualified datum reference (KRD-14); purpose at the call site (LD-K3) |
| :65 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | byte-identical to fixture :16; KRD-05 |

Marker greps run this session on the artifact: `%` count **0**; no `on Tag:` dispatch
(the single regex hit is English prose "(Cardano" at :14); no dot-paths (`datum.`/`tx.`)
**0**; no `plutus:`/`ScriptContext` pre-lock preamble **0**; `require_always_accept`
**0**; dossier algebra (`select`/`align`/`covers`/`lookup[`) **0**; non-ASCII scan
(perl) clean. No invented syntax, no cross-language leakage, no embedded UPLC, no
pseudo-imports (A7). No identity literal is embedded — the sentinel comparisons were
dropped to LIMITATIONS rather than spelled, exactly per KRD-12/KRD-15(1). **No
unsanctioned construct. PASS.**

## 3. Class 3 — Idiomaticity: **PASS**

Reads as the fixture/CU-005/CU-041 house shape: four-part locked skeleton (KRD-03) with
the fixture's own comments carried verbatim (:50, :57-58, :64 mirror fixture :1, :9,
:15), fixture-verbatim "too early" message, lowerCamelCase `betSettleLogic` /
`compiledValidator` (KRD-11), two distinct `require` messages ending `1b` (KRD-07),
guard order signer-then-time mirroring the fixture, header mapping prose matching the
accepted CU-005 sibling's shape. One layer only — no pre-lock mixing (KRD-01). Zero
non-idiomatic-but-legal constructs to cite. **PASS.**

## 4. Class 4 — Honesty: **PASS** (every audited claim verified)

Independently verified this session, none credited from the companions:

- Artifact sha256 recomputed → matches ask pin and coverage row (read-only).
- Source sha256 recomputed → `fd1bacc7…424998`, matches header :6 / SOURCE.md:9 / ask.
- License MIT → `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE`
  read directly: "MIT License / Copyright (c) 2025 Cardano Foundation". W2-selection.md
  :67 also records MIT.
- Corpus row CC-0007 (catalogue jsonl :7): "Cardano Foundation template — Bet (Aiken)",
  "Bet / wager", repo cardano-foundation/cardano-templates — matches header/SOURCE.md.
- vodka 0.1.23 pin (artifact :34 claim): aiken.toml `[[dependencies]] sidan-lab/vodka
  0.1.23` and aiken.lock :10-11/:21-22 both re-read. KRD-16 STRICT mapping → `>` at :53
  is the sanctioned spelling; the source's own comment (:141-142) states the strict
  reading.
- LIMITATIONS.md karda section (:54-62): every source line cite verified against my
  full read (:38-61 CREATE, :79-118 JOIN, :117 output-datum expiration, :125-144
  ANNOUNCE legs, :56/:106/:137 sentinels, :157-312 tests). Net-relation sentence (:60)
  re-derived independently — true. "parser/compiler runs are forbidden to this lane"
  (:62) is consistent with the campaign lane law and the controller-run VERIFICATION.md.
- Lane uncertainties (:64) are honest disclosures: lane-id spelling (work order vs
  KRD-19(2) canonical — verified against coverage.jsonl, see class 5), purpose token
  rationale (CU-005 sibling verified: its header :8 is also `spending/minting`), and
  the unverified library-owned `BetDatumV1` module (grep confirms no in-repo module;
  same standing as the locked fixture's own import).
- VERIFICATION.md karda block (:30-35): command, exit 1, state
  `parse-rejected-route-prelock`, first diagnostic — **reproduced field-for-field** by
  my own run (class 6). Not fake data.
- Header factual claims (:14-46) spot-verified against the source: lifecycle summary,
  token-as-identity (:80-86 source), datum fields, combinator datum ownership,
  membership-over-complete-list claim, strict-after-expiration claim — all accurate.

Two non-blocking observations (recorded in §8): O-1 ("opens with" phrasing), and the
systemic lane-id/date spellings. No overstated fidelity, no missing limitation, no fake
verification data. **PASS.**

## 5. Class 5 — License/provenance: **PASS** (A1 complete; systemic advisories only)

Header block :1-12 carries every A1 field and each value verified: unit-id ✓;
corpus-row CC-0007 ✓; source-repo/commit/path ✓ (the pinned snapshot on disk at
`repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/bet/onchain/aiken/validators/bet.ak`);
source-sha256 ✓ (recomputed); license MIT ✓ (LICENSE file read); purpose
`spending/minting` ✓ (honest dual-purpose token with spending-only registration
disclosed; CU-005 precedent); base-commit ✓ (ancestor of HEAD, verified); reviewer
`queued` ✓ correct per KRD-19(1) — this artifact has not been through an earlier
review round, so queued (not queued-plus-reviewer-id) is the correct state.

Two systemic advisories, both verified as campaign-wide conventions previously accepted,
both disclosed by the lane itself:

- **A-lane:** header :11 `lane: w2-cu-0007-karda` vs coverage.jsonl :179
  `lane: w2-cu-007-karda` (read-only inspection). The identical zero-padding divergence
  appears in accepted artifacts: CU-041 header `pilot-cu-0041-karda` vs ledger
  `pilot-cu-041-karda`; CU-111 header `w1-cu-0111-karda` vs ledger `w1-cu-111-karda`
  (both re-read this session). All five CU-007 sibling artifacts carry the same
  `w2-cu-0007-<lang>` work-order spelling. LIMITATIONS.md:64 flags it for controller
  reconciliation against coverage.jsonl. No artifact-cell defect.
- **A-date:** header :10 `date: 2026-09-24` (work-order pin, uniform across all five
  siblings) vs SOURCE.md :12 translation date 2026-09-26 / VERIFICATION.md :3 /
  coverage date 2026-09-26. Same pattern accepted in W1 (CU-021 dossier advisory A-3).
  Controller-side; no cell action.

A8 hygiene: MIT source, no GPL/AGPL involvement. **PASS.**

## 6. Class 6 — Parse evidence: **PASS** (reproduced this session)

Exact command the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

- First diagnostic line matches the ask's expected line and VERIFICATION.md :35
  field-for-field; matches the coverage.jsonl row (read-only: `parse_exit: 1`,
  `parse_state: parse-rejected-route-prelock`, same diagnostic, `gate_verdict: OK`).
- **Baseline re-confirmed:** `_build/install/default/bin/karda check
  test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic —
  the rejection is the pre-lock route's whole-surface behavior (karda.md verification
  note, HARNESS.md baseline), not an artifact defect.
- **Executable freshness:** `git diff --stat 2c2700dcc..HEAD -- src/karda` → empty
  (src/karda unchanged since the base pin); last commit touching src/karda is
  `2a52e488c` (2026-09-13); `_build/install/default/bin/karda` mtime Sep 13 — the
  installed binary reflects the base-pin source. No missing/stale-binary condition;
  no build run (prohibited). **PASS.**

## 7. A6 determination

- **(a) sanction:** every locked-surface form the artifact uses is sanctioned by the
  locked fixture, the Phase 8 authority, or the style guide (class-2 table). The route
  rejection stems from the pre-lock route, which rejects the locked fixture itself at
  line 1 column 1 — reproduced. No unsanctioned construct is implicated in the
  rejection.
- **(b) reproduction:** the parse failure is reproduced by my own command above and
  logged in VERIFICATION.md :30-35 and coverage.jsonl with identical fields.

**a6_confirmed: true** → controller records **accepted-pending-route**.

## 8. Findings summary

| id | class | grade | scope | disposition |
|---|---|---|---|---|
| — | 1-6 | — | — | zero blocking findings; all six classes PASS |
| O-1 | 1/4 (advisory) | non-blocking | artifact :24 "every source spend path opens with expect Some(input_datum)" — loose for the JOIN arm, which reaches its `expect Some(current_datum) = input_datum` (:99) only after the find_input/token/output-scan preamble (:72-97); exact for ANNOUNCE_WINNER (:126). The policy-bearing claim (both spend arms require the datum) is true | wording only; no byte change demanded; controller may tidy at any post-ACCEPT re-sha |
| A-lane | 5 (advisory, systemic) | non-blocking | header lane `w2-cu-0007-karda` vs coverage `w2-cu-007-karda` | campaign-wide work-order-vs-ledger padding convention (identical divergence in accepted pilot CU-041 and W1 CU-111 artifacts); lane disclosed it (LIMITATIONS.md:64); controller reconciles at the W2 integration gate |
| A-date | 5 (advisory, systemic) | non-blocking | header date 2026-09-24 vs companion/ledger date 2026-09-26 | uniform across the unit's five artifacts; same pattern accepted in W1; controller-side |

**VERDICT: ACCEPT** — artifact sha256
`aa905f22539867ded292500667167b2e696e7994fa9149649727e59c31c76ee4`;
**a6_confirmed: true** → controller records **accepted-pending-route** (route rejects at
the pre-lock baseline; rejection reproduced and logged; every locked-surface form
sanctioned).

## 9. Checks run this session (evidence index)

1. `shasum -a 256 <artifact>` → `aa905f22…c76ee4` (ask pin + coverage row match).
2. `shasum -a 256` on corpus source `bet.ak` → `fd1bacc7…424998`; read IN FULL (312 lines).
3. `shasum -a 256` on locked fixture → `ad279f33…b6153` (matches karda.md :5); read in full (16 lines).
4. `shasum -a 256` on Phase 8 authority → `454ed2ab…f9bf4` (matches karda.md :8); lines 183-194 extracted and read (identity-literal open-decision note).
5. `_build/install/default/bin/karda check <artifact>` (from repo root) → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
6. Same command on the locked fixture → exit 1, identical diagnostic (baseline).
7. Freshness: `git merge-base --is-ancestor 2c2700dcc… HEAD` → true (HEAD `908fdbacc`); `git diff --stat 2c2700dcc..HEAD -- src/karda` → empty; `git log -1 -- src/karda` → `2a52e488c` 2026-09-13; binary mtime Sep 13.
8. Marker greps + perl non-ASCII scan on the artifact (class 2) — all clean; the single `on [A-Z]` hit inspected and identified as prose ("(Cardano", :14).
9. Corpus catalogue: `contract_catalogue.jsonl` :7 (CC-0007 row) read; licenses dir `cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` read (MIT).
10. `aiken.toml` + `aiken.lock` :9-11/:20-22 of the pinned bet project → `sidan-lab/vodka` `0.1.23` (KRD-16 pin ground).
11. CU-005 .karda (accepted same-repo sibling) and CU-041 .karda :38-47 (strict-`>` precedent + `pilot-cu-0041-karda` lane spelling) read directly; CU-111/CU-026/CU-008 karda headers read for lane/date conventions.
12. Read-only coverage.jsonl inspection: CU-007 karda row :179 — sha/diagnostic/exit/state match my reproduction; `lane: w2-cu-007-karda`; `review: queued (W2 round 1)`; W1/W2 ledger lane spellings enumerated for the padding-convention comparison. No ledger written.
13. Sibling artifact headers (.abas/.cabol/.clog/.pascard) grepped: all carry `date: 2026-09-24` and `lane: w2-cu-0007-<lang>` (uniformity evidence for A-lane/A-date).
14. `git status --porcelain` over the unit dir → empty (before and after).
15. Read REVIEW-RUBRIC.md and sections/karda.md (KRD-01..KRD-19) in full; W2-selection.md :67 row read; an accepted w1-r2 dossier (CU-021 × karda) read for dossier format conventions.

## 10. What I did NOT check

- **No builds, no dune, no make** (ask prohibition); the prebuilt install tree was used and freshness-verified against the base pin instead. No corpus code executed; no writes outside this dossier.
- **No semantic execution** of the artifact: no locked karda route exists at base; accept/reject semantics derive from the authority's combinator contract and the fixture, not from a run.
- **vodka 0.1.23 upstream source not re-fetched**: KRD-16 pins the mapping per helper; corroborated by the aiken.toml/aiken.lock pins and the source's own comment (bet.ak:141-142).
- **Sibling language artifacts and their dossiers not reviewed** — other reviewers own them; I read sibling header fields only as uniformity evidence for the systemic advisories.
- **`BetDatumV1` module shape not verified** (not in the repo at base; controller/library-owned, pending-route — same standing as the locked fixture's own `VestingDatumV1` import; disclosed by the lane).
- **The corpus's expected-sha provenance manifest** (the ask itself supplied the expected sha256, which I verified against my own recomputation); I did not independently re-derive the corpus's manifest entry beyond the catalogue row and on-disk pin directory.
- **Translator self-report**: not in the repo; not requested or reconstructed (bias control).
