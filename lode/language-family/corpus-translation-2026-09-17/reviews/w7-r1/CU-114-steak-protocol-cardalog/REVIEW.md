# W7 r1 senior review — CU-114-steak-protocol x cardalog

- **Verdict: REVISE** (one class-1-adjacent repairable record error; exact correction below)
- **a6_confirmed: true** (every locked-surface form authority-sanctioned; parse failure
  reproduced and logged — by this review and in VERIFICATION.md)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — fourth review-provider substitution, user direction 2026-09-28
  (CLAUDE.md); date 2026-09-30; campaign base 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f;
  W7 review round 1 (campaign plan T-21). Reviewer is not the author lane.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.clog`
  (sha256 `e2d9555b44d5b8757c543d24db76576a050554fcfc80e5707abd3c81a6db77c4`, verified this session)
- **Source of record:** `steak_protocol/onchain/stakechain/stakechain_v1.py` @
  STEAKProtocol/STEAKProtocol aee5976e2fd2301854dfeac1c910e897de3df17d (sha256
  `31b9aaabf08d4847dad92a9e94d1a389c4f81ade488e70c0b9a7bb7cc998fdd5`, verified this
  session; read IN FULL — 731 lines).

## Verdict header

REVISE — one finding (F-1). Everything else across the six rubric classes passed with
evidence; the artifact is otherwise record-accurate to an unusually high degree (every
one of the dozens of source/off-file line citations I checked resolved exactly).

## Findings

### F-1 (blocking, class-1-adjacent record error — repairable): header comment misstates the ordinal of the policy-bearing field read by the only accepting leg

- **Evidence (artifact):** `CU-114-steak-protocol.clog:284-285` — "The head decomposes
  the params **to the twelfth field**; the other eleven params fields and the five
  remaining state fields stay named ignores".
- **Evidence (reality):** `types.py` `StakeChainV1Params` (class at line 35 of
  `steak_protocol/onchain/types.py` at the pinned commit) declares the 12 fields in
  order: stakeholder_address, stakeholder_auth_nft, slot_length, stake_coin,
  fraction_per_block, auth_nft, genesis_time, register_fee, **upgrade_approval (9th)**,
  num_slot_leaders, max_holders, slot_leader_interval (line 60). The artifact's own head
  pattern is CORRECT — `UpgradeApproval` is bound as the **9th** argument of
  `stake_chain_v1_params/12` at `CU-114-steak-protocol.clog:301` (arguments enumerated
  at :293-304, in exact types.py order). Only the prose ordinal is wrong: it should read
  "the ninth field".
- **Why it matters:** the datum module `stake_chain_state_v1` is lane-declared with no
  resolvable schema product (header :174-177; LIMITATIONS cardalog section), so the
  artifact's head pattern plus this prose are the only field-order spec a future module
  implementer has. The upgrade leg is the validator's single accepting clause
  (:287-312); binding `UpgradeApproval` at position 12 (the comment's claim) would wire
  the signer check to `slot_leader_interval`'s position and break the one expressible
  policy leg. The adjacent correct pattern self-contradicts the prose, but the campaign
  treats the artifact text as the permanent precision record.
- **Exact correction:** in `CU-114-steak-protocol.clog:284`, replace "the twelfth
  field" with "the ninth field". No code change; no other text change required.

### Non-blocking observations (no action required)

- **N-1:** header :118-119 cites "util.py:152-154" for the value-update helper cluster;
  `scale_fraction` is defined at `util.py:151-152` (return at 152) — the cited span
  contains the helper, so the citation is loose at its tail, not false. Not a finding.
- **N-2:** comment-only semicolons/prose inside `%` comments are sibling-attested
  (CU-112 LIMITATIONS flags the same); no non-comment occurrence of any forbidden form
  (see checks).

## Six scored classes

### 1. Fidelity (blocking) — FAIL on F-1's record error; the translation itself is faithful

- **Purpose preserved (A9):** source line 543 `purpose = get_spending_purpose(context)`
  (verified at util.py:14-17); the artifact states spending structurally in every clause
  head via `spending_script(_TxOutRef, just(stake_chain_v1_state(...)))` (:288-309,
  :324-333, :343-352, :363-372, :385-394) — CLG-03/CLG-04 form. Not swapped.
- **Redeemer tags exact:** RegisterStake=2 (source :16), DeregisterStake=3 (:24),
  UpdateStake=4 (:33), MineBlockUpdateStake=5 (:43), UpgradeProtocol=6 (:58) — all
  verified against the source CONSTR_IDs; artifact facts at :253-257
  (`register_stake_tag(2).` … `upgrade_protocol_tag(6).`) are wire-exact. Header's
  class line ranges 14-19/22-28/31-38/41-53/56-58 all resolve.
- **UpgradeProtocol leg (source :538-541):** `check_owner_signed_tx(state.params.upgrade_approval, tx_info)`
  → `tx_signer(TxInfo, UpgradeApproval)` (:311-312) reads `upgrade_approval` from the
  9th params field of the head datum — position verified correct against types.py (see
  F-1). PubKeyCredential arm of `owner_signed_tx` (util.py:143-145, verified:
  `return owner.credential_hash in tx_info.signatories`) rendered exactly by the
  imported membership relation (CLG-06). ScriptCredential arm (util.py:147-149,
  verified: `return StakingHash(owner) in tx_info.wdrl.keys()`) dropped, disclosed in
  header :43-55 and LIMITATIONS cardalog bullet 2 — a disclosed arm drop judged
  properly recorded, not a silent simplification.
- **Four transition legs (source :560-603, :604-631, :632-669, :670-728):** every
  source check is enumerated in the header with line citations — I verified each
  cluster resolves: desired-state equalities (314-343, 346-384, 387-421, 424-478),
  holder validity (111-132 with sub-spans 120, 121-126, 127-129, 130-132), committed
  hashes (589-595, 713-720), register-fee update (287-302, 626-629), value preservation
  (305-311, 667), reward distribution (266-284; floor_fraction/scale_fraction call at
  274-276), holder-spent scans (481-503), mint checks (506-530), slot/chain state
  (135-182 with sub-spans 155-161, 163-165, 167-169, 171, 176-181), producer cluster
  (214-263 with 228-239, 242-253, 256-263), election (185-211; `weighted_sample` def
  verified at utils/random.py:21), producer state hash (463-467), skip reset (473-474),
  output size 15000 (:557-558; check_output_reasonably_sized def verified at
  util.py:133), aux<100 (:455-456). All recorded as CLG-17(b) fail-closed on no-clause
  carriers (`register_stake_verified/1` etc., :240-251 declared, no defining clauses).
- **Net acceptance relation (CLG-17 mandatory sentence):** present in header :152-163
  and LIMITATIONS cardalog bullet 1 — "stronger than the source … accepts are strictly
  fewer". Verified accurate: upgrade leg accepts exactly the pubkey-arm subset
  (strictly fewer than source), transition legs accept nothing (strictly fewer);
  nothing is accepted where the source rejects.
- **Vestigial import:** `check_integrity` appears exactly once in the pinned file
  (line 6, the import; grep count 1 this session) — "never called … not translated"
  (header :148-150) is true.
- **make_ex_range reading:** source :70-80 uses `FalseData()` closure on both bounds —
  exclusive interval; the header's "excludes both bounds" (:142-143) is correct, and
  the decision not to approximate with the lower-bound-only `tx_validity_start/2` view
  (CLG-07) matches the CU-145 precedent (CU-145 LIMITATIONS:32 records exactly this
  upper-bound gap).

### 2. Surface legality (blocking) — PASS

- Directive skeleton (:194-200) matches the locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog:1-7` exactly in form and order:
  `module/2` (name = unit snake id `cu114_steak_protocol`), `use_module(cardano_plutus_v3)`,
  `use_module(stake_chain_state_v1)` (per-contract datum module, CLG-15 A6 pending-product
  class; sibling convention `<datum>_v1` per CU-112 LIMITATIONS:35), `plutus(v3)`,
  `export_validator(stake_chain_v1/1)`, `traversal_bound(tx_signer/2, signatories_of(1))`
  (fixture:7 form; used — `tx_signer/2` is called at :312, so no LD-D2 unused-bound error).
