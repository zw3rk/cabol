# REVIEW — W7 round 2 (FINAL) — CU-044-minswap-dex-v2 x cabol

**Verdict: ACCEPT** (accepted-pending-route per A6 — every locked-surface form is
authority-sanctioned and the pre-lock parse failure is reproduced below and logged;
FINAL at this round per L-5). a6_confirmed = true.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md); date 2026-09-30 recorded per campaign convention,
  session run 2026-10-02.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified:
  `git log --oneline -1 2c2700dcc` → `2c2700dcc review(stage0): accept finite R4 exit
  correction`).
- **W7 review round 2** (campaign plan T-21/L-5). Reviewer ≠ author lane; SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md treated as claims under audit, not proof (plan §9).

## Hashes (run this session)

```
eaadb751c2bcfac1f0bf3dc926176cb30ce4a6097af21b7263d184261cbb4a48  CU-044…cabol            (matches ask)
f6a2d12ff5ce1e6f785b5197e349cab86993164224e264b5a440dc6f0bb382b4  pool_validator.ak       (matches ask + SOURCE.md:10)
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  locked_fc01 LOCK        (matches style-guide pin)
454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4  PHASE8-DESIGN-ACTIONS  (matches style-guide pin)
```

Artifact changed since round 1 (r1 hash `9b57c1e7…` → current `eaadb751…`), consistent
with the revision being applied. Corpus source read IN FULL (391 lines) plus the pinned
siblings in full/targeted reads (see checks). 1038 lines / 48715 bytes.

## Round-1 corrections — verification on current bytes

- **F-1 (class 1, blocking; 3-part correction): applied-exactly (all three parts).**
  1. *Delete the three B-side ada lines*: applied-exactly — artifact:1001-1002 now reads
     `COMPUTE WS-EXPECTED-B = POOL-RESERVE-B OF POOL-DATUM` followed directly by
     `CALL "sum-output-value-at-script"`; no `IF WS-B-POL-LEN / ADD WS-MIN-POOL-ADA /
     END-IF` between them (and no orphaned references: `WS-B-POL-LEN` remains correctly
     in use only for the ada-conservation selector at :1018, still computed at :706).
  2. *Banner sentence*: applied-exactly — artifact:183-185 now reads "the output's B
     quantity == reserve_b (the source / adjusts only the A side:
     pool_validation.ak:396-404);" — the round-1-prescribed wording, column-wrapped.
  3. *LIMITATIONS cabol line*: applied-exactly and beyond — LIMITATIONS.md:16 is a new
     entry recording the corrected B leg (A-side-only ada adjustment at
     pool_validation.ak:396-403, raw B at :404-405, get_batching_pool 141-157 same
     asymmetry), the unrealizable-corner analysis, AND the round-1 correction history.
     Every citation in the new entry verified literal (see class 4).
  Source-level re-verification of the corrected semantics: pool_validation.ak:398-403
  subtracts `utils.min_pool_ada` from the A quantity only when `is_ada_asset(asset_a…)`;
  :404-405 (`value_reserve_b_in`) is the raw quantity with no ada branch; the expected
  value at :409-421 therefore pins out-B == `datum_reserve_b` unconditionally — the
  artifact's corrected leg (COMPUTE WS-EXPECTED-B = POOL-RESERVE-B, no ada branch) is
  now exactly the source's leg.
- **F-2 (class 3 citation nit): applied-exactly** — banner:45 now cites
  `validate_swap_multi_routing_order (1109-1183)`; grep-pinned function boundaries in
  order_validation.ak: head :1109, closes :1183 (`fn is_valid_datum` begins :1185).

## Class 6 — Parse evidence: PASS (reproduced on current bytes)

Command run from `/Users/angerman/Projects/zw3rk/cabol` (prebuilt binary, read-only):

```
_build/install/default/bin/cabol parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-044-minswap-dex-v2/CU-044-minswap-dex-v2.cabol
→ exit 1
→ error: [CABOL-SYNTAX-ERROR] …/CU-044-minswap-dex-v2.cabol:422:36
  (then `Error: Unknown keyword '0'`, careted at `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`)
```

