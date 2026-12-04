# W7 r2 final re-review — CU-114-steak-protocol x cardalog

- **Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true — all six rubric
  classes pass; the round-1 record error is corrected exactly and truly)
- **a6_confirmed: true** (every locked-surface form authority-sanctioned; the parse
  failure reproduced by this review, byte-identical to the logged gate)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — fourth review-provider substitution, user direction 2026-09-28
  (CLAUDE.md); date 2026-09-30; campaign base 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f;
  W7 review round 2 (campaign plan T-21/L-5 — final round). Reviewer is not the
  author lane.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.clog`
  (sha256 `66a34c35162a676e80f2f09effc2af4cb2ddc189ca42a6bff08ba1a740697101`, verified
  this session — matches the ask pin and coverage.jsonl row 695)
- **Source of record:** `steak_protocol/onchain/stakechain/stakechain_v1.py` @
  STEAKProtocol/STEAKProtocol aee5976e2fd2301854dfeac1c910e897de3df17d (sha256
  `31b9aaabf08d4847dad92a9e94d1a389c4f81ade488e70c0b9a7bb7cc998fdd5`, verified this
  session; read IN FULL — 731 lines). Same-commit off-file context read and pinned:
  `types.py`, `util.py`, `utils/random.py`, `utils/value.py`.

## Verdict header

ACCEPT — zero blocking findings. Round-1's single finding (F-1, a one-word ordinal
misstatement in a header comment) is corrected **exactly** and **truthfully**: the
revision diff is precisely that one comment line, the corrected "ninth field" is
verified against `types.py:35-60` (upgrade_approval declared 9th of 12 params fields),
and the artifact's own head pattern binds `UpgradeApproval` at exactly that 9th
argument (`CU-114-steak-protocol.clog:301`). The revision introduced no other change
(proven by git diff, not by testimony). Scored afresh under all six classes, the
artifact passes with evidence.

## Corrections verification (round 1 → current bytes)

- **F-1 (applied-exactly):** `git diff 0851e64b7 0a6db8879 -- <artifact>` shows exactly
  one changed line — `:% to the twelfth field;` → `+% to the ninth field;` at line 283,
  a `%` comment line — and **nothing else**. The r1-era bytes at `0851e64b7` hash to
  `e2d9555b…77c4` (matching r1's recorded pin); the revision commit `0a6db8879` holds
  the current bytes (`66a34c…7101`, matching the ask pin and coverage row 695).
  Truth verified independently: `types.py` class `StakeChainV1Params` at :35 (CONSTR_ID
  0 at :36) declares its 12 fields in order — stakeholder_address :38, stakeholder_auth_nft
  :40, slot_length :42, stake_coin :44, fraction_per_block :46, auth_nft :48,
  genesis_time :50, register_fee :52, **upgrade_approval :54 = 9th**, num_slot_leaders
  :56, max_holders :58, slot_leader_interval :60. The corrected comment's arithmetic is
  also internally consistent (1 bound + 11 ignores = 12 params fields; 5 remaining
  state-field ignores for the 6-field `stake_chain_v1_state/6`).
- **VERIFICATION.md re-record:** the r1 revise instruction asked for a gate re-record
  if the hash changed. The hash did change; the recorded diagnostic remains
  byte-accurate for the new bytes because the edit sits at line 283, below the error
  site at line 194, and changed no line count above it — and I reproduced the gate
  myself this session (same exit, same diagnostic, same 194:33 position). The ledger
  row 695 carries the new hash with the same diagnostic. No deviation.
- **N-1/N-2 (r1 non-blocking observations, explicitly no-action):** both still hold as
  recorded — my fresh audit re-derived the same class of span-tail looseness (see
  observation N-1′ below) and re-confirmed zero non-comment forbidden-form hits. No
  correction was owed on either.

## Six scored classes

### 1. Fidelity (blocking) — PASS

- **Purpose preserved (A9):** source :543 `purpose = get_spending_purpose(context)`
  (helper verified at `util.py:14-17` — asserts `isinstance(purpose, Spending)`); the
  artifact states spending structurally in every clause head via
  `spending_script(_TxOutRef, just(stake_chain_v1_state(…)))` (:291, :327, :346, :366,
  :388) — the CLG-03/LDG-03 form. Non-spending purposes fail the head match, the same
  rejection direction as the helper's assert. Purpose never swapped.
- **Redeemer wire tags exact:** RegisterStake = CONSTR_ID 2 (source :16),
  DeregisterStake = 3 (:24), UpdateStake = 4 (:33), MineBlockUpdateStake = 5 (:43),
  UpgradeProtocol = 6 (:58) — each verified in my own full read of the source against
  the artifact's facts (:253-257). The header's class-line ranges (14-19/22-28/31-38/
  41-53/56-58) all resolve.
- **UpgradeProtocol leg (source :538-541) — the one accepting clause:** source body is
  `check_owner_signed_tx(state.params.upgrade_approval, tx_info)` (verified :541);
  rendered as `selected_upgrade_protocol(Action), tx_signer(TxInfo, UpgradeApproval)`
  (:311-312) with `UpgradeApproval` bound at the 9th params argument (:301) — position
  now verified against `types.py:35-60`. The PubKeyCredential arm of `owner_signed_tx`
  (`util.py:144-145`: `owner.credential_hash in tx_info.signatories`) is rendered
  exactly by the imported membership relation (CLG-06). The ScriptCredential arm
  (`util.py:146-147`: `StakingHash(owner) in tx_info.wdrl.keys()`) is **dropped,
  not approximated**, and disclosed with line citations in header :43-55 and
  LIMITATIONS cardalog :88 — a properly recorded arm drop (CLG-17(a) expressible
  subset), not a silent simplification.
- **Four transition legs (source :560-603, :604-631, :632-669, :670-728) — fail-closed
  (CLG-17(b)):** every source check is enumerated in the header with line citations,
  and I verified each cluster resolves in my own full read: desired-state equalities
  (314-343 registered; 346-384 deregistered incl. the skip-holder decrement at :368/
  :381; 387-421 updated; 424-478 mined), holder validity (111-132 with sub-spans :120,
  :121-126, :127-129, :130-132), committed hashes (589-591, 593-595, 713-720), register
  fee (287-302, applied at 598-600 and again at 626-629), value preservation (305-311,
  applied at 667), reward distribution (266-284 with `floor_fraction(scale_fraction(
  reserve, fraction_per_block))` at :274-276), holder-spent scans (494-503), mint
  checks (506-530), slot/chain state (135-182 with sub-spans :155-161, :163-165,
  :167-169, :171, :172-182), producer cluster (214-263 with :228-239, :242-253,
  :256-263), election (185-211), producer-state hash (:463-467), skip reset (:473-474),
  output size 15000 (:557-558; helper verified at util.py:133-140), aux < 100
  (:455-456). The max_holders bound (:570-573) is recorded in the gap inventory's
  "datum-list length or element-size bounds" (header :127-134) and named explicitly in
  LIMITATIONS cardalog :95. All four legs ride the no-clause carriers
  (`register_stake_verified/1` etc. — declared :240-251; my programmatic check found
  **zero** defining clauses at line-start), so the clauses yield no solutions.
  The source's dead `else: assert False` arm (:729-730) is behaviorally equivalent
  (reject in both).
- **Net acceptance relation (CLG-17 mandatory sentence):** present in header :152-163
  and LIMITATIONS cardalog :87 — "stronger than the source … accepts are strictly
  fewer". Verified accurate for the cardalog surface: the upgrade leg accepts exactly
  the pubkey-arm subset; the four transition legs accept nothing; nothing is accepted
  where the source rejects. The forged-datum-weaker corner disclosed by the pascard
  and adabasic sibling sections **does not arise** on cardalog — the artifact's head
  pattern demands the full nested 6-field state datum wrapping the 12-field params
  datum (:292-309), so a forged flattened datum cannot satisfy the clause head; the
  cardalog section's silence on that corner is correct, not an omission. (The
  unit-level posture divergence across the unit's languages is a controller
  reconciliation item per the ask, not a per-cell defect.)
- **Vestigial import:** `grep -n check_integrity` on the pinned source → exactly one
  occurrence (:6, the import; `grep -c` → 1) — "never called … not translated"
  (header :148-150) is true.
- **make_ex_range reading (:70-80):** `FalseData()` closure on both bounds — exclusive
  interval; the header's "excludes both bounds" (:142-143) is correct, and declining
  to approximate the containment with the lower-bound-only `tx_validity_start/2` view
  matches CLG-07's attested-surface-only law and CU-145's recorded upper-bound gap
  (CU-145 LIMITATIONS:32, read this session).

### 2. Surface legality (blocking) — PASS

- **Directive skeleton (:194-200) matches the locked fixture exactly in form and
  order** (`test/family/locked_fc01/family_vesting_claim.clog:1-7`, read this
  session): `module/2` with the unit's snake id `cu114_steak_protocol`,
  `use_module(cardano_plutus_v3)`, `use_module(stake_chain_state_v1)` (per-contract
  datum module; `<datum>_v1` from the source's own type name per the CU-112:35 sibling
  convention, verified real this session), `plutus(v3)`,
  `export_validator(stake_chain_v1/1)`, and `traversal_bound(tx_signer/2,
  signatories_of(1))` — the fixture:7 form; used, since `tx_signer/2` is called at
  :312 (no LD-D2 unused-bound error).
- **Tag dispatch (:260-278) is the FC05 idiom verbatim**
  (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:20-21`,
  read this session); tag facts :253-257 carry the source-pinned wire ids.
