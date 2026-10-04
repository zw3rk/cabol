# T-27 disposition-set review — class `wave-selection-pass` (17 records)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md).
- **Date:** 2026-09-30. **Campaign base commit:**
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Scope:** every `dispositions.jsonl` record with
  `blocker_class: "wave-selection-pass"` (17 rows), audited against the
  corpus (read-only), the wave selection docs, `units.jsonl`,
  `coverage.jsonl`, and campaign plan §4/§4.5/Stage 3.
- **Verdicts:** 15 UPHOLD, 1 UPHOLD-with-recorded-defect (CC-0158,
  evidence-path overclaim), 1 ESCALATE (CC-0083).

## What this class is

Rows that PASSED all §4.3 gates (complete-source, license recorded, on-chain,
expressible — each field re-read in `units.jsonl`, all 17 hold) but were
translated by no wave. Plan §4.5 makes waves capacity-bounded category
selections (pilot 10 → W1–W6 of 24/24/24/18/14/13 = 127 translated of 158
gate-passing units), and plan Stage 3 (T-25/T-27) explicitly requires honest
disposition of unselected rows. `wave-selection-pass` is not one of the five
blocker classes plan T-25 names (fragment/license/off-chain/capability/duplicate),
but it is the truthful label for these rows — none of the five named classes
would be true. 127 translated units confirmed in `coverage.jsonl`; **zero
overlap** with the 17 audited unit_ids (checked programmatically).

Two sub-populations, structurally distinct:

1. **9 wave-tagged rows** (W1/W2 tags) — every one is explicitly itemized in
   its home wave's "rows not picked" section with a substantive reason:
   - W1-selection.md:140-145 itemizes CU-049, CU-156 (+CU-112 pilot) as
     "W1-tagged rows not picked (3)" — both of my class's W1 rows covered.
   - W2-selection.md:138-168 "W2-tagged rows not picked (10)": CU-034, CU-054,
     CU-056, CU-091, CU-107, CU-132, CU-140, CU-151, CU-158, CU-209 — all 7 of
     my class's W2 rows covered; the other 3 (CU-056→W4, CU-107→W3,
     CU-132→W4) were in fact picked later.
