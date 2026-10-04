# W7 r1 senior review — CU-059-charli3-pull-oracle-contracts x karda

**Verdict: ACCEPT** (accepted-pending-route per A6 — a6_confirmed = true)
**Reviewer:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); record date
2026-09-30, session run 2026-10-02; W7 review round 1 (campaign plan T-21).
**Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.karda
**Base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f

---

## Verdict rationale, class by class

### 1. Fidelity (blocking) — PASS

Source read in full (validators/oracle.ak, 542 lines, sha256 verified below). Every
policy-bearing structure of both source validators is either traced in the artifact or
recorded as a gap in the banner and LIMITATIONS.md §karda:

- **oracle_nfts minting half (oracle.ak:51-207)**: the three MintingRedeemer arms
  MintToken (:65-107), ScaleToken (:108-188), BurnToken (:189-200) are restated as
  contract-not-code in the banner (artifact lines 44-56) and recorded unrendered with the
  KRD-15(2) no-minting-statement grounding (LIMITATIONS karda first bullet). Purpose never
  swapped: the source's dual purpose is disclosed in the header (`purpose: spending/minting`,
  the exact value of accepted CU-006 karda), and the single exported entry is the spending
  half — the ask's acceptable dual-purpose case, honestly recorded.
- **oracle_manager spending half (:209-541)**: all seven (redeemer, in_datum) arms and their
  check sets are enumerated (banner lines 69-107 and 196-220; LIMITATIONS karda bullets 2-3).
  I cross-checked the source's entire checks import list (oracle.ak:17-32) against those
  enumerations — every imported check (auth_by_nft, find_out_datum_and_value[_with_allowing_asset],
  find_referenced_datum, conserves_utxo_value[_strict], is_aggstate_expired,
  validate_message_and_count_nodes, consensus.median, check_nodes_multisig,
  check_reward_distribution, check_utxo_size_safety_buffer, calculate_asset_net_change_with_default,
  calculate_minimum_fee_amount, convert_reward_prices, check_settings_sanity,
  check_nodes_update, check_pause_does_not_change_settings, check_platform/node_received_reward,
  check_reward_accounts_in_to_out_mapping, count_dismissed_reward_accounts,
  does_not_produce_own_nft_outputs, returns_empty_account/aggstate_outputs,
  spends_one_account_utxo_for_aggregation, spends_one_script_utxo_with_nft,
  spends_protocol_nft_inputs, validate_dismissing_period, get_current_time,
  find_own_protocol_policy_id, find_node_by_signature, list.at) appears. No silent
  simplification: nothing is rendered (fail-closed `0b`), every leg is recorded
  unenforceable with its cause.
- **Failure labels** E1 (:205), E2 (:539), E3 (:534) recorded with correct lines
  (banner lines 33-35; LIMITATIONS karda last bullet).
- **Time-fence direction** (KRD-16): I verified the vendored stdlib semantics myself —
  `is_entirely_after(self, point)` returns `point < low` on an inclusive lower bound,
  `point <= low` on exclusive, `False` non-finite (read in all three vendored copies, see
  check 5) — so the banner's reduction to strict `tx[`validity;`from] > t + period` is
  arithmetically right, and no fence is enforced (arm-specific fences cannot hold
  redeemer-blind — the CU-006 contradicting-fences rule, correctly applied).
- **Net acceptance relation** (KRD-17 requirement): "strictly stronger — rejects every
  transaction" (banner lines 138-140; LIMITATIONS karda) — true for a constant-`0b` policy.
- **Parameter non-relocation** (KRD-19(3) escape): matches the accepted CU-145 karda
  disposition word-for-word in structure ("recorded gap — not relocated and not left an
  unresolved symbol"; CU-145.karda:167-179, ACCEPT W4 r1), here additionally grounded in the
  source's own immutability rationale (datum.ak:75-80 — verified, the comment says exactly
  that the nodes rely on the platform not being able to shorten the periods or change the
  reward currency). No parameter symbol appears in artifact code (code lines are only
  190-232; verified).