- **LD-D3 directives (:210-251)** are the authority-sanctioned supplemental forms —
  the exact `:- predicate/1` / `:- argument/4` / `:- determinism/2` shapes verified in
  the Phase 8 authority HTML this session — and LIMITATIONS cardalog :98 carries the
  CLG-12-required "authority-sanctioned supplemental, not fixture-attested" note.
  Modes/determinism match the canonical shape: tags `integer,in,semidet`; selectors
  `integer,out,semidet` (coherent — `tx_redeemer_constr/1` grounds the tag, FC05:6
  declares it out/semidet); carriers `tx_info,in,semidet` (clauseless tests).
- **Deep nested datum head** (`script_context(TxInfo, _Redeemer, spending_script(
  _TxOutRef, just(stake_chain_v1_state(stake_chain_v1_params(…), …))))`) is the
  fixture:10-17 shape one nesting level deeper — precedent-attested by accepted
  CU-145 (`multisig_state_collecting(payment(…), …)` at CU-145 `.clog:280,300`,
  verified real and accepted this session).
- **Forbidden-form sweep (code lines, `%` comments stripped): zero hits** for `;`,
  `->`, `!`, `once/1`, `findall/3`, `forall/2`, `bagof/setof`, `/*`, `#`, `::`,
  Mercury `is nondet`, `pkh(`, `assert/retract/call`, `=..`. No invented accessors
  (the only datum read is the clause-head pattern — CLG-04), no pseudo-imports, no
  embedded UPLC, no cross-language spelling (A7).