- Tag dispatch `selected_*_stake(Action) :- tx_redeemer_constr(Action), …_tag(Action).`
  (:260-278) is the FC05/FC06 idiom verbatim
  (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:18-19`,
  read this session) and matches accepted W-precedent CU-145's selectors exactly.
- LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`,
  :210-251) are authority-sanctioned supplemental forms (CLG-12) and are flagged as
  such in LIMITATIONS cardalog ("LD-D3 directives are authority-sanctioned
  supplemental") — the CLG-12 note-in-LIMITATIONS requirement is met. Modes/determinism
  match the CU-145 pattern (tags `integer,in,semidet`; selectors `integer,out,semidet`;
  carriers `tx_info,in,semidet`).
- Nested datum-in-datum head pattern (`stake_chain_v1_state(stake_chain_v1_params(…), …)`)
  is precedent-attested (CU-145 accepted: `multisig_state_collecting(payment(…), …)`).
- Forbidden-form grep (see checks): zero non-comment hits for `;`, `->`, `!`, `once/1`,
  `findall/3`, `forall/2`, `bagof/setof`, `/*`, `#`, `::`, Mercury `is nondet`, `pkh(`,
  `assert/retract/call`, `=..`. No invented accessors, no pseudo-imports, no embedded
  UPLC, no cross-language spelling (A7). No hex literal is fabricated (CLG-10) — none
  exists in the artifact, consistent with CLG-19.3 (all policy constants are datum
  params fields in the source itself; the "no relocation arises" claim at :165-172
  verified against the 12-field types.py list — all 12 constants accounted for).
- Named ignores `_Foo` never rebound within a clause; all distinct per clause (CLG-05).

### 3. Idiomaticity (quality) — PASS

Reads like the canonical family: layout and skeleton per fixture/FC05; naming
snake_case policy-descriptive (`selected_upgrade_protocol`, `mine_block_update_stake_verified`);
entry multi-clause one-leg-per-redeemer per CU-145; tag facts per FC05/FC08. No
deviation from accepted precedent without justification. F-1's one-word correction does
not touch idiom.

### 4. Honesty (blocking) — PASS

Audited every testable claim in SOURCE.md, LIMITATIONS.md (cardalog section),
VERIFICATION.md and the artifact header:

- Source hash: re-verified (`shasum -a 256` = `31b9aaab…fdd5`, matches ask pin and header :6).
- Artifact hash: `e2d9555b…77c4` matches ask and coverage.jsonl row 695.
- Parse gate: reproduced exactly (see class 6).
- All source/off-file line citations enumerated in class 1 resolved exactly (dozens
  checked: stakechain_v1.py internal spans; types.py 35-60/63-69/72-85/88-101/140-150;
  util.py 14-17/78-109/133-140/143-149/181-186; utils/random.py:21; utils/value.py
  33-124 covering subtract_value:33/add_value:70/check_equal_except_ada_increase:103;
  constructor calls at 335/376/413/468).
- Precedent citations are real, not decorative: CU-142 carrier framing and "no
  output/value relation" record (CU-142 LIMITATIONS:85), CU-145 upper-bound validity
  record (CU-145 LIMITATIONS:32), CU-017/CU-041 payment_key_hash typing convention
  (CU-112 LIMITATIONS:35), CU-108/CU-084 mint/value reading (CU-108 LIMITATIONS:75).
- License disclosure: units.jsonl CC-0114 records `"license": "unknown"` with the
  PROMOTED 2026-09-23 user decision in `reason`; the header records `license: unknown`
  verbatim (:7) and LIMITATIONS discloses the W7 promotion ("corpus license record is
  empty"). Disclosure judged proper per the ask (underlying ruling settled by the user
  2026-09-30). SOURCE.md's W7 citation resolves (waves/W7-makeup-selection.md:48 lists
  CU-114, "promoted 2026-09-23").