2. **8 W0-candidate rows** — no wave owed W0-candidates itemization (each
   wave's law prefers its own tag). The registry is candid: "NO per-row pass
   note exists (pilot-bias era); flagged for T-27 judgment". The cited bias
   law exists verbatim at `waves/W0-pilot-selection.md:14-17` ("…biased to
   `complete-source` and clean licenses, W0-candidate rows preferred…").

## Verdict table

| contract_id | unit / title | verdict | evidence summary |
|---|---|---|---|
| CC-0003 | CU-0003 Atomic transaction (Aiken) | UPHOLD | bias law exists (W0:14-17); all facts verified on disk; mechanism redundant |
| CC-0034 | CU-034 Storage (Scalus) | UPHOLD | real note W2:139-140; redundancy verified |
| CC-0049 | CU-049 Seedelf Wallet | UPHOLD | real note W1:140-142; schnorr.verify verified on disk |
| CC-0054 | CU-054 Masumi payment service | UPHOLD | real note W2:141-144; 82,160B verified exactly |
| CC-0083 | CU-083 Withdraw-zero / stake-validator | **ESCALATE** | unique stake-validator row, no documented ground anywhere |
| CC-0091 | CU-091 Mesh content ownership | UPHOLD | real notes W2:147-149 + W3:166-168; vodka-absence verified TRUE |
| CC-0093 | CU-093 Mesh Hello World | UPHOLD | bias law exists; signer-gate content covered by CU-029/CU-111 |
| CC-0098 | CU-098 OpShin Always true | UPHOLD | bias law exists; body is literally `pass` (verified) |
| CC-0099 | CU-099 OpShin Assert sum | UPHOLD | bias law exists; datum+redeemer arithmetic widely covered |
| CC-0101 | CU-0101 OpShin Gift | UPHOLD | bias law exists; pkh-datum gate = CU-029 shape; row note names FC06 twin |
| CC-0102 | CU-0102 OpShin Inspect ScriptContext | UPHOLD | bias law exists; body `print(context.to_cbor())` verified, inexpressible subset recorded |
| CC-0109 | CU-0109 OpShin Parameterized | UPHOLD | bias law exists; CU-086 (W1) covers parameter-instance hygiene |
| CC-0140 | CU-0140 plutus-apps Future | UPHOLD | real note W2:156-158; derivatives rung filled by CU-055/132/056/150 |
| CC-0151 | CU-0151 plutus-apps Swap | UPHOLD | real note W2:159-161; swap shape covered by CU-097+CU-138; "eighth IntersectMBO" count accurate |
| CC-0156 | CU-0156 Plutarch design patterns | UPHOLD | real note W1:143-145; Aiken sibling CU-085 picked in W4 as the note proposed |
| CC-0158 | CU-0158 Plutarch crowdfunding | UPHOLD **with defect** | real note W2:162-165 only; evidence_path cites 5 further wave docs that contain no note |
| CC-0209 | CU-0209 Cardano property marketplace | UPHOLD | real notes W2:166-168 + W3:157-160; 9 validator-embedding JS scripts verified |

## Per-verdict evidence

### The 8 pilot-bias rows (no per-row note)

Common verified basis: `waves/W0-pilot-selection.md:14-17` carries the quoted
selection-bias law ("10 units spanning the category ladder …, biased to
`complete-source` and clean licenses, W0-candidate rows preferred, origin
spread as a plus"). All 8 rows are `wave: W0-candidate` in `units.jsonl`,
`completeness: complete-source`, permissive license, `on_chain: true`,
non-empty `source_sha256` — i.e. the pilot's hard biases held for them; they
lost the 10-slot contest on ladder coverage/origin spread, which is inherent
to a 10-unit pilot. The registry says exactly this and flags the missing note
for T-27 — candid, not concealment.

- **CC-0003 UPHOLD.** `atomic.ak` found at
  `extracted-contracts/GH-0018/atomic-transaction/onchain/aiken/validators/atomic.ak`,
  971B as claimed, sha256 `0700463c…` MATCH. Read on disk: self-described
  "Toy script"; mint gated on literal password `"super_secret_password"`,
  spend unrestricted. The mechanism (guarded mint + arbitrary spend in one
  tx) is covered by pilot CU-084 (mint policy + spend endpoint) and W3's
  mint-spend bundles (CU-035, CU-013/014, CU-016, CU-113). Convenience? No —
  content-near-zero redundancy.
- **CC-0083 ESCALATE.** See dedicated section below.
- **CC-0093 UPHOLD.** `hello-world.ak` (v2) found, 1,623B, sha256 MATCH.
  Note claim ("redeemer.msg == 'Hello, World!' && owner signed") matches
  source imports/logic shape; mocktail imports are test-only per row note.
  A signer/message gate is the most-covered shape in the translated set
  (pilot CU-029; W1 CU-111 in the same tutorial category). Mesh repo is
  represented by CU-092/094/095/097.
- **CC-0098 UPHOLD.** `always_true.py` read: 96B, validator body is
  `pass` — "empty-body validator" is literal truth. Zero translatable
  mechanism; any translated validator is a strict superset.
- **CC-0099 UPHOLD.** `assert_sum.py` 298B, sha256 MATCH; datum+redeemer==42
  arithmetic assertion — arithmetic datum/redeemer checks are exercised by
  CU-105 (exact-value match), CU-035, CU-205 among the 127.
- **CC-0101 UPHOLD.** `gift.py` 769B, sha256 MATCH; WithdrawDatum{pubkeyhash}
  + signatory check — the same policy as pilot CU-029 (577B receiver-pkh
  gate). The row's own units.jsonl note concedes it is "closest analogue to
  the family FC06 gift fixture" (a locked-surface exemplar already in the
  anchors). Redundant.
- **CC-0102 UPHOLD.** `inspect_script_context.py` read: 108B as claimed,
  body is `print(context.to_cbor())`. The note's split (field reads
  expressible; whole-context CBOR serialization not → LIMITATIONS entry) is
  the honest treatment; field-read introspection is heavily covered (CU-087
  UTxO indexer, CU-105 output scanning, CU-110 pool state). A translation
  would be mostly a limitations record.
- **CC-0109 UPHOLD.** `parameterized.py` 443B, sha256 MATCH;
  redeemer==compile-time-parameter maps to per-instance baked constant —
  W1's CU-086 (parameter-validation.ak, same repo) covers parameterized-
  instance authorization hygiene. Redundant.

### The 9 wave-documented rows

- **CC-0034 UPHOLD.** Note exists, W2-selection.md:139-140: "third twin of an
  already-picked pair family; CU-033 carries the linked-list mechanism".
  Verified: CU-033 (Aiken storage) is W2 pick #9. Substantive and true.
- **CC-0049 UPHOLD.** Note exists, W1-selection.md:140-142: "hand-rolled
  discrete-log Schnorr NIZK with gas-heavy modexp — the one hard
  crypto-authorization row; deferred from a deliberately fast wave".
  Verified: `seedelf-contracts/validators/wallet.ak` contains
  `use schnorr.{Proof, Register}` / `schnorr.verify(`. W5 later covered the
  zk-auth rung with CU-063 (zkLogin). The deferral was never re-itemized at
  W5, but the recorded ground (hard crypto out of a fast wave; rung covered
  elsewhere) is substantive and true.
- **CC-0054 UPHOLD.** Note exists, W2-selection.md:141-144. Verified exactly:
  `smart-contracts/payment-v2/validators/vested_pay.ak` is 82,160B ("~82KB").
  Budget ground, and the escrow/vested-payment family is covered (CU-138,
  CU-139, CU-210, CU-212, CU-047).
- **CC-0091 UPHOLD.** Notes exist at W2:147-149 and W3:166-168 (both cited by
  the disposition — accurate): "validators import vodka_*/content_ownership
  libs absent from the whole snapshot". **Verified TRUE by search:** `find
  …/extracted-contracts -type d -name "vodka*"` → empty; `content_registry.ak`
  imports `vodka_inputs`/`vodka_outputs` (lines 9-10) which exist nowhere in
  the corpus. (content_ownership/common+types DO exist; vodka does not — the
  note's claim is precisely the vodka part.) Substantive dependency ground.
- **CC-0140 UPHOLD.** Note exists, W2:156-158 ("outranked by the four named
  families; W4 candidate"). W4 later filled the financial state-machine rung
  (CU-055, CU-132, CU-056, CU-150 + four StateMachine rows) without
  re-itemizing CU-140, but the ground (derivatives rung covered; redundancy
  within IntersectMBO rows) holds.
- **CC-0151 UPHOLD.** Note exists, W2:159-161: "historical/archived legacy
  Plinth; swap escrow shape already carried by CU-097 (Aiken) + CU-138
  (Haskell); eighth-IntersectMBO redundancy not worth a slot". Count
  verified: W2 alone picked 7 IntersectMBO rows (CU-123, 135, 136, 138, 139,
  149, 152) — CU-151 would indeed be the eighth. Substantive and accurate.
- **CC-0156 UPHOLD.** Note exists, W1:143-145: "multi-script split needed;
  main path MerkelizedValidator duplicates the CU-085 mechanism in a second
  language — better in W4 alongside its Aiken sibling". Verified: the Aiken
  sibling CU-085 (merkelized-validator.ak) WAS picked in W4, resolving the
  redundancy ground exactly as the note proposed. CU-156 itself was not
  re-itemized at W4 (W4 has no excluded-notables section — a documentation
  regression, not a dishonest exclusion).
- **CC-0158 UPHOLD with recorded defect.** The per-row note exists and is
  substantive at W2-selection.md:162-165: "real contribution/refund machine,
  but 2,439-line monolithic validator … too heavy for the 24; prime W2 top-up
  or W4 anchor". Verified: `src/CrowdFundingOnChain.hs` = 2,438 newlines with
  no trailing newline = 2,439 lines, exactly as claimed; crowdfunding is
  covered by four translated rows (CU-011, CU-012, CU-136, CU-205). **Defect:**
  the disposition's `evidence_path` cites
  "W1-selection.md + W2-selection.md + W3-selection.md + W4-selection.md +
  W5-selection.md + W6-selection.md (per-row pass note)", but a grep of all
  seven wave docs shows CU-158 appears **only** in W2-selection.md:162. Five
  of the six cited documents contain no note; the citation overclaims the
  documentation. The blocker class and the exclusion ground are honest; the
  evidence path is not accurate as written and should be corrected to
  `waves/W2-selection.md:162-165`.
- **CC-0209 UPHOLD.** Notes exist at W2:166-168 and W3:157-160 (both cited —
  accurate): "≥8 embedded Helios validators in JS files with duplicate
  vendored web assets — a carve-out project, not a unit". Verified:
  `src-29-12-2024/scripts/` contains 9 validator-bearing JS files
  (buySellTokenProperty.js, buySellShareTokensMarket.js, 3 locking scripts,
  2 minting scripts, shareTokensTrade.js, updateNFTScript.js) in a 20-file
  unit. Substantive unit-granularity ground.

### CC-0083 — why ESCALATE

- Gates: all §4.3 fields hold (`units.jsonl`: complete-source, MIT, on-chain,
  sha256 `964a8ce3…` verified MATCH on disk against
  `lib/aiken-design-patterns/stake-validator.ak`, 2,886B; license record
  `licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE` =
  MIT, exists).
- Content: the withdraw-zero pattern (redeemer-table introspection over
  `Pairs<ScriptPurpose, Redeemer>`, withdrawal-credential checks) — read and
  confirmed on disk.
- **Uniqueness:** CU-083 is the ONLY row in the 158-unit inventory with
  category "Stake validator / withdrawal" (grep over `units.jsonl`), and no
  translated unit covers a stake validator / REWARDING-purpose script
  (checked the 127 translated unit_ids' categories/notes — the apparent
  stake/withdraw hits are auction bid-withdraw phrasing). Unlike its 16
  classmates there is NO redundancy ground.
- **No documented ground anywhere:** CU-083 appears in NO wave doc (grep over
  all seven). It was never picked and never itemized — the only row in this
  class whose exclusion has no recorded reason besides the generic pilot bias.
- **The campaign's own notes contradict the fall-through:** the row's
  `units.jsonl` note says "Natural wave W1 (authorization)" and
  "Pilot-suitable". W1-selection.md:146-148 claims "the eight W0-candidate
  picks above are every complete-source, hashed, permissively-licensed
  non-pilot row whose category is ladder-W1 … none remain unconsidered" —
  CU-083 is complete-source, hashed, MIT, non-pilot, W0-candidate, and
  row-noted natural-W1, yet was neither picked nor itemized. Either W1's
  completeness claim is false or the row note is wrong; both cannot stand.
- **Cost/benefit:** 2,886B library + example validator + tests; the
  disposition's own note asserts "REWARDING purpose and redeemer-table
  introspection are wired in the substrate" (i.e. expressible — taken from
  the registry note and CLAUDE.md's six-purpose wiring statement; I did not
  re-verify the substrate code).
- **Verdict:** this is the one row in the class where "no wave picked it"
  reads as fall-through, not selection. It should be queued for translation
  (a W-top-up) or given a real recorded exclusion ground (e.g. purpose-risk,
  as W3 recorded for CU-115's rewarding caveat).

## Checks run (all executed 2026-09-30 in this ask)

1. `grep '"blocker_class": "wave-selection-pass"' dispositions.jsonl` → 17
   records; full field dump of all 17.
2. Read all seven wave docs (`W0-pilot-selection.md` … `W6-selection.md`);
   `grep -n "CU-<id>" *.md` for each of the 17 unit prefixes → located every
   per-row note; established CU-158 appears only in W2 and the 8 pilot rows
   appear nowhere.
3. `units.jsonl`: extracted wave/completeness/license/on_chain/source_sha256
   for all 17 (all complete-source, permissive, on-chain, hashed; 8 rows
   W0-candidate, 2 W1, 7 W2).
4. `coverage.jsonl`: 127 distinct translated unit_ids; overlap with the 17 = ∅.
5. Corpus (READ ONLY): located all 9 spot-checked sources under
   `extracted-contracts/{GH-0018,GH-0004,GH-0068,GH-0127,GH-0067,GH-0095,GH-0105,GH-0064}`;
   `shasum -a 256` MATCH for all 9 against `units.jsonl`
   (971B/2,886B/1,623B/96B/298B/769B/108B/443B/8,621B); license files opened
   (MeshJS Apache-2.0; Anastasia-Labs MIT; OpShin MIT; cardano-templates
   license dir @ cbc86fc5).
6. Content reads: `atomic.ak` (password-mint toy), `always_true.py` (`pass`),
   `inspect_script_context.py` (`print(context.to_cbor())`),
   `stake-validator.ak` (withdraw-zero pattern), `wallet.ak` (schnorr.verify),
   `content_registry.ak` imports.
7. `find extracted-contracts -type d -name "vodka*"` → empty (CC-0091 ground).
8. Sizes: `vested_pay.ak` 82,160B; `CrowdFundingOnChain.hs` 2,438 newlines +
   no trailing newline = 2,439 lines; CC-0209 scripts dir = 9 validator JS
   files in a 20-file unit.
9. Redundancy cross-checks against wave pick tables (CU-033 in W2; CU-085 in
   W4; W2 IntersectMBO count = 7; crowdfunding picks CU-011/012/136/205;
   W2 "not picked (10)" itemization = exactly my 7 W2 rows + 3 later-picked).
10. Plan §4/§4.5/Stage 3 read (scope gates, wave ladder, T-25/T-27/T-28
    disposition law).

## What I did NOT check

- The substrate claim that REWARDING purpose is wired (would require `src/`
  review) — taken from the disposition note + CLAUDE.md; flagged as such.
- The other 96 disposition rows outside my class (113 total records).
- Frozen corpus bundle digests (plan §5) — out of scope for this class.
- Exhaustive re-derivation of every W4/W5/W6 "every remaining Wn-tagged row
  picked" claim against all 158 tags (only my 17 rows' tags were checked;
  none is W4/W5/W6-tagged, so those claims don't interact with this class).
- CC-0049's full NIZK implementation beyond `schnorr.verify` presence.
- License text of cardano-templates beyond directory existence.

## Findings for the controller (outside verdicts)

1. **CC-0158 evidence_path correction** (registry edit, controller-owned):
   cite `waves/W2-selection.md:162-165` only.
2. **W4/W5/W6 lack "excluded notables" sections** — W1–W3's itemization
   practice is what made this class auditable; its disappearance is a
   documentation regression (bit CC-0156's and CC-0158's W4 candidacy).
3. **CC-0083 ESCALATE** — queue for translation or record a real exclusion
   ground; also reconcile W1-selection.md:146-148's "none remain
   unconsidered" claim with the row's "Natural wave W1" note.