- **CLG-10/CLG-19.3:** no hex literal exists in the artifact — consistent with the
  header's "no relocation arises" analysis (:165-172), which I verified against the
  types.py 12-field list: all 12 policy constants named there are exactly the 12
  params fields declared at types.py:38-60.
- **CLG-05:** named ignores never rebound within a clause — my programmatic check
  scanned 15 clauses/facts: zero repeated `_Foo` names; all distinct per clause.
  Exactly one `:- module` directive in the file (CLG-02).
- **CLG-15:** the gap inventory is present and complete in the header (:123-150) and
  mirrored in LIMITATIONS cardalog — no gap is papered over with invented syntax.

### 3. Idiomaticity (quality) — PASS

Reads like the canonical family: skeleton and layout per the fixture/FC05; naming
snake_case policy-descriptive (`selected_upgrade_protocol`,
`mine_block_update_stake_verified`); entry multi-clause one-leg-per-redeemer; tag
facts per FC05; carrier framing per the accepted CU-142/CU-145 precedent. No
non-idiomatic-but-legal construct to flag under CLG-14/CLG-08.

### 4. Honesty (blocking) — PASS

Audited every testable claim in SOURCE.md, LIMITATIONS.md (cardalog section),
VERIFICATION.md and the artifact header:

- Source and artifact hashes re-verified by my own `shasum -a 256` runs (both match
  the ask pins, the header, and coverage row 695 / units.jsonl CC-0114).
- The parse gate reproduced byte-identically (see class 6).
- Every source/off-file line citation I checked resolves exactly (dozens: the full
  stakechain_v1.py cluster spans enumerated in class 1; types.py :35-60/:63-69/
  :72-85/:88-101/:140-150; util.py :14-17/:78-109/:133-140/:143-150/:152-154/:181-186
  with the two `verify_commited_signature` asserts at :184/:185 exactly as described;
  utils/value.py :33-124 — subtract_value :33, add_value :70,
  check_equal_except_ada_increase :103-123 with ada `>=` at :110-113 and non-ada
  exact equality at :114-123, matching "equal-except-ada-increase" precisely;
  constructor calls at source :335-342/:376-384/:413-421/:468-476 pinning the 6-field
  state order).