- The single inaccuracy found is F-1 (a positional descriptor contradicted by the
  artifact's own correct code two lines below) — not an overstated fidelity,
  net-relation, or verification claim; class-4 REJECT does not apply.

### 5. License/provenance (blocking) — PASS

Header (:1-12) carries all required fields: unit id, corpus row CC-0114, repo, pin
commit, source path, source sha256 (verified), license verbatim per units.jsonl,
purpose spending, base commit 2c2700dc… (matches campaign base and coverage.jsonl
`baseline_pin`), date 2026-09-30, lane `w7-cu-0114-cardalog` (matches coverage.jsonl
row 695 `"lane": "w7-cu-0114-cardalog"` — CLG-19.2's "matching coverage.jsonl"
satisfied; the W7 makeup wave uses `w7-` prefix consistently). Reviewer field reads
`queued (a senior review is pending; you never self-accept)` — correct for a round-1
artifact per rubric class 5 (queued-plus-reviewer-id is only for artifacts already
through an earlier round). SOURCE.md carries the full provenance block.

### 6. Parse evidence (blocking) — PASS, and A6 confirmed

- VERIFICATION.md cardalog section records: command `dune exec cardalog -- check`
  via `_build/install/default/bin/cardalog`, exit 1, mechanical state
  `parse-rejected-route-prelock`, first diagnostic
  `cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.clog:194:33-194:33: invalid character '[`.
- **Reproduced this session** (exact command the ask names, run from the repo root):
  `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.clog`
  → `cardalog check: CLOG-LC2-E-PARSE: …CU-114-steak-protocol.clog:194:33-194:33:
  invalid character '[` with **exit 1** — byte-identical diagnostic, same exit.
- Line 194 is `:- module(cu114_steak_protocol, [stake_chain_v1/1]).`; column 33 is the
  `[` of the export list — the identical locked-surface signature the style guide
  records for the byte-locked fixture itself (fixture rejected at 1:33,
  `invalid character '['`; HARNESS.md baseline 2026-09-22). The rejection is therefore
  the A6 evidence signature of a locked-surface artifact, not a defect; per the ask's
  route note, an artifact parsing clean would have been the suspicious signal.
- **A6 determination:** (a) every locked-surface form used is authority-sanctioned
  (class 2 above); (b) the parse failure is reproduced (by me) and logged (in
  VERIFICATION.md and coverage.jsonl row 695). → **a6_confirmed = true**; on ACCEPT the
  artifact records as accepted-pending-route.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact + pinned source → both match ask pins exactly.
2. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic above
   (exact reproduction of the recorded gate).
3. Full read of the 731-line pinned source `stakechain_v1.py`; targeted reads of
   same-commit `types.py`, `util.py`, `utils/random.py`, `utils/value.py` with
   `grep -n` line pinning for every cited helper/class.
4. `grep -nE` forbidden-form sweep over the artifact (disjunction, cut, once/findall/
   forall/bagof/setof, `/*`, `#`, `::`, Mercury determinism, `pkh(`, assert/retract/call)
   excluding `%` comment lines → zero hits.
5. Read of locked fixture `test/family/locked_fc01/family_vesting_claim.clog` (20 lines),
   `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog`,
   accepted precedents CU-142/CU-145 `.clog` (carrier/tag/LD-D3 shape) and CU-112/CU-108/
   CU-145 LIMITATIONS (cited records verified real).
6. Ledger reads (read-only): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` rows
   691-695; `units.jsonl` CC-0114 record; `waves/W7-makeup-selection.md:48`.
7. `grep -c check_integrity` on the pinned source → 1 (import only).

## What I did NOT check

- No dune build / make / test run (prohibited by the ask; `_build/install/default/bin/cardalog`
  was present and current enough to reproduce the gate — no staleness finding).
- The four sibling-language artifacts of this unit (cabol/pascard/adabasic/karda) — out
  of scope for this per-artifact review; their LIMITATIONS sections were read only where
  the cardalog section referenced shared facts (purpose rationale, license disclosure).
- Off-file context beyond the same repo at the pinned commit (e.g. opshin library
  internals, stakechain v0/v0a siblings, the auth-NFT mint policy script) — the artifact
  pins its provenance to stakechain_v1.py alone, which is the corpus row's source of
  record; units.jsonl confirms the wave-selection subject split was the controller's,
  not the lane's (no CLG-18 lane-declared subject selection to adjudicate).
- Deep CBOR/wire-tag semantics beyond the source's explicit CONSTR_ID declarations
  (2-6 are source-mandated literals, verified in-file).

## Revise instruction (for the fresh revise lane)

Apply F-1 exactly: `CU-114-steak-protocol.clog:284` — "the twelfth field" →
"the ninth field". Nothing else. After the one-word edit, re-record the parse gate
(exit + first diagnostic) in VERIFICATION.md if the file mtime/hash changes, and
resubmit; on re-review this artifact is an ACCEPT candidate in all six classes.