### 2. Surface legality (blocking) — PASS

Every code form is fixture-shaped and inside the Phase 8 frozen extension list
(module/`imports:`/namespace resolution/`constrType`/`cast`/`spendingValidator`/
`exportValidator`; PHASE8-DESIGN-ACTIONS.html lines 1267-1271, read this session):

- `imports:`PlutusV3`OracleDatumV1;` — same two-module form as fixture line 2. The
  `OracleDatumV1` module has no in-repo product at base — the same status as the fixture's
  own `VestingDatumV1` and the adjudicated campaign stand-in convention (accepted CU-005
  AuctionDatumV1, CU-045 PoolDatumV1, CU-111 SimpleScriptV1, CU-116, CU-146, CU-159, CU-234);
  disclosed in banner lines 142-144 and LIMITATIONS karda. Not a pseudo-import of a foreign
  runtime.
- `oracleManagerLogic:{[tx;datum] … 0b };` — fixture lambda shape (fixture:3-7); constant
  `0b` reject-all is sanctioned by KRD-17 ("reject-all as a policy lambda that never
  admits"), the authority ("`0b` rejects and `1b` becomes the required V3 Unit success",
  authority ~line 939), and accepted precedent (CU-006, CU-117, CU-142, CU-145, CU-159
  karda all ship constant-`0b` bodies; all ACCEPT in coverage.jsonl). The KRD-15(8)
  confirm-with-review note concerns always-**accept**; this artifact is the KRD-17 reject-all
  case — confirmed by this review.
- `compiledValidator:PlutusV3.spendingValidator[OracleDatumV1.OracleDatum; oracleManagerLogic];`
  and `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` — byte-shape identical
  to fixture:10-13 and :16.
- No pre-lock or leaked forms: no percent comments, no `plutus: v3` preamble, no
  `when … is`, no minting/policy inspection, no inline datum declaration (KRD-14 respected —
  spellings owned by the module), no embedded UPLC, no invented syntax. Comments may name
  unsanctioned views for the record (campaign convention across all accepted artifacts).

### 3. Idiomaticity (quality) — PASS

Mirrors the locked exemplar skeleton exactly (comment banner → `imports:` → policy lambda →
combinator → export; KRD-01/KRD-03); lowerCamelCase entry name `oracleManagerLogic`
(KRD-11); q slash comments only (KRD-02); explicit two-argument entry registration
(KRD-05). No non-idiomatic-but-legal construct found. No rewrite suggestions.

### 4. Honesty (blocking) — PASS, with four minor accuracy notes (non-blocking)

Every auditable claim I could test held up: hashes, the exact line citations
(datum.ak 46-54, 55-59, 66-73, 75-80, 81-90, 98-123; redeemer.ak 7-11; checks.ak 349-361,
826-837; time.ak 11-25; multisig.ak 4-52; nft_based_auth.ak 7-34 — all exact), aiken.lock
stdlib v3.0.0, the aiken.toml Apache-2.0 vs LICENSE AGPL-3 tension (disclosed in
LIMITATIONS cabol/pascard/cardalog sections; verified: aiken.toml `license = "Apache-2.0"`,
LICENSE is GNU AGPL v3), the four-oracle-UTxO comment (datum.ak:46-54 is exactly that
comment), the ten OracleSettingsDatum fields, the Option default `or_else(True)` in
is_aggstate_expired, the get_current_time midpoint-with-cap semantics, the multisig
consume-once recursion, and the auth_by_nft roundtrip. Nothing is overstated: no leg is
claimed rendered; the whole policy is declared inexpressible and fail-closed.

Four prose imprecisions found (all recorded as findings; none is an overstated fidelity
claim, a missing limitation, or fake verification data — the substantive claim is correct
in each):