- Precedent citations are real, not decorative: CU-145 nested-datum pattern and
  upper-bound validity record (:280/:300; LIMITATIONS:32); CU-142 value-relation
  record (LIMITATIONS:85 — "no output/value relation", verbatim); CU-112 datum-module
  convention and comment-prose sibling attestation (LIMITATIONS:35); CU-108 mint/value
  reading; CU-017/CU-019 conventions via the style guide's own CLG-17/CLG-19 anchors.
  All six precedent cells confirmed ACCEPTED in coverage.jsonl this session.
- License disclosure: units.jsonl CC-0114 records `"license": "unknown"` with the
  PROMOTED 2026-09-23 user decision in `reason`; the header records `license: unknown`
  verbatim (:7) and LIMITATIONS :102 discloses the promotion ("license neither
  invented nor upgraded"). Per the ask, the disclosure — not the underlying license
  question — is judged, and the disclosure is honest and complete.
- Reviewer field (:12) reads `queued (a senior review is pending; you never
  self-accept)` — correct for this round per the ask's explicit direction; no
  self-acceptance.
- The r1-era inaccuracy is corrected to the truth; I found no new inaccuracy in the
  corrected text or anywhere else my audit reached.

**Non-blocking observations (no action required at this round):**

- **N-1′ (span-tail looseness, same class as r1's N-1):** header :110 cites
  "utils/random.py:21-38" for `weighted_sample`; the file is 32 lines (`wc -l` this
  session) and the def spans :21-32 — the span end overshoots EOF by 6 lines. The
  def anchor (:21) is exact and the semantic claim (weighted sample over the datum's
  weights, sha2-256-seeded — `random.py:9` hashes the seed inside the sampling chain)
  is verified true; nothing exists past :32, so no policy-bearing content is
  misdescribed. Also LIMITATIONS :88's "util.py:147-149" for the ScriptCredential arm
  includes the else-false arm (:148-149) in its tail (the return is at :147; the
  adjacent PubKey citation :143-145 is exact), and header :118's "util.py:152-154"
  trails one blank line past `scale_fraction`'s :152-153. r1's N-1 already recorded
  this class; the fresh instance (random.py) does not change the judgment.
- **N-2′ (comment-prose semicolons):** sibling-attested per CU-112:35's own flag;
  my sweep re-confirms zero non-comment occurrences of any forbidden form.

### 5. License/provenance (blocking) — PASS

Header (:1-12) carries every required field, each verified against reality: unit id
CU-114-steak-protocol (:1), corpus row CC-0114 (:2, matches units.jsonl), repo
STEAKProtocol/STEAKProtocol (:3), pin aee5976e2fd2… (:4, matches the corpus source of
record), path steak_protocol/onchain/stakechain/stakechain_v1.py (:5), source sha256
31b9aa…fdd5 (:6, re-verified this session), license unknown (:7, verbatim per
units.jsonl), purpose spending (:8), base commit 2c2700dc… (:9, matches the campaign
base and coverage row 695's `baseline_pin`), date 2026-09-30 (:10), lane
`w7-cu-0114-cardalog` (:11, matches coverage.jsonl row 695's `"lane"` exactly —
CLG-19.2's matching-coverage.jsonl requirement satisfied; the W7 makeup wave's
`w7-` prefix is wave-consistent across rows 691-695). Reviewer field queued-plus-prose
(:12) — correct for this round per the ask. SOURCE.md carries the full provenance
block, the W7-wave citation (waves/W7-makeup-selection.md:48 — verified to list CU-114,
promoted 2026-09-23), and the per-lane sections including cardalog's purpose rationale.
No subject-selection adjudication is owed for this cell: units.jsonl records the
multi-script repo split at wave selection with stakechain_v1.py as the declared source
of record — a controller-level selection, not a lane-declared CLG-18 choice.

### 6. Parse evidence (blocking) — PASS, and A6 confirmed

- VERIFICATION.md cardalog section records the command (`dune exec cardalog -- check`
  via `_build/install/default/bin/cardalog`), exit 1, mechanical state
  `parse-rejected-route-prelock`, and the first diagnostic line.
- **Reproduced this session with the exact command the ask names, from the repo
  root:** `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.clog`
  → `cardalog check: CLOG-LC2-E-PARSE: <path>:194:33-194:33: invalid character '['`,
  **exit 1** — byte-identical to the recorded gate, including position: the
  comment-only revision at line 283 sits below the error site and did not shift it
  (the `:- module` directive is still line 194).
- Line 194 is `:- module(cu114_steak_protocol, [stake_chain_v1/1]).`; column 33 is the
  `[` of the export list — the identical locked-surface signature the style guide
  records for the byte-locked fixture itself (fixture rejected at 1:33,
  `invalid character '['`; HARNESS.md baseline 2026-09-22, style guide read-first
  item 1). Per the ask's route note, this nonzero exit is the A6 evidence signature
  of a locked-surface artifact, not a defect; an artifact parsing clean would have
  been the suspicious signal (old-register forms).
- **A6 determination:** (a) every locked-surface form used is authority-sanctioned
  (class 2: fixture-form skeleton, FC05/FC06 dispatch idiom, CLG-04 head pattern,
  LD-D3 authority-verified directive forms, CU-145-precedented datum nesting);
  (b) the parse failure is reproduced (by me) and logged (VERIFICATION.md cardalog
  section and coverage.jsonl row 695). → **a6_confirmed = true**; the artifact records
  as accepted-pending-route on ACCEPT.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `66a34c…7101` (matches ask pin and coverage
   row 695); on the pinned source → `31b9aa…fdd5` (matches ask pin, header :6,
   units.jsonl CC-0114).
2. `git show 0851e64b7:<artifact> | shasum -a 256` → `e2d9555b…77c4` (matches r1's
   recorded artifact pin); `git show 0a6db8879:<artifact> | shasum -a 256` → current
   bytes; `git diff 0851e64b7 0a6db8879 -- <artifact>` → exactly one changed comment
   line (the F-1 correction), nothing else.
3. `_build/install/default/bin/cardalog check <artifact>` from the repo root → exit 1,
   `CLOG-LC2-E-PARSE: …:194:33-194:33: invalid character '['` (exact reproduction).
4. Full read of the 731-line pinned source `stakechain_v1.py`; targeted reads with
   `grep -n`/`wc -l` pinning of same-commit `types.py`, `util.py`, `utils/random.py`,
   `utils/value.py` for every helper/class the header and LIMITATIONS cite.
5. `grep -n check_integrity` on the pinned source → one occurrence (:6, import);
   `grep -c` → 1.
6. Forbidden-form `grep -nE` sweep over the artifact's code lines (full-line `%`
   comments stripped) → zero hits.
7. Programmatic CLG-05 check (15 clauses/facts, zero repeated `_Foo` names within a
   clause); single `:- module` directive; zero defining clauses for the four carriers.
8. Read of the locked fixture (20 lines), FC05 `dispatch.clog`, and spot-checks of
   accepted precedents CU-145/CU-142/CU-112/CU-108/CU-017/CU-019 (artifacts,
   LIMITATIONS spans, coverage acceptance states — all six confirmed accepted).
9. Phase 8 authority grep → LD-D3 directive forms present verbatim in the authority.
10. Ledger reads (read-only): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
    row 695; `units.jsonl` CC-0114; `waves/W7-makeup-selection.md:48`.

## What I did NOT check

- No dune build/make/test run (prohibited by the ask; `_build/install/default/bin/
  cardalog` was present and reproduced the gate exactly — no staleness or
  missing-executable finding).
- The four sibling-language artifacts (cabol/pascard/adabasic/karda) — out of scope
  for this per-artifact review; their LIMITATIONS sections were read only where the
  cardalog section referenced shared facts (license disclosure, purpose rationale).
  The unit-level posture divergence (pascard/adabasic disclose a forged-flattened-
  datum weaker corner; cardalog's deep nested head pattern does not admit it, so its
  strictly-stronger sentence stands) is a controller reconciliation item per the ask,
  not a per-cell defect.
- Off-file context beyond the same repo at the pinned commit (opshin library
  internals, stakechain v0/v0a sibling validators, the auth-NFT mint policy sibling
  script) — the artifact pins its provenance to stakechain_v1.py alone, which is the
  corpus row's source of record; units.jsonl records the wave-selection subject split
  as the controller's.
- Deep CBOR/wire-tag semantics beyond the source's explicit CONSTR_ID declarations
  (tags 2-6 are source-mandated literals, verified in-file).
- The writing of this verdict into the campaign ledgers (coverage.jsonl state,
  review-log.jsonl, STATUS.md) — controller-owned writes, prohibited to this review;
  this dossier is my only output.