This is the A6-documented locked-form rejection: the style guide (§A6 caveat, lines
27-29) records LOCK itself parsing exit 1 with `Unknown keyword '0'` at its line 10 col
36 — the identical form, byte-identical in kind at artifact:422. VERIFICATION.md:11-14
records exit 1 + mechanical state `parse-rejected-route-prelock`; its recorded
diagnostic `421:36` is the round-1 (pre-revision) line number — the anticipated
one-line banner shift, and exactly the case the round's review law directs me to judge
by the state, not the stale line number. My own diagnostic is `422:36`, matching the
ask's stated expectation. Mechanical state law satisfied.

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form in the artifact
is authority-sanctioned (class 2 below); (b) the parse failure is reproduced above and
the state is logged in VERIFICATION.md.

## Class 2 — Surface legality: PASS

Every construct mapped to LOCK / grammar / Phase 8 authority / prior-wave precedent;
each item re-verified this session, not carried from round 1:

| Form (artifact line) | Authority (verified this session) |
|---|---|
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (422), `02 TX-INFO … TAG 0` (423), `03 FILLER USAGE DATA. *> …` (424-427 etc.), `02 REDEEMER USAGE DATA.` (451), `02 SPENDING-INFO USAGE DATA TAG 1` (457), `03 SPENDING-REF … TAG 0` (458), `04 TX-ID PIC X(32) USAGE BYTE-STRING` (459), `04 TX-INDEX USAGE INTEGER` (460), `USAGE DATA TAG 0 OPTIONAL` datum group (465), `IF POOL-DATUM IS NOT OMITTED` (485), `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (477), `END CONTRACT CU-044-MINSWAP-DEX-V2.` (1038) | LOCK:9-56 exact shapes (LOCK sha re-verified e04afa5e…) |
| TxInfo 16 positional slots, mint at index 4, withdrawals at index 6 (424-445) | `src/common/plutus_v3.ml:18-35` (inputs=0 … mint=4, wdrl=6 … treasury_donation=15); file verified identical to base commit 2c2700dcc via `git diff --stat` |
| `03 TX-MINT USAGE DATA MAP-OF BYTESTRING TO DATA.` (430) | grammar `src/parser/parser.mly:463-471`; 8+ prior-wave units (CU-020/051/084/088/092/103/104/108); CU-084:67 byte-checked |
| `03 WITHDRAWALS USAGE DATA MAP-OF DATA TO INTEGER.` (436) | grammar-legal: parser.mly `map_type: BYTESTRING \| INTEGER \| DATA` both sides; `plutus_v3.ml:164-190` names field 6 `Map StakingCredential Lovelace` (key type only — the banner's disclosed uncertainty); no prior-wave occurrence (W7-era composition), sanctioned composition of attested form parts + disclosed |
| 12 CALL spellings: `data-equals`, `read-reference-input-datum-field-data`, `count-tx-inputs-at-script`, `count-tx-outputs-at-script`, `sum-input-value-at-script`, `sum-output-value-at-script`, `read-output-datum-field-data`, `read-output-datum-field-int`, `data-constr-tag`, `data-constr-field-bytes`, `data-constr-field-int`, `sha3_256` | all present in compiler registry (grep: src/cps/transform.ml, transform_v3_helpers.ml, transform_perform.ml, transform_expr.ml) — A7 no-fabrication satisfied |
| `EVALUATE MATCHING … WHEN CONSTR n ()` / `WHEN CONSTR 1 (WS-ACTION)` (486-495, 531-547, 579-595, 665-675) | CBL-15; empty binds in 86 prior-wave units; `EVALUATE MATCHING WS-` in 16 prior-wave units (grep, 27 W7 units excluded per W7-makeup-selection.md) |
| `VALIDATE SIGNATURE OF WS-AUTH-PKH` on a MATCHING-bound WS hash (581) | CBL-17; 24 prior-wave units for `VALIDATE SIGNATURE OF WS-`; exact composition precedented at CU-014:203-204 (byte-checked: `WHEN CONSTR 0 (WS-CURRENT-OWNER)` / `VALIDATE SIGNATURE OF WS-CURRENT-OWNER`) and CU-007:231 (byte-checked) |
| `05 WS-AUTHEN-POLICY-ID PIC X(28) VALUE SPACES.` (316-318) | CBL-30(3) DO form, byte-matched at CU-084:50 (sed-verified); 61 prior-wave units |
| `MOVE FUNCTION APPEND-BYTES(…) TO …` (714-722), `CALL "sha3_256"` (718-722) | CU-213:499-505 (byte-checked); CU-022:140 (byte-checked: `CALL "sha3_256" USING RL-PREIMAGE`) |
| `COMPUTE … = FUNCTION LENGTH-BYTES(…)` (705-706) | 6 prior-wave units |
| `PERFORM VARYING k, v IN <map>` (508, 602, 637) | 11 prior-wave units; documented surface capability |
| qualified `POOL-* OF POOL-DATUM` operands in COMPUTE/IF/CALL USING (e.g. 510, 903, 919) | CBL-12; CU-010:349-356 (byte-checked COMPUTE), CU-008:257-262 (byte-checked CALL USING) |
| wrapped `REJECT BECAUSE` / literal on continuation line (517-518 etc.) | CU-006/007/008/011 byte-checked |
| `WS-… USAGE DATA` scratch items (332-354) | CBL-21; prior-wave convention |
| fixed columns, no tabs, non-ASCII only in comment banners (29 lines) | mechanical sweep (awk/perl) clean; campaign-normal |
| no `SCRIPT-PURPOSE.` on the tagged LINKAGE (0 occurrences) | CBL-04/LD-C3 correct; purpose stated in the A1 header banner (line 8) with the TAG 1 declaration at :457 |
| lane token `w7-cu-0044-cabol` | CBL-30(2) unit-based convention |
| foreign-syntax sweep | zero hits in code for `txInfo.`, `->`, `==`, `&&`, `import`, `COPY`, `REMARKS`, `PROGRAM-ID`, `GO TO`, `STOP RUN`, `FUNCTION NOW`, `CURRENT-TIME` |

No invented syntax, no cross-language leakage, no pseudo-imports, no embedded UPLC.

## Class 1 — Fidelity: PASS (F-1 corrected; full fresh trace)

Every policy-bearing literal, branch, operator and state transition re-traced against
the source this session:

- **Redeemer dispatch:** PoolRedeemer tags 0/1[action]/2 (types.ak:58-62, read) →
  `WHEN CONSTR 0/1(WS-ACTION)/2` (486-491), WHEN OTHER rejects (CBL-14).
- **Authorizer selection:** GlobalSetting field order verified at types.ak:329-343
  (batchers 0, pool_fee_updater 1, fee_sharing_taker 2, pool_stake_key_updater 3,
  pool_dynamic_fee_updater 4, admin 5) → the artifact reads field 1 (UpdatePoolFee),
  field 4 (UpdateDynamicFee), field 3 (UpdatePoolStakeCredential) at 531-547 and field
  2 (WithdrawFeeSharing) at 559-561 — exactly the source's `when action is` map
  (pool_validator.ak:63-68, 112).
- **authorize_pool_license** (utils.ak:518-547, read line-exact): PAMSignature (:526,
  `list.has(extra_signatories, pkh)`) → `VALIDATE SIGNATURE OF` (581); PAMSpendScript
  (:528-540, `list.any` input at ScriptCredential) → `count-tx-inputs-at-script >= 1`
  (582-589); PAMWithdrawScript (:542-545, `dict.has_key(withdrawals,
  Inline(ScriptCredential(script_hash)))`) → withdrawals-key walk comparing the bare
  Constr-1 credential (597-616). PoolAuthorizationMethod tags 0/1/2 verified at
  types.ak:300-307. Credential-Script = Constr 1 [hash] verified in
  `src/cps/transform_v3_helpers.ml` (`construct_script_credential`, `VInt 1` tag).
  The source demonstrably wraps the key (`Inline(...)` at utils.ak:543); the banner's
  withdrawals-key disclosure (bare-Credential comparison, wrapper-wrapped keys never
  fire → fail-closed) is substantively accurate and honestly recorded.
- **Batching arm** (34-38): map walk with data-equals vs `POOL-STAKE-CRED OF
  POOL-DATUM` — shape-agnostic on both wire subtrees; amount unconsumed as in source.
- **has_only_pool_and_author** (pool_validation.ak:536-576, read): leg 1 (:543-556
  `expect [_]` after filter) → count == 1 (624-628), same verdict; leg 2 (:558-576)
  dropped, disclosed fail-open (LIMITATIONS:11).
- **Mint-zero** (84, 128 `value.is_zero`): entry census == 0, tightened direction
  disclosed (LIMITATIONS:12).
- **validate_update_pool_parameters** (pool_validation.ak:219-334, read in full):
  single output via get_single_pool_output (:438-452, read), NFT==1 on input
  (:244-249), value tie (:251) restated per-name with junk-asset disclosure,
  inline-only out-datum decode (:253-254), and the three action arms keep EXACTLY the
  source's field sets — UpdatePoolFee keeps stake/assets/liquidity+reserves/
  allow_dynamic_fee (:294-301), fees in [5,2000] (utils.ak:37,40 — read),
  fee-sharing None(tag 1)/Some n∈[1666,5000] (utils.ak:58,61 — read); the artifact's
  Some=Constr 0/Nothing=Constr 1 handling (831-847) matches the source's `when … None
  -> True | Some n -> validate`. UpdateDynamicFee keeps fields 0-8 only (:318-331).
  UpdatePoolStakeCredential keeps all ten (:332). Address ties: payment half
  census-pinned, stake half disclosed fail-open.
- **validate_withdraw_fee_sharing** (:349-422, read in full): single output
  (:362-371), whole datum per-field (:377-378), NFT==1 in (:379-384), expected-value
  legs (:409-421): expected out-A == reserve_a + 4500000 when A is ada (else
  reserve_a) — artifact 991-994 exact; expected out-B == reserve_b unconditionally —
  artifact 1001 (F-1 corrected, exact); LP conserved; ada conserved only when neither
  side is ada (1017-1029, exact restatement of the source's value.add arithmetic);
  NFT==1 on output.
- **LP name derivation** (utils.ak:95-107, read): sha3_256(sha3_256(pol_A++name_A) ++
  sha3_256(pol_B++name_B)), LP policy = authen policy — artifact 714-722 is an exact
  transcription; LP policy tie matches the source (pool_validation.ak:139).
- **Constants:** MSP x"4d5350" (utils.ak:23), MSGS 4d534753 (utils.ak:29),
  min_pool_ada 4500000 (utils.ak:63) — all read at cited lines.
- **Dropped rewarding validator** (141-391): banner records its full obligation set
  with accurate citations (apply_orders head :1268, recursive self-call :1694 —
  grep-pinned; state tie pool_validator.ak:281-294; routing verdict :379-387; the
  10-minute time approximation utils.ak:482-494 — read); total-reject posture via the
  boundary decode; CBL-28 net-acceptance paragraph in the banner (:269-282).
- **Purpose never swapped:** dual-purpose source (Spend + WithdrawFrom) rendered to
  the expressible purpose (SPENDING-INFO TAG 1, the one purpose declaration per
  LD-C3); header token records both source purposes; the rewarding sibling's drop is
  recorded at length (banner 39-69, LIMITATIONS:9). Per the round's review law the
  unit's five-language posture divergence is a controller reconciliation item, not a
  per-cell defect.

## Class 3 — Idiomaticity: two non-blocking comment-citation nits

- **F-2' (new to this round's fresh eyes; pre-existing, unflagged in r1):** banner:140
  and banner:576 cite `transform_v3_helpers.ml:137-147` for Credential-Script = Constr
  1 [hash]; the function `construct_script_credential` spans :140-148
  (`grep -n construct_script_credential` → `140:` — verified at BOTH working tree and
  base commit 2c2700dcc via `git show`). Off by 3 lines at the head. Same kind as
  round-1's F-2 (comment-citation span nit inside a disclosure note) — same grading:
  non-blocking. Exact correction: read `transform_v3_helpers.ml:140-148`.
- **F-3 (placement nit, not blocking):** CBL-28's letter says every LIMITATIONS
  language section must state the net acceptance relation; the LIMITATIONS cabol
  entry list (LIMITATIONS.md:9-23) carries per-entry directions but no explicit
  net-relation sentence — the sentence lives in the artifact banner (:269-282, labeled
  "Net acceptance relation (CBL-28)", ending "Neither uniformly weaker nor stronger
  than the source."), where round 1 also located and accepted it. Substance fully
  disclosed in two places; under L-5 this is not serious enough to block acceptance.
  Optional controller cleanup: add the sentence to the LIMITATIONS cabol section (a
  controller-assembled file — no artifact change required).

No other idiomaticity findings: the artifact reads like the canonical set (four
divisions CBL-01, verb-noun paragraphs CBL-20, WS- scratch CBL-21, PIC conventions
CBL-22 — X(28) hashes, X(32) digests, S9(18) COMP-5 quantities, x"" hex literals;
single top-paragraph ACCEPT matching CU-005/CU-110; distinct REJECT reasons per policy
leg; numbered policy-step comments CBL-23; area A/B columns per CBL-02).

## Class 4 — Honesty: PASS

Every testable SOURCE.md/LIMITATIONS.md cabol claim audited against reality:

- All THIRTEEN LIMITATIONS cabol entries verified against the source at their cited
  lines, including the new round-2 entry (LIMITATIONS:16): `pool_validation.ak:396-403`
  (A-side ada branch — literal), `:404-405` (raw B — literal), `141-157`
  (get_batching_pool asymmetry — literal), `factory_validator.ak:35` and
  `authen_minting_policy.ak:66` (both literally `expect utils.sorted_asset(asset_a,
  asset_b)` — sed-verified), and sorted_asset's empty-policy-first ordering
  (utils.ak:65-75 — read; `"" <` any 28-byte policy bytewise, so factory-created pools
  put ada at asset_a when present).
- The withdrawals-key, settings NFT (:48-52 gate — literal), leg-2 credential scan,
  mint census, address-stake-half, junk-asset, datum-arity, arithmetic-width and
  placeholder-posture disclosures are each accurate and direction-stated; the find_input
  "subsumed by the boundary" reading is a correct account.
- Same-wave marking discipline verified against `waves/W7-makeup-selection.md`:
  CU-043/083/115/128 are all W7 rows (rows 43, 47, 49, 52) and are marked same-wave in
  the banner; the load-bearing idiom cites (CU-004/007/008/010/014/016/022/027/028/
  037/051/055/084/086/104/116/213/225) resolve to prior-wave artifacts — CU-084:50/67,
  CU-007:231, CU-014:203-204, CU-022:140, CU-213:499-505, CU-010:349-356, CU-008:257-262
  all byte-checked this session.
- No fabricated verification data: VERIFICATION.md's cabol record (exit 1,
  parse-rejected-route-prelock) reproduces exactly on the current bytes modulo the
  anticipated one-line shift (my diagnostic 422:36 vs recorded 421:36); the "no
  parse/build run per work order" claims concern the authoring lane and are consistent
  with VERIFICATION.md being the controller's verification record ("the controller
  verifies", banner:302).
- The banner's corrected B-side sentence (:183-185) is now an accurate statement of
  the source; the correction history is disclosed in LIMITATIONS:16.

## Class 5 — License/provenance: PASS

Header (artifact:1-12) carries unit id, corpus row CC-0044, repo, pinned commit,
source path, source sha256, license `GPL-3.0-only`, purpose, base commit, date, lane,
reviewer — all matching the ask's row data and my own hash runs. Reviewer token
`queued` + prose is correct for an unaccepted artifact at this round (CBL-30(1); the
ask confirms the convention). The W7 user-ruling license promotion is disclosed in
banner (:26-29) and LIMITATIONS (:23); `waves/W7-makeup-selection.md` row 44 confirms
"GPLv3 — exception" — the disclosure is adequate and the underlying license question
is the user's settled ruling, not re-litigated here. SOURCE.md fields match reality;
the post-review ledger recording is the controller's write after this dossier.

## Checks run (all this session, from the repo root)

1. `shasum -a 256` on artifact, corpus source, LOCK, AUTH HTML, and the three unit
   companions (see SHA256SUMS) — all match the ask/style-guide pins.
2. Full read: `pool_validator.ak` (391 lines), `utils.ak` (592 lines),
   `pool_validation.ak` (1-577, all validator helpers); targeted reads: `types.ak`
   (Asset 20-23, PoolDatum 28-50, UpdatePoolParametersAction 52-56, PoolRedeemer
   58-62, PoolState 325-326, PoolAuthorizationMethod 300-307, GlobalSetting 329-343),
   `order_validation.ak` (function boundaries + 1100-1190, 1685-1700),
   `factory_validator.ak:25-45`, `authen_minting_policy.ak:55-75`.
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1,
   `[CABOL-SYNTAX-ERROR] …:422:36` + `Unknown keyword '0'` (A6 reproduction).
4. Compiler-registry grep for all 12 CALL names (src/cps/*) — all present.
5. `src/parser/parser.mly:440-471` read (map_of_clause/map_type) — MAP-OF both
   directions grammar-legal; file verified identical to base commit.
6. `src/common/plutus_v3.ml:10-45,164-190` read — TxInfo layout / map typing
   verified; file identical to base commit.
7. `src/cps/transform_v3_helpers.ml:130-150` read + `construct_script_credential`
   grep-pinned at HEAD and at base 2c2700dcc (`git show`).
8. Precedent greps across `examples/corpus-idiomatic/cardano-2026-08-29/` with all 27
   W7 units excluded (W7-makeup-selection.md): counts and byte-checks in the class-2/4
   tables.
9. Mechanical layout sweep (awk/perl): fixed columns clean (cols 1-6 blank; col-8
   starts only on division/section/level-01 lines), no tabs, non-ASCII confined to
   comment banners (29 lines), foreign-token sweep empty, `SCRIPT-PURPOSE` absent,
   1038 lines / 48715 bytes.
10. `git log --oneline -1 2c2700dcc` (base exists); `git diff --stat 2c2700dcc --
    <registry files>` (plutus_v3.ml/parser.mly/ast.ml unchanged; cps transform files
    changed — helper re-pinned at base to confirm the cited span).
11. W7 membership check (waves/W7-makeup-selection.md full row list) for the
    same-wave-marking audit.

## What I did NOT check

- Runtime semantics of the CALL probes and byte-buffer padding in the LP-name
  derivation (e.g. whether PIC X(60) buffers hash exactly `policy ++ name` when the
  name is shorter than 32) — unexecutable pending the locked route; judged out of A3
  scope (the idiom is CU-213-accepted). Same scope note as round 1.
- The unit's four sibling-language artifacts (.pascard/.abas/.karda/.clog) — separate
  cells; only their SOURCE.md purpose claims were read for the reconciliation note.
- The translator self-report (not in repo; per bias control not reconstructed).
- Upstream license texts beyond the row value + the W7 selection doc ruling (user
  ruling of 2026-09-30 governs; the cardalog lane's LICENSE.md/aiken.toml note was
  not re-derived for this cell).
- The exact wire tag of the Aiken `Inline`/StakingHash wrapper — not pinned in-repo
  (plutus_v3.ml names the key type only); the artifact's disclosed uncertainty
  (fail-closed direction) stands.
- The campaign ledgers' post-review recording (review-log.jsonl etc.) — controller
  write after this review; I did not touch them.
- No builds: `dune`/`make` not run (ask prohibition); the prebuilt
  `_build/install/default/bin/cabol` binary was used read-only for the parse gate only.

## Verdict restated

**ACCEPT** — accepted-pending-route per A6, FINAL at this round. Both round-1
corrections applied exactly (F-1 in all three parts, F-2 verbatim); the fresh
six-class pass holds with zero blocking findings; a6_confirmed = true (all forms
authority-sanctioned; parse failure reproduced at 422:36 and logged). The two recorded
class-3 nits (helper-span citation 137-147 → 140-148; CBL-28 net-relation sentence
placement banner-vs-LIMITATIONS) and the stale recorded diagnostic line number
(421:36, anticipated shift) are controller-optional cleanups, not blockers.
