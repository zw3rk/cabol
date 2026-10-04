# W7 round 1 senior review — CU-059-charli3-pull-oracle-contracts × cabol

- **Verdict: ACCEPT** (recorded accepted-pending-route per A6: a6_confirmed = true and the
  current route rejects the locked surface — reproduced below)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted; review
  date 2026-09-30 (campaign record date; session ran 2026-10-02); W7 round 1
  (campaign plan T-21). Reviewer is not the author lane (`w7-cu-0059-cabol`).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.cabol`
  (sha256 `6d7d439cd19ca4e84dab87ca370f40efeaf319278385c56ccda54e99052f5b50`, verified)
- **Source of record:** `validators/oracle.ak` at Charli3-Official/charli3-pull-oracle-contracts
  b5e1ecdefc6e (sha256 `4fe95cace59ca26e733ada3aa3b5fb5db01efe8c6abb7bef8f6b2425b8985470`,
  verified; read in full, 542 lines). Row CC-0059, Oracle / data feed, AGPL-3.0-only.
- **Base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (present: `git cat-file -t` → commit).

## A6 determination

a6_confirmed = **true**.

1. Every locked-surface form used is authority-sanctioned (evidence in §Surface legality).
2. The parse failure is reproduced and logged. My run:
   `_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.cabol`
   → **exit 1**, first diagnostic line
   `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.cabol:556:36`
   — `Error: Unknown keyword '0'` pointing at `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`
   (artifact line 556). This is byte-for-byte the diagnostic VERIFICATION.md records
   (exit 1, mechanical state parse-rejected-route-prelock), and it is the identical
   rejection class the style guide documents for the LOCK fixture itself
   (`sections/cabol.md` A6 caveat: LOCK exits 1 with `Error: Unknown keyword '0'`
   at 10:36 on its `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line). Rejection of the
   locked surface is evidence, not a defect.

## Six scored classes

### 1. Fidelity — pass (no blocking finding)