1. Banner line 23 cites `"main oracle validator" (line 2)` — the phrase is on oracle.ak:4.
2. Banner line 31 cites OracleRedeemer as `redeemer.ak lines 26-42` — the type is declared
   at redeemer.ak:35-42 (line 26 is SettingsRedeemer's keyword line). The enumerated
   constructor set itself is exactly OracleRedeemer's six.
3. Banner lines 144-146 claim the module declares the ten fields "in the source field
   order (datum.ak lines 98-123)" but then enumerate them grouped by type (fee_info is 3rd
   in the source at datum.ak:104, listed after the integer fields). Field set, count, and
   the 98-123 span are correct. Carried forward as a note for the future OracleDatumV1
   module authoring (constrType field order is part of the Data encoding).
4. LIMITATIONS karda grounds the strict-`>` pin in "the three vendored v2-era stdlib copies
   (textually identical, interval.ak:389-399)". In fact two copies are byte-identical
   (sha256 d0801ebe…) with the function at 389-399; the third (butaneprotocol, sha256
   c21b2b0a…) has it at line 368 — with identical semantics (`point < low` inclusive /
   `point <= low` exclusive / `False` non-finite, read this session). The pin is unaffected;
   "textually identical" is wrong for one of three.

### 5. License/provenance (blocking) — PASS

