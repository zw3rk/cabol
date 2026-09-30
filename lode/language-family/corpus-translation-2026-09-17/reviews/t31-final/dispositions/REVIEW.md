# T-31 final senior review — disposition-honesty closure audit

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md). Reviewer is not the author of any disposition record, dossier, or
  ledger audited here.
- **Date:** 2026-09-30. **Campaign base commit:**
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; review run at final HEAD on
  `integration/corpus-idiomatic-translation-20260917`.
- **Task:** T-31 leg `dispositions` — audit the adjudicated registry
  `corpus-idiomatic/cardano-2026-08-29/dispositions.jsonl` (113 records) against
  the seven T-27 dossiers (`reviews/dispositions-t27/<slug>/REVIEW.md`), the plan's
  Stage 3 law (`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:412-422`,
  §4 gates at :134-161), the wave documents (`waves/`), and the pinned corpus
  (read-only; no corpus code executed).
- **Verdict: ACCEPT** (findings below are minor, none verdict-changing; no
  fabricated or dishonest evidence found in the registry).

## What was audited and how

Four checks, per the ask. All commands were run 2026-09-30 from the repo root;
the corpus root
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`
was accessed read-only only. No campaign ledger was written; the only writes of
this review are this file and its SHA256SUMS.

### Check 1 — every `t27_verdict` vs its T-27 dossier (full-population, not just spot-checks)

Method: programmatic extraction of every verdict-table row from all seven
dossiers (regex over `| CC-#### | … | verdict |` table lines; the license and
user-promoted tables put the id in column 2, handled), joined 1:1 against the
registry's `t27_verdict` field.

- **113 dossier verdict rows extracted; 113 registry rows; join is bijective**
  (no registry row lacks a dossier verdict; no dossier row is absent from the
  registry). Per-dossier audited counts: fragment-only 55, wave-selection-pass
  17, license 13, user-promoted-untranslated 11, duplicate 9, off-chain-only 5,
  capability-gap 3 — 55+17+13+11+9+5+3 = 113.
- **Zero verdict mismatches.** The single non-plain verdict,
  CC-0158 `UPHOLD (evidence corrected)`, faithfully encodes the wave-pass
  dossier's "UPHOLD with recorded defect (evidence-path overclaim)"
  (`reviews/dispositions-t27/wave-selection-pass/REVIEW.md:12-13,158-171`), and
  the directed correction was actually applied: the registry's `evidence_path`
  for CC-0158 now cites `waves/W2-selection.md (per-row pass note; T-27
  corrected the six-doc overclaim)` — verified by direct field read.