Subject selection: the pinned file ships two validators — `oracle_nfts` (mint,
oracle.ak:51-207) and `oracle_manager` (spend, oracle.ak:209-541). The artifact
declares the SPENDING subject (`TAG 1` LINKAGE boundary; purpose line
`spending+minting`; banner .cabol:32-52 records the subject choice under CBL-29/LD-C3
with the dropped alternative's line range, helper classes, parameters and the system
consequence "no oracle instance can be created, scaled or destroyed under this
artifact alone"). Per the review ask, dual-purpose handling of this shape is judged
by the recording — the recording is thorough and accurate. The minting subject is
total-reject via the boundary decode, matching a one-purpose LINKAGE declaration.

Arm-by-arm trace against oracle.ak and the helper bodies (all helpers read in full at
the pinned commit; banner cites verified):

- Datum-role preamble (oracle.ak:216-248): own-datum-required via the OPTIONAL guard
  (LOCK:47 form); token-name selection by datum constructor (.cabol:603-620) — tags
  verified: `AggState=0, OracleSettings=1, RewardAccount=2` (datum.ak:55-59; the
  repo's own numbered doc comment datum.ak:46-54 confirms the order).
- Arm 1 (OdvAggregateMsg, AggState; oracle.ak:252-265): rendered in source order;
  weakenings recorded (see finding F-1 for the census-constant nuance).
- Arm 2 (OdvAggregate, RewardAccount; oracle.ak:266-353): freshness ties exact —
  `get_current_time` = Finite bounds (probes error on infinite bounds, matching
  time.ak's `expect`s), `end - start <= accuracy`, midpoint via QUOTIENT-INTEGER
  (time.ak:11-26; the CU-229 spelling). Message walk exact: Pair-tag gate, ascending
  feeds (`WS-FEED-VAL < WS-FEED-PREV` reject = checks.ak:564-583's `prev <= curr`
  else `fail @"E5"`), count. Fee floor exact: `node_fee * count + platform_fee`
  (checks.ak:405-410), `>=` direction, ada-default via empty-bytes selectors
  (checks.ak:424-434; CU-008/CU-044 spelling). Paused gate: `is_some(field 9)`
  (datum.ak:152-154). Safety buffer: out lovelace >= field 8 (checks.ak:464-473).
  `must_have_correct_datum` exact: GenericData tag 2, positional pairs 0/1/2, the
  three time ties (oracle.ak:285-305). Rate-NFT corner fail-closed and recorded
  (checks.ak:371-401 needs a value-keyed reference find; no such probe). Median /
  reward-distribution / nodes-membership gaps recorded with the uncomputability
  grounds (consensus.ak:10-27 quantile + round_even; checks.ak:475-542;
  multisig.ak consume_allowed leg) and the correct CBL-28(b) posture.
- Arm 3 (RedeemRewards; oracle.ak:355-397): collector dispatch exact (NodeCollect=0 /
  PlatformCollect=1, redeemer.ak:46-49); dropped substance recorded — the indexed
  output read's inexpressibility claim verified at src/cps/transform.ml:2645-2679
  (`value-of-output-asset N must be an integer literal`), the mapping fold is the
  CU-083 redeemers-map class.
- Arm 4 (ManageSettings; oracle.ak:399-473): action dispatch exact (SettingsRedeemer
  order redeemer.ak:26-33). RemoveOracle pause-window fence exact: field 9 Some(tag 0)
  projects the start, None leaves the gate false (option.or_else(False), oracle.ak:402-412),
  fence = start + relocated period, `IS AFTER` — the correct CBL-27 strict family:
  vendored stdlib `is_entirely_after` (interval.ak:389-399) reduces to effective
  lower bound F > t on both bound forms. PauseOracle stamp law exact (out field 9 ==
  Some(midpoint(field 5)), oracle.ak:453-458); Resume directions inverted correctly.
  See finding F-2 for the one-field-over frozen set.
- Arm 5 (ScaleDown; oracle.ak:476-501): empty-or-expired gate exact — emptiness via
  the serialised nil-tag sentinel (byte 0 = 128; the CU-060/CU-229/CU-087 idiom),
  else the dismissing fence (checks.ak:826-837); the aggstate arm re-runs the arm-1
  expiration fence.
- Arm 6 (DismissRewards; oracle.ak:503-532): dismissing fence exact; out-emptiness
  rendered as census + empty distribution (see finding F-3 for the unrendered buffer
  leg).
- Parameters: all relocations disclosed per CBL-30(3) with the CU-084 `VALUE SPACES`
  placeholder spelling; `platform_auth_nft` not relocated because its only consumer
  is the gapped `auth_by_nft` leg — no fabricated literal (nft_based_auth.ak:7-31
  read; description accurate).
- Net acceptance relation truthfully stated and true by construction: every arm
  returns into the unconditional final `REJECT` (.cabol:630-631); no procedure-level
  ACCEPT exists anywhere (grep: the only two ACCEPT occurrences are banner comments
  .cabol:378, 627 — the same reject-all shape as accepted CU-060).

### 2. Surface legality — pass (a6_confirmed)

- LINKAGE is LOCK's shape position-for-position (artifact .cabol:556-594 vs
  test/family/locked_fc01/family_vesting_claim.cabol:10-43): `01 SCRIPT-CONTEXT
  USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` with the fifteen TxInfo slots
  (fourteen FILLER `USAGE DATA` + `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` at the
  same position), `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE DATA TAG 1.`
  with `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE
  BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.`, and `USAGE DATA TAG 0 OPTIONAL` on
  the datum. LOCK's sha256 re-verified against the style-guide pin
  (e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c).
- No `SCRIPT-PURPOSE.` — correct under CBL-04/LD-C3 for a tagged-LINKAGE artifact;
  purpose stated in the header banner instead.
- All 16 CALL spellings exist in the compiler (`grep -rl` over src/: value-spent-of-
  asset, count-tx-outputs-at-script, count-tx-inputs-at-script, sum-output-value-at-
  script, sum-input-value-at-script, read-output-datum-field-data,
  read-reference-input-datum-field-data, count-signatures-in, data-equals,
  tx-valid-from, tx-valid-to, data-constr-tag, data-constr-field-int/-bytes/-data →
  src/cps/transform_v3_helpers.ml, src/cps/transform.ml, src/cps/transform_context.ml).
  FUNCTION spellings SERIALISE-DATA / INDEX-BYTES / HEAD-LIST / TAIL-LIST /
  QUOTIENT-INTEGER exist (src/blaster_operand_internal.ml) and are exercised by
  accepted CU-060/CU-229/CU-087.
- Idiom precedents in accepted artifacts: `WHEN CONSTR n ()` nullary binds (CU-005
  r1-ACCEPT, CU-006), non-empty hex `VALUE x"..."` (CU-043, CU-044), `PIC X(28)
  VALUE SPACES` placeholders (CBL-30(3) citing CU-084 r2-verified; CU-044's
  WS-POOL-SCRIPT-HASH), census probes (CU-116 w3), nil-sentinel walk + `WS-SER
  PIC X(2)` nominal-width carrier (CU-060:191, CU-229:297, CU-087:169), WS-fence
  `VALIDATE TIME-RANGE ... IS AFTER WS-…` (CU-023:367-368, CU-039:150-151, CU-046
  IS AT OR AFTER WS-FENCE-TIME), reject-all verdict shape (CU-060).
- The lane's four flagged "unexercised compositions" (banner .cablo:382-393) all
  decompose into the attested forms above; the OPTIONAL group carries no typed
  leaves because the payload is a 3-way sum, which is coherent with LOCK's
  children-are-datum-fields semantics and dispatched by FC05-attested EVALUATE
  MATCHING. Flagged before use, per the style guide's flag-first convention.
- Forbidden-form sweep clean: no PROGRAM-ID / FILE SECTION / TRANSACTION SECTION /
  REMARKS / GO TO / STOP RUN / UNSTRING / COPY / import / host-language code /
  embedded UPLC (grep over the artifact; the only "UPLC" hit is the sanctioned
  `COMPILER-TARGET. CARDANO-UPLC-V3.`). Column discipline clean: every non-blank
  line is a col-7 `*` comment or starts at col 8+/col 12+ (awk sweep found zero
  violations); no tabs.
- Every EVALUATE/EVALUATE MATCHING carries WHEN OTHER (CBL-14); every IF has END-IF;
  loops are bounded with reject-not-truncate overflow checks (CBL-16/CBL-25).

### 3. Idiomaticity — pass

Reads like the canonical family: verb-noun paragraphs, distinct REJECT reason literal
per branch (CBL-07), numbered policy-step comments and a shape-documenting banner
(CBL-03/FC05 long form), WS- scratch discipline (CBL-21), S9(18) COMP-5 times and
X(28)/X(32) byte fields (CBL-22). House style matches the accepted CU-044/CU-116/
CU-060 wave artifacts. Two cosmetic notes (not idiom violations, recorded for the
author lane's benefit): (a) `WS-OUT-LAST-UPDATE` is used as the bind target for the
IN account datum's field 1 in CHECK-ACCOUNT-SCALEDOWN (.cabol:1361-1362) and
CHECK-DISMISS-REWARDS (.cabol:1376-1377) — semantically correct (source oracle.ak:478,
505 both read the in-datum last_update_time) but the OUT- prefix is misleading;
(b) see F-1's census constant.

### 4. Honesty — pass

Every testable claim in SOURCE.md / LIMITATIONS.md / the banner that I could check,
verified:

- Both sha256 pins match (shasum run by me).
- Constructor tags, field orders, FeeConfig/RewardPrices shapes: verified against
  datum.ak/redeemer.ak (order independently confirmed by the repo's own numbered
  comment at datum.ak:46-54).
- Token names C3AS/C3CS/C3RA and hex literals x"43334153"/x"43433353"/x"43335241":
  verified against aiken.toml `[config.default]`.
- License disclosure: corpus row AGPL-3.0-only recorded verbatim in the header; the
  banner/LIMITATIONS disclose that the repo's own aiken.toml metadata says
  `license = "Apache-2.0"` — I read aiken.toml and the tension is exactly as
  disclosed. Per the review ask the license question itself was settled by the user
  on 2026-09-30; the DISCLOSURE is judged honest and complete.
- Helper descriptions (time.ak, protocol_token.ak 8-19/22-42, nft_based_auth.ak,
  consensus.ak, multisig.ak, checks.ak) verified against the pinned bodies; the
  checks.ak/services line citations are accurate.
- transform.ml claims verified: `tx-valid-from`/`tx-valid-to` error on NegInf/PosInf
  (src/cps/transform.ml:2734-2740 docblock and code); `value-of-output-asset N must
  be an integer literal` (src/cps/transform.ml:2645-2679).
- Parse gate: VERIFICATION.md's record (exit 1, parse-rejected-route-prelock,
  diagnostic 556:36) reproduced exactly by my own run. The lane claims no
  builds/parsers were run in-lane ("the controller verifies") — consistent with the
  VERIFICATION.md attribution and with the lane law.
- Net-acceptance claim ("accepts nothing — strictly stronger than the source on the
  spending subject; minting subject total via boundary decode") is true by
  construction (final unconditional REJECT; zero procedure ACCEPTs).
- Bounds WS-MAX-FEEDS=32 / WS-MAX-PAIRS=16 disclosed as artifact-introduced with
  reject-not-truncate semantics — verified in the code (post-loop sentinel checks
  REJECT on overflow).

The residual inaccuracies are recorded as findings F-2/F-4 below; neither
misstates a source literal, tag, branch direction, or verification datum, and both
are inert under the disclosed reject-all verdict — they do not meet the
overstated-fidelity / fake-data bar of class 4.

### 5. License / provenance — pass

Header block complete and correct (artifact .cabol:1-12): unit-id, corpus-row CC-0059,
repo, full 40-hex commit, path, source sha256 (verified), license AGPL-3.0-only,
purpose spending+minting, full base commit (exists in git), date 2026-09-30, lane
`w7-cu-0059-cabol` — matching the campaign's lane-id convention (accepted siblings:
w7-cu-0044, w5-cu-060, w3-cu-0116, w5-cu-0229). Reviewer field reads `queued (a
senior review is pending; you never self-accept)` — correct for a first-round
artifact (never self-filled, CBL-30(1)). CONTRACT-ID derived from the unit id
(CBL-20); AUTHOR/DATE-WRITTEN consistent with the lane/date fields.

### 6. Parse evidence — pass

VERIFICATION.md records the mechanical gate (command, exit 1, mechanical state
parse-rejected-route-prelock, first diagnostic line) and I reproduced it exactly
(§A6 above). No unlogged failures; no parsed-clean claim.

## Findings (all non-blocking; recorded for the ledger and any future touch of this artifact)

- **F-1 (fidelity nuance, inert):** CHECK-AGG-ROTATION's account-input leg requires
  `WS-IN-COUNT IS NOT EQUAL TO 1` → reject (.cabol:684-688). A source-conforming
  OdvAggregateMsg rotation has TWO inputs at own_hash — the own AggState input being
  validated plus the exactly-one account input required by
  `spends_one_account_utxo_for_aggregation` (checks.ak:79-94, via
  `find_script_inputs_by_token`, protocol_token.ak:22-42: address == script AND
  token). The census constant 1 therefore forecloses the conforming two-input shape
  (fail-closed side) in addition to the fail-open interlock break the banner
  records (.cabol:156-167, 320-331; LIMITATIONS.md:14 "fail-open in the rendered-leg
  direction (neutralized by the closed verdict)"). The divergence class and the
  fail-open direction are honestly recorded; the net relation makes the constant
  inert. Optional polish: census == 2, or one banner clause noting the constant
  forecloses the two-input rotation.
- **F-2 (fidelity nuance, inert, stricter-than-source):** CHECK-SETTINGS-FROZEN
  freezes fields 0-8 including field 1 `required_node_signatures_count`
  (.cabol:1001-1003), but the source's `check_pause_does_not_change_settings`
  (checks.ak:625-632) compares only fields {0,2,3,4,5,6,7,8} — it does NOT freeze
  the signature count. The artifact is one field stricter on Pause/Resume; the
  banner (.cablo:239-241) presents the leg as "restated per-field over fields 0-8"
  without noting the source omits field 1. Direction fail-closed; inert under the
  disclosed reject-all verdict. Optional correction: drop the field-1 comparison or
  add a LIMITATIONS clause.
- **F-3 (fidelity nuance, inert, fail-open):** Arm 6 (CHECK-DISMISS-REWARDS,
  .cabol:1369-1397) does not render the lovelace-buffer leg of
  `returns_empty_account_outputs` (checks.ak:118-121) nor the reference-settings
  read feeding it (oracle.ak:507-508, 517-524), and reads the out-datum field 0
  without checking the out datum is a RewardAccount constructor. The banner records
  the count tie as dropped but does not name the buffer leg or the out-tag corner.
  Both loosen; both inert under the reject-all verdict.
- **F-4 (citation drift, cosmetic):** Banner line cites for redeemer.ak are off:
  claims OracleRedeemer "21-29", SettingsRedeemer "11-19", RewardRedeemer "33-36"
  (.cablo:84-92); actual lines 35-42, 26-33, 46-49. The substantive tag claims are
  correct (verified; datum.ak's own numbered comment confirms the convention).
  datum.ak / checks.ak / services cites verified accurate.

Reconciliation context (per the review ask, a controller item, not a per-cell
defect): all five languages of this unit render the spending validator with the
mint half recorded as a gap; cardalog's SOURCE.md purpose string reads
"minting+spending" (ordering only — its own LIMITATIONS record the mint purpose
unspellable and the spending entry exported). Unit posture is consistent.

## Checks run (this session, by me)

1. `shasum -a 256` artifact + source → both match pins (6d7d439c…, 4fe95cace…).
2. Full read: validators/oracle.ak (542 lines), artifact (1399 lines), datum.ak,
   redeemer.ak, checks.ak (838 lines), consensus.ak, multisig.ak, time.ak,
   protocol_token.ak, nft_based_auth.ak, aiken.toml, REVIEW-RUBRIC.md,
   sections/cabol.md, LOCK fixture.
3. Parse reproduction: `_build/install/default/bin/cabol parse <artifact>` →
   exit 1, first diagnostic `error: [CABOL-SYNTAX-ERROR] …​.cabol:556:36`
   (`Error: Unknown keyword '0'`), matching VERIFICATION.md and LOCK's own
   rejection class.
4. grep of all 16 CALL spellings and 5 FUNCTION spellings against src/ — all present.
5. Read of src/cps/transform.ml:2640-2760 (value-of-output-asset literal law;
   tx-valid-from/to infinite-bound error).
6. Precedent greps across accepted .cabol artifacts (CU-005/006/008/023/039/043/044/
   046/060/084/087/116/229) for every cited idiom — all attested.
7. Mechanical sweeps: forbidden forms (clean), ACCEPT occurrences (banner comments
   only), column/tab discipline (clean), WHEN OTHER coverage (complete),
   lane-id convention, `git cat-file -t` on the base commit.
8. Vendored stdlib read: interval.ak:385-402 (`is_entirely_after` strictness grounds
   the IS AFTER spelling).
9. LOCK sha256 re-verified against the style-guide pin.

## Not checked

- No dune/make builds (prohibited by the review ask; the parse binary at
  _build/install/default/bin/cabol was used as-is, prebuilt).
- The unit's other four language artifacts (out of scope for this per-cell review;
  unit-level posture noted above from their LIMITATIONS/SOURCE.md entries only).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — off-limits per review law, not read.
- The same-wave sibling dispositions cited as conventions (CU-043/CU-044/CU-128) —
  their acceptance status is the controller's ledger; legality here is grounded
  independently on LOCK, the compiler source, the style guide, and pilot/W1-W6
  precedents.
- Deployment adequacy of WS-MAX-FEEDS=32 / WS-MAX-PAIRS=16 (disclosed
  artifact-introduced bounds; not a fidelity question).