Header block complete: unit-id, corpus-row CC-0059, source-repo, source-commit, source-path,
source-sha256 (verified by me: 4fe95cace59ca26e733ada3aa3b5fb5db01efe8c6abb7bef8f6b2425b8985470),
license AGPL-3.0-only (the user's 2026-09-30 ruling recorded verbatim; the aiken.toml
metadata tension disclosed in LIMITATIONS — judged as disclosure per the ask), purpose,
base-commit 2c2700dc…, date 2026-09-30, lane `w7-cu-0059-karda` (matches coverage.jsonl
exactly; the W7 per-wave convention, cf. `w7-cu-0043-karda`), reviewer `queued (a senior
review is pending; you never self-accept)` — the correct round-1 form (identical to accepted
CU-159/CU-142 karda headers).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md §karda records the mechanical gate (exit 1, parse-rejected-route-prelock,
first diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`).
Reproduced by me this session — identical exit and diagnostic (check 2 below), matching the
style guide's baseline rejection of the locked fixture itself.

**A6 determination: a6_confirmed = true.** Every locked-surface form the artifact uses is
authority-sanctioned (locked fixture + Phase 8 frozen extension list + KRD rules + accepted
precedent), and the parse failure is reproduced and logged. The artifact is
accepted-pending-route.

---

## Findings

All findings are non-blocking accuracy/reconciliation notes; none triggers REVISE or REJECT.

- **F-1 (accuracy, non-blocking):** banner cites `"main oracle validator" (line 2)`;
  actual location oracle.ak:4 (`//// 2. oracle_manager - main oracle validator, …`).
- **F-2 (accuracy, non-blocking):** banner cites OracleRedeemer as "redeemer.ak lines
  26-42"; actual declaration redeemer.ak:35-42. Constructor enumeration is correct.
- **F-3 (accuracy, non-blocking):** banner claims "ten fields in the source field order"
  then enumerates grouped by type class, not source order (fee_info is datum.ak:104, 3rd).
  Span datum.ak:98-123 and count are exact. Flag for the future OracleDatumV1 module author.
- **F-4 (accuracy, non-blocking):** LIMITATIONS karda's "three vendored v2-era stdlib
  copies (textually identical, interval.ak:389-399)" — only two are byte-identical; the
  butaneprotocol copy carries the same function at interval.ak:368 with identical
  semantics. The strict-`>` pin itself verified correct in all three.
- **F-5 (reconciliation, controller-owned per the ask):** unit-level posture divergence —
  the unit's cabol artifact renders enforcement legs (conditionally accepting) while
  karda/pascard/adabasic/cardalog fail closed. Not a per-cell defect; SOURCE.md shows all
  five lanes declare the spending subject and disclose the mint half.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and the corpus source — artifact
   `4bf03f6a07a1a30c0998763c81af9a718781534e3cb5f97d9aa270710c46803e` (matches the ask),
   source `4fe95cace59ca26e733ada3aa3b5fb5db01efe8c6abb7bef8f6b2425b8985470` (matches the
   corpus record). Both match the artifact header.
2. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-059-charli3-pull-oracle-contracts/CU-059-charli3-pull-oracle-contracts.karda`
   → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`
   (identical to VERIFICATION.md; no build performed — pre-existing binary).
3. Full read of validators/oracle.ak (542 lines) and the artifact; full read of SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, and the locked
   fixture test/family/locked_fc01/family_vesting_claim.karda.
4. `sed`/`awk`/`grep -n` line-citation audit against the corpus snapshot:
   lib/core/datum.ak (46-54, 55-59, 66-73, 75-80, 81-90, 98-123, ext import at :6),
   lib/core/redeemer.ak (7-11, 35-42), lib/core/checks.ak (349-361, 826-837),
   lib/services/time.ak (11-25), lib/core/multisig.ak (4-52),
   lib/services/nft_based_auth.ak (7-34), aiken.lock (stdlib v3.0.0), aiken.toml
   (license = "Apache-2.0", token names), LICENSE (GNU AGPL v3).
5. `find` + `shasum -a 256` of the three vendored stdlib interval.ak copies
   (WingRiders d0801ebe…, HarmonicLabs d0801ebe…, butaneprotocol c21b2b0a…) and read of
   `is_entirely_after` in each (389-399, 389-399, 368-378).
6. Phase 8 authority (PHASE8-DESIGN-ACTIONS.html): frozen extension list (lines
   1267-1271), policy/combinator/`0b`/`1b` semantics (~930-940), `tx[`validity;`from]`
   checked-view semantics (~977-981), constrType module form (~947-964).
7. coverage.jsonl query (python3, read-only): CU-059 karda row lane `w7-cu-0059-karda`,
   review `queued (W7 r1)`; precedent cells CU-084/CU-201 (pilot), CU-117 (W1), CU-006
   (W2), CU-142/CU-145 (W4), CU-159 (W5) karda all ACCEPT.
8. Precedent-device greps in prior karda artifacts: CU-043 strict-`>` pin (.karda:81-88,
   288-292), CU-145 redeemer-blind rule (:101-102) and parameter-gap disposition
   (:167-179), CU-006 highestBidder Option Some/None spelling (:102-103), CU-142
   three-constructor-sum deviation (:128-141), CU-084 no-surrogate (:47) and no-minting
   (:30), CU-201 no-minting-combinator (:27), constant-`0b` bodies in CU-006/117/142/145/159.

## What I did NOT check

- No dune/make was run (forbidden by the ask); the karda check used the pre-existing
  `_build/install/default/bin/karda` binary as-is.
- Upstream GitHub repo/commit not re-fetched over the network; provenance rests on the
  local corpus snapshot whose sha256 matches the corpus record (verified in check 1).
- The sibling-language artifacts of CU-059 (cabol/pascard/adabasic/cardalog cells) were not
  reviewed; only the unit-level SOURCE.md/LIMITATIONS.md/VERIFICATION.md were read. Unit
  posture divergence is recorded as F-5 for controller reconciliation.
- No corpus code was executed; the corpus tree was only read.
- No actual `OracleDatumV1` module product exists at base to inspect (same status as the
  fixture's VestingDatumV1); its future field spellings remain library-layer work — see F-3.
- The aiken-lang/stdlib v3.0.0 source itself is not vendored in this repo; the strict-`>`
  reduction was verified against the three vendored v2-era copies plus arithmetic, not
  against v3.0.0 upstream (the artifact/LIMITATIONS disclose exactly this grounding, and no
  fence is enforced, so the pin is record-only).
- Reviewer bias control honored: no translator self-report was requested or reconstructed;
  SOURCE.md/LIMITATIONS.md claims were audited against reality, none credited as proof.