- The four special rows were compared in full (full registry record + full
  dossier section read):
  - **CC-0133 RECLASSIFY** — license dossier verdict table line
    `reviews/dispositions-t27/license/REVIEW.md:40` and its dedicated section
    :141-168 direct RECLASSIFY → `user-promoted-untranslated`; registry records
    `RECLASSIFY` with that class. Match.
  - **CC-0083 ESCALATE** — wave-pass dossier :52, :180-215 (unique
    stake-validator row, no documented ground, W1 contradiction, "fall-through,
    not selection", queue for translation or record a real ground); registry
    records `ESCALATE` with that content in `deciding_rule`. Match.
  - **CC-0165 ESCALATE** — fragment-only dossier :54, :89-115 (completeness
    claim FALSE, should be translation-queued "like CC-0161/CC-0163" — both of
    which are `user-promoted-untranslated`); registry records `ESCALATE`, class
    moved to `user-promoted-untranslated`. Match.
  - **CC-0181 ESCALATE** — fragment-only dossier :55, :117-139 (completeness
    claim true only for the 227-file selected inventory; complete
    StructuredProducts.hs in the pinned repo; honest treatment was selection +
    translation or explicit deferral); registry records `ESCALATE` with that
    content in `deciding_rule`. Match.
- The ask's "10 random others" spot-check was subsumed by the full-population
  check; additionally 10 rows (CC-0003, CC-0034, CC-0065, CC-0066, CC-0121,
  CC-0155, CC-0178, CC-0200, CC-0221, CC-0058; seed 31 sample) were eyeballed
  pair-by-pair (registry verdict/class vs dossier row) — all match.

**Check 1: PASS.**

### Check 2 — the controller's adjudications: supported, no overreach, one minor underreach

Exactly **3 class moves** exist between the dossier-time classes and the current
registry, all three matching dossier directions; no `t27_verdict` field was
altered (Check 1):

1. **CC-0133 license → user-promoted-untranslated** — exactly the license
   dossier's RECLASSIFY direction. The dossier's four decisive facts all
   reproduce: PROMOTED tail byte-identical to CC-0062's; only PROMOTED row left
   in the license class; 0 coverage rows for CU-133; contradicts the license
   class's own "no user promotion" description. The directed note un-truncation
   was applied (STATUS.md:329-331 claim verified: max note length is now 980
   chars, no note ends mid-word; CC-0133's note ends with the full
   "re-dispositioned 2026-09-22 per review F-1" tail).
2. **CC-0165 fragment-only → user-promoted-untranslated** — the fragment
   dossier's ESCALATE said the row "should have been translation-queued like
   CC-0161/CC-0163", which are precisely `user-promoted-untranslated` rows. The
   controller's `deciding_rule` facts were independently re-verified on the
   corpus this session: `README.md:15` maps "SundaeSwap NFT → ./src/Settings
   (Minting)"; `src/Settings/Contracts/Settings.hs` = 422 lines with
   `psettingsMintValidator` at :382; `SettingsPlinth.hs` = 341 lines. All
   reproduce exactly. No overreach (the dossier's "CF-0014077..CF-0014097"
   shorthand is the dossier's own).
3. **CC-0181 fragment-only → wave-selection-pass** — the fragment dossier's
   ESCALATE found the completeness gate does not genuinely fail (complete
   StructuredProducts.hs, 175 lines / 5,034 B — re-verified on disk this
   session, with `licenses/marlowe-lang/marlowe-cardano/99f432d8ef9d/` holding
   COPYING/LICENSE/NOTICE) and that the row was simply never wave-picked; the
   class whose definition is "all §4.3 gates passed but no wave picked the row"
   is the accurate home. Keeping it in `fragment-only` would have contradicted
   the dossier; the move is the dossier's finding, not controller invention.
   Provenance is preserved: the registry's `evidence_path` names the
   fragment-only dossier, and STATUS.md:337-340 records the move.
4. **CC-0083 kept in wave-selection-pass + T-28 note** — faithful to the
   dossier's ESCALATE. Re-verified this session: `stake-validator.ak` = 2,886 B,
   sha256 `964a8ce3a73e457f…` matches `units.jsonl` CU-083 `source_sha256`
   (completeness complete-source, MIT); CU-083 is the only
   "Stake validator / withdrawal" category unit in `units.jsonl` (grep; the
   other stake-ish hits are CU-114 "Randomness oracle / proof-of-stake chain"
   and CU-115 "Wrapped ADA / stake decentralization" — not stake validators);
   CU-083 has 0 coverage rows; `waves/W1-selection.md:146-148` carries the
   "none remain unconsidered" claim as the dossier quoted.

**Underreach found (minor):** the license dossier directed *two* note-quality
repairs (`reviews/dispositions-t27/license/REVIEW.md:248-250`): the CC-0133
truncation (applied) **and CC-0082's omission of the in-repo Apache-2.0
`plutus-tx/LICENSE.md`** (not applied). CC-0082's registry note still says
"only aiken/aiken.toml self-declares Apache-2.0", while
`repositories/WingRiders/parsing-education/017b4c25a9dd/plutus-tx/LICENSE.md`
is a full Apache License 2.0 text (head read this session). The T-27 dossier
records the caveat (:101-114) and judged the outcome (defer pending user)
honest, so this is a note-accuracy residual, not concealment — but a user
ruling on CC-0082 who reads only the registry note would be misinformed about
the license situation.

**Check 2: PASS with one minor underreach finding (CC-0082 note).**

### Check 3 — the 15 T-28 open-obligation rows: accurate and complete

The T-28 record is `corpus-idiomatic/cardano-2026-08-29/STATUS.md:348-351`:
"13 user-promoted-untranslated (CC-0062, 0081, 114, 115, 128, 133, 160, 161,
163, 165, 226, 235, 236) + 2 escalated fall-throughs (CC-0083, CC-0181)". This
set matches the registry exactly: the 13 = the 11 rows the user-promoted
dossier audited + CC-0133 (RECLASSIFY) + CC-0165 (ESCALATE), verified
programmatically against the current `blocker_class` census; plus CC-0083 and
CC-0181.

Nothing a reasonable reading of the dossiers queues is missing:

- Every ESCALATE/RECLASSIFY outcome is in the set (all four).
- **CC-0237** (PROMOTED tail but `fragment-only`) is correctly *not* queued: the
  fragment dossier's PROMOTION-tail verification (:143-148) found the
  completeness blocker genuinely survives promotion (pinned pluthon tree has no
  example contract — corroborated by that dossier's tree find); there is nothing
  to translate, and the row remains visible in the registry with the PROMOTED
  tail noted in its `evidence_path`.
- **CC-0214**, which the duplicate dossier's side-observation
  (`reviews/dispositions-t27/duplicate/REVIEW.md:170-175`) claimed had "no
  coverage.jsonl artifacts", is in fact **translated**: coverage.jsonl holds
  `CU-214-reward-governance-votes` × 5 artifacts (the dossier's unit-id string
  "CU-214-reward-gov-votes" was wrong). No missing row. The registry accounting
  closes exactly: 113 disposition records + 127 translated units = 240 catalogue
  rows, and a programmatic join confirmed **zero** catalogue rows are neither in
  dispositions nor covered.
- The 12 license rows pending a user ruling (CC-0044/0045/0059/0082/0118
  explicit + CC-0043/0046/0057/0058/0127/0129/0134 implicit, per the license
  dossier :180-192) are a different kind of user decision (license rulings, not
  translation obligations); they remain surfaced through their registry
  dispositions (`…pending-user`) and STATUS.md's User-held section. Not missing
  from the obligation set; see staleness nit below.
- The wave-pass dossier's controller-facing findings (W4/W5/W6 lack
  excluded-notables sections; W1 "none remain unconsidered" reconciliation) are
  documentation obligations, recorded at STATUS.md:345-347; the W1 item is
  subsumed by CC-0083's escalation record.

**Check 3: PASS.** Side findings: (a) the STATUS.md User-held bullet
"License rulings that would flip ~16 deferred rows … incl. CC-0061/0062,
CC-0114-17, CC-0133, CC-0160-67, CC-0208, CC-0213, CC-0226/0227, CC-0235-37"
is a stale pre-promotion snapshot — CC-0061, CC-0116, CC-0117, CC-0208,
CC-0213, CC-0227 are translated (verified in coverage.jsonl) and several others
are now in the 15-row set; (b) the T-25 census bullet at STATUS.md:309-316 still
states the pre-adjudication census (55/17/13/11…), superseded two paragraphs
later by the adjudication record — internally documented, but a reader must
reconcile the two.

### Check 4 — 12 further records re-verified against the corpus (own commands)

Sample spanning all 7 classes (chosen before checking; commands run read-only
against the pinned corpus):

| Row | Class | My verification | Result |
|---|---|---|---|
| CC-0036 | fragment-only | `find` over `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/token-transfer/` → only `onchain/aiken` + `offchain/{meshjs,pycardano,ccl-java,evolutionsdk}`; no `fullstack/scalus` | ✓ |
| CC-0073 | fragment-only | `contract-source-map.jsonl` row → `source_status: web-source-lead`, `source_repositories: []`; `ls -A tutorials/web/` → empty | ✓ |
| CC-0126 | fragment-only | contract-files join → 2 files, identical sha256 `ba7f926e…`, both 4,344 B on disk (`.plutus` compiled artifacts) | ✓ |
| CC-0184 | fragment-only | corpus-wide `find -path '*Actus*' -name '*.hs'` → only Marlowe.hs / Instance.hs / Examples.hs; no `Actus.Core/Model/Domain` | ✓ |
| CC-0199 | fragment-only | `find repositories/HeliosLang -name '*.hl'` → none; `README.md:9` = "## Example: time-lock" (inline snippet only) | ✓ |
| CC-0043 | license | `licenses/SundaeSwap-finance/sundae-contracts/` empty; repo-wide license-ish find over pinned `be33466b7dbe` → 0 | ✓ |
| CC-0044 | license | `head -3 licenses/minswap/minswap-dex-v2/c3293ad43579/LICENSE.md` → "GNU GENERAL PUBLIC LICENSE, Version 3" | ✓ |
| CC-0009 | duplicate | `shasum -a 256 …/constant-product-amm/fullstack/scalus/AmmValidator.scala` → `9ba46ada5205af7ad6c2…` (= CC-0010's recorded sha); `find -type d` → no Aiken slot under constant-product-amm | ✓ |
| CC-0215 | duplicate | `pins.lock.json` repositories GH-0043 (pebble) / GH-0044 (plu-ts): identical `commit_sha 9f1ee2edb7d8…` **and** identical `archive_sha256 cc2d6ea37b43…`; `deduplication.jsonl` → 229 GH-0044 rows | ✓ |
| CC-0216 | off-chain-only | snapshot `5a40defa6b04` exists; grep `mkValidator\|mintingPolicy\|SpendingPurpose\|validatorHash\|ScriptContext` over src+tests → 0 files | ✓ |
| CC-0098 | wave-selection-pass | `always_true.py` read in full — validator body is literally `pass` | ✓ |
| CC-0100 | capability gap | `bitwise.py:20-23` uses `bytes_big_from_unsigned_int` + `xor_byte_string`; `grep -i bitwise` over all five `sections/*.md` style guides → 0 hits | ✓ |

All 12 blocker classes reproduce against the corpus. (CC-0100's note says
"bitwise AND/OR" while the source computes XOR — the known imprecision the
capability-gap dossier already recorded at :45-51; class unaffected.)

**Check 4: PASS (12/12).**

## Findings (all minor; none verdict-changing)

1. **CC-0082 note repair not applied (underreach).** License dossier directed
   the note record the in-repo Apache-2.0 `plutus-tx/LICENSE.md`; registry note
   still claims "only aiken/aiken.toml self-declares Apache-2.0". Fact verified
   this session (license file head = Apache License 2.0). The T-27 dossier
   preserves the caveat, so the closure trail is not silent, but the
   user-facing registry note is inaccurate on a row awaiting a user license
   ruling.
2. **CC-0181 `deciding_rule` range imprecision.** "siblings CU-169..183
   translated" — the translated Marlowe siblings are exactly CU-169/170/171/
   172/174/175/176/182/183 (9 units, coverage.jsonl); CU-173/177/178/179/180
   are duplicate-excluded and CU-181 is the row itself. The dossier's precise
   list was available; the range shorthand mildly overstates.
3. **Duplicate dossier's CC-0214 observation is false** ("no coverage.jsonl
   artifacts"; actual unit id `CU-214-reward-governance-votes` has 5 artifacts).
   No registry impact — CC-0214 is correctly translated and correctly absent
   from dispositions — but a prior-review inaccuracy worth recording since prior
   verdicts are context, not credit.
4. **Cross-ledger staleness at closure.** `catalogue-map.jsonl` still carries
   `disposition: selected` + `completeness: fragment` for CC-0165 (now
   user-promoted-untranslated per the refuted completeness claim) and CC-0237;
   CC-0181's catalogue completeness still reads `fragment`. dispositions.jsonl
   is the corrected disposition registry and STATUS.md records the adjudication,
   so nothing is hidden, but the ledgers disagree at closure.
5. **STATUS.md staleness nits.** The T-25 census bullet (:309-316) states the
   pre-adjudication class census; the User-held license bullet (:436-437) lists
   rows since translated (CC-0061/0116/0117/0208/0213/0227) or since moved into
   the 15-row set. Both are superseded by adjacent, dated records; a cold reader
   must reconcile.
6. **Ask-framing note.** The task brief described CC-0181 as "escalated and kept
   in its classes"; in fact the adjudication *moved* it fragment-only →
   wave-selection-pass (dossier-supported — see Check 2.3). Recorded here so the
   closure record states the move plainly.

## What I did NOT check

- Parse-reproduction of the 635 artifacts (T-30's leg; the ask told me to treat
  the T-30 matrix as done and report any fresh mismatch — none arose in my
  scope, and I ran no parse commands).
- The 2026-09-22/23 user promotion directive at its source (no access to the
  original session); corroborated only via W1-selection.md:26-28, the per-row
  PROMOTED tails, and the ask's own statement — same limit the user-promoted
  dossier recorded.
- Full GPL/AGPL license texts (headers only), and the fragment-only rows beyond
  my 5-sample deep checks rely on that dossier's own corpus evidence plus my
  manifest-level re-verification.
- Whether W4/W5/W6 "excluded notables" sections should be retro-authored
  (process/documentation question surfaced by the wave-pass dossier; not a
  registry-honesty question).
- No dune/make was run (per instructions); git used read-only; corpus never
  executed; no writes outside this dossier directory.

## Verdict

**ACCEPT.** The adjudicated registry is a faithful application of the T-27
senior review: every one of the 113 `t27_verdict` values matches its dossier
(full-population check), the four adjudications are supported by dossier
evidence with no overreach (exactly the 3 directed/supported class moves; no
verdict edits), the 15-row T-28 open-obligation set is accurate and omits
nothing the dossiers queue for user decision, and a fresh 12-record
cross-class sample re-verified against the pinned corpus reproduced every
blocker class. The residual findings are note-accuracy and staleness items
(above), none of which fabricate evidence or hide an obligation.

— GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), 2026-09-30.
