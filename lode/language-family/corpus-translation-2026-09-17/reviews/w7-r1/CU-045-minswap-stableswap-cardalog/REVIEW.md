# W7 r1 senior review — CU-045-minswap-stableswap x cardalog

**VERDICT: ACCEPT** (accepted-pending-route per A6: a6_confirmed = true and the
pre-lock `check` route rejects the locked forms).

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30 (review executed 2026-10-02).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Round: W7 review round 1 (campaign plan T-21). Reviewer is not the author.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.clog`
  (297 lines; 259 comment lines + 21 directive/fact lines + blanks).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`,
  six classes scored below with evidence.

## 1. Fidelity (blocking) — PASS

The pinned source `validators/pool_validator.ak` (1199 lines) was read IN FULL this
session; its sha256 was recomputed and matches (see checks). The artifact's posture
is whole-policy CLG-17(b) reject-all: entry declaration + PoolRedeemer tag-fact
ladder, no clause for `stableswap_pool/1`. Under that posture the fidelity test is
whether every policy-bearing literal, branch, operator and state transition of the
source is traceable in the artifact's records — and whether the one rendered class
of literals (constructor tags) is correct.

- **Tags correct.** `pool_apply_tag(0). pool_withdraw_admin_fee_tag(1).
  pool_update_amp_or_stake_credential_tag(2).` (`.clog:283-285`) match the
  declaration order of `PoolRedeemer` in
  `lib/stableswap/types.ak:52-56` (ApplyPool, WithdrawAdminFee,
  UpdateAmpOrStakeCredential — read and verified this session). The OrderStep
  ladder recorded in the header (Exchange 0 … WithdrawOneCoin 4) matches
  `types.ak:23-29`. No other literal is rendered; no hex, key hash, policy id or
  fee constant is fabricated (code scan below — the only code literals are 0/1/2).
- **Branch census complete and line-accurate.** Every source leg is mapped with a
  line citation in the header census (`.clog:14-107` and gap list `.clog:109-163`),
  and every citation I checked resolves exactly: ApplyPool's single-pool-output
  filter `:95-102`, single-pool-input payment-credential filter `:107-116`,
  inline-or-dict datum decode `:118-122`, NFT-on-both-values `:142-143`,
  `check_pool_value` `:145`/`:1171-1189`, amp/order_hash invariance `:148-149`,
  batcher-at-`license_idx` `:151-154`, license deadline window `:156-165`
  (the header's interval `[end_valid_time_range, start + maximum_deadline_range]`
  matches the source's `license_deadline >= end_valid_time_range` and
  `<= start_valid_time_range + maximum_deadline_range`), order-input
  script-credential filter `:166-178`, foldl re-ordering `:184-189`, user-output
  filter `:190-197`, uniqueness/length battery `:199-209`, per-asset value
  balances `:210-225`, `apply_orders` `:226-239`/`:454-616`, pool-state equality
  `:246-252`, mint == LP delta `:253-254`; WithdrawAdminFee `:275-276`, `:280-284`,
  `dict.size(redeemers) == 1` `:310`, NFT `:312-313`, value shape `:315`, whole-datum
  equality `:317`, `value_balances_out == pool_in_balances` `:319`, admin-fee
  difference `:324-329`, exact withdrawal `:330-340`, admin token `:341-348`,
  no-mint `:350`; UpdateAmpOrStakeCredential `:374-382`, `:386-390`, `:412`,
  `:414-415`, `:417`, `:419-423`, `:424-441`, `:442-448`, `:450`; the five order
  engines `:517-598` over `:618-1161`; helpers `find_posix_time_range :1163-1167`
  (Finite on BOTH bounds — verified), `check_pool_value :1171-1189`,
  `find_license_deadline :1191-1198`. Nothing policy-bearing in the source is
  unaccounted for; nothing rendered is silently simplified (nothing is rendered
  partially at all).
- **Purpose never swapped.** Source `:27` `expect Spend(pool_ref) = purpose`; the
  header records `purpose: spending` (`.clog:8`) and the would-be head is
  `spending_script(_TxOutRef, just(pool_datum(...)))` (`.clog:291-295`), whose four
  fields match `PoolDatum` in source field order (`types.ak:45-50`: balances,
  total_liquidity, amp, order_hash — verified).
- **Subject selection disclosed.** The pinned file defines exactly one validator
  (`validate_pool :19-60`); the repo's `lp_minting_policy.ak` (minting) and
  `order_validator.ak` (spending) exist in the pinned tree (listed this session)
  and are disclosed as out-of-path, not dropped legs (`.clog:96-107`,
  LIMITATIONS.md:106). No dual-purpose purpose-split judgment is needed.
- **State transitions.** ApplyPool's recomputed-pool-state equality, WAF's
  datum-preservation + exact-fee-withdrawal, and UpdateAmp's only-amp-may-move
  invariant are each recorded in the census above; the "amp unconstrained as in
  source" nuance is not even needed here (nothing is rendered).

## 2. Surface legality (blocking) — PASS

Every code-position form is sanctioned; route rejection is the expected locked-
surface evidence, not a defect.

- Complete code inventory of the artifact (non-comment lines, `.clog:260-285`):
  `:- module/2` with export list (fixture `test/family/locked_fc01/family_vesting_claim.clog:1`),
  `:- use_module(cardano_plutus_v3).` (fixture:2), `:- use_module(pool_datum_v1).`
  (per-contract datum module, fixture:3 pattern; stand-in named per the accepted
  CU-019/CU-025/CU-044/CU-110 practice and disclosed at `.clog:222` +
  LIMITATIONS.md:104), `:- plutus(v3).` (fixture:5),
  `:- export_validator(stableswap_pool/1).` (fixture:6), nine LD-D3 directive
  declarations (`:- predicate/1`, `:- argument/3`, `:- determinism/2` —
  authority-sanctioned supplemental forms per style guide CLG-12 and Phase 8
  LD-D3 "Typed Prolog declarations keep modes and determinism separate"), and
  three ground integer tag facts (CLG-08 tag-fact idiom; pilot CU-017
  `.clog:52-54` and CU-037 `:104-106` use the identical declaration spelling).
- No `traversal_bound/2` — justified, not dropped silently: no clause calls
  `tx_signer/2` (the source authorizes by tokens, not signatories — verified: the
  source never reads signatories), and unused bounds are located errors
  (CLG-13/LD-D2). Disclosed at `.clog:224-226` and LIMITATIONS.md:102.
- No invented syntax, no cross-language leakage: code-line scan found zero
  occurrences of foreign forms (`PIC`, `PaymentKeyHash(`, `DIM`, `:=`, `fn `,
  `let `, `expect `, aiken `when ... is`) in code positions; zero tabs; zero
  non-ASCII bytes. Percent comments only (CLG-01).
- Entry with no clause is the sanctioned reject-all form: CLG-17 "reject-all as
  the entry relation with a tag-fact ladder and no satisfying clause"; authority
  LD-D1 "export_validator/1 ... requires one input with semidet success: a
  solution accepts; no solution rejects". Same-wave siblings CU-043/CU-044/CU-128
  carry the identical shape; prior-wave CU-110 (W4) and the pilot CU-017 leg
  pattern establish the line.
- License disclosure (W7 user-ruling promotion): header `license: GPL-3.0-only`
  verbatim as the row/work order pins (`.clog:7`); the pinned tree's conflicting
  sibling facts are disclosed accurately — LICENSE.md head is "GNU GENERAL PUBLIC
  LICENSE / Version 3, 29 June 2007", `aiken.toml:3` is `license = "Apache-2.0"`,
  `.corpus-provenance.json` lists `license_files: ["LICENSE.md"]` (all three read
  this session). Per the ask, the underlying license question was settled by the
  user on 2026-09-30; the disclosure is judged and is complete and truthful.
- Unit-level posture divergence (cabol partially expressive vs cardalog/pascard/
  adabasic/karda fail-closed) is a per-surface capability difference, each
  language's record stating its own net relation; recorded here as a
  reconciliation observation, not a per-cell defect (per the ask).

## 3. Idiomaticity (quality) — one minor finding

- **I-1 (minor, non-blocking): CLG-12 note placement.** CLG-12 requires the
  "authority-sanctioned supplemental forms, not fixture-attested" note "in
  LIMITATIONS.md when used" the LD-D3 directives appear. The artifact carries the
  note in its own header (`.clog:231-234`: "The LD-D3
  predicate/argument/determinism declarations are authority-sanctioned
  supplemental forms, not fixture-attested (CLG-12)"), but the cardalog section
  of LIMITATIONS.md (lines 87-109) has no equivalent sentence. The accepted pilot
  precedent placed it in LIMITATIONS.md (CU-017 LIMITATIONS.md:40: "the CLG-12
  `predicate/argument/determinism` directive forms used for the new relations are
  authority-sanctioned supplemental forms, also not fixture-attested"). The
  disclosure's substance is fully served by the header note, so this is a
  documentation-placement deviation, not a hidden gap; exact correction (a
  one-line controller documentation fix, in the vein of the recorded pascard
  r1 controller_fix in VERIFICATION.md:23-26): add to LIMITATIONS.md cardalog
  section — "The LD-D3 predicate/argument/determinism declarations are
  authority-sanctioned supplemental forms, not fixture-attested (CLG-12)."
- Everything else is idiomatic and convention-consistent: module name
  `cu045_minswap_stableswap` (unit snake id, CLG-14; matches `cu044_minswap_dex_v2`
  sibling form), policy-descriptive entry `stableswap_pool/1`, lane id
  `w7-cu-0045-cardalog` (CLG-19.2), header provenance block complete and first
  (CLG-01/A1), no aggregate/negation/cut/ITE/disjunction/recursion anywhere
  (CLG-11/CLG-15 — verified by code scan), no CLG-16 time pin taken with the
  correct reason (the license fence needs the unattested upper validity bound;
  only `tx_validity_start/2` is attested, CLG-07).

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header was
audited; none failed, none overstated.

- Source sha256: recomputed this session, matches the pinned value (command
  below). The header's "recomputed this session ... matches" claim is true.
- Sibling-file citations: `types.ak` (PoolParams ten fields :58-69; PoolRedeemer
  :52-56; OrderDatum six fields :31-38; PoolDatum :45-50; OrderStep :23-29),
  `utils.ak` (`bytearray_to_int` :36-64 with sign and non-digit `fail` arms;
  `zip_with` :74-93; `verify_positive_ints` :125-127; `verify_non_negative_amounts`
  :146-150; `compare_list_with` :171-188; `list_at_index`/`_step` :214-234;
  `compare_list_length` :301-314; `is_list_unique`/`contains_element` :350-363;
  `must_find_script_datum` :382-393) and `pool_utils.ak` (`do_d_converging` :4-27,
  `do_get_y_converging` :45-59, both called with literal 255 at :36/:93/:127;
  `get_d`/`get_d_mem`/`get_y`/`get_y_d` inside :29-128) — all read this session,
  all citations exact.
- License-fact claims: verified as in §2; "recorded as found, not reconciled" is
  accurate.
- Net-acceptance claim ("strictly STRONGER; empty acceptance set; must not be
  deployed in the source's place", `.clog:179-190`, LIMITATIONS.md:89): true by
  construction — the code scan confirms no clause for `stableswap_pool/1` exists,
  so the relation has zero solutions and every context rejects.
- "No tx_signer goal or traversal_bound" (LIMITATIONS.md:102): true — no such
  goal appears in the code.
- "Per the work order this lane ran no builds, parsers, or compilers"
  (`.clog:257-258`, LIMITATIONS.md:105) is consistent with VERIFICATION.md's
  cardalog block being the controller's run (its preamble is controller-voiced);
  no attribution conflict.
- The controller-assembled SOURCE.md/LIMITATIONS.md framing ("assembled by the
  controller from the authoring lanes' self-reports") was treated per bias
  control: nothing was credited as proof; everything credited above was verified
  directly. The "5/5 provenance_ok" controller claim about other lanes was
  neither verified nor credited (out of this cell's scope).

## 5. License / provenance (blocking) — PASS

Header carries all required tokens: unit id (`.clog:1`), corpus row CC-0045
(`.clog:2`), repo (`.clog:3`), pin `0f093d57f158572437f7fb02b967672508867a19`
(`.clog:4`), path `validators/pool_validator.ak` (`.clog:5`), source sha256
`.clog:6` (recomputed, matches), license `GPL-3.0-only` (`.clog:7`), base commit
`2c2700dcc...` (`.clog:9`), date 2026-09-30 (`.clog:10`), lane
`w7-cu-0045-cardalog` (`.clog:11`), purpose spending (`.clog:8`). Reviewer field
reads `queued` (`.clog:12`) — correct for a first-round artifact (the
queued-plus-reviewer-id form is only for artifacts already through an earlier
round). SOURCE.md mirrors the same facts and the W7 promotion disclosure.

## 6. Parse evidence (blocking) — PASS, reproduced

VERIFICATION.md (cardalog section, lines 42-47) records command
`dune exec cardalog -- check <artifact>` (via `_build/install/default/bin/cardalog`),
exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
`cardalog check: CLOG-LC2-E-PARSE: <path>:260:37-260:37: invalid char`.

My own reproduction, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap/CU-045-minswap-stableswap.clog:260:37-260:37: invalid character '['
EXIT=1
```

Exit code, error code, file, and span match exactly. The recorded text
"invalid char" is a prefix truncation of the actual message "invalid character
'['" — the same truncated form the review ask itself specifies as the expected
record, so the record is compliant; the full text is logged here. Column 37 of
line 260 was confirmed to be the `[` of the module export list — i.e. the
rejection is caused by the locked `module/2` export-list form itself, the same
failure class the locked fixture suffers at 1:33 per HARNESS.md baseline
2026-09-22 (quoted in style guide CLG-02 stratum note). This is A6 evidence,
not a defect.

## A6 determination

**a6_confirmed = true.** (1) Every locked-surface form the artifact uses is
authority-sanctioned: the six fixture skeleton directives (module/use_module x2/
plutus/export_validator), the LD-D3 directive triple (CLG-12 authority-sanctioned
supplemental), and ground integer tag facts (CLG-08); the conditional
traversal_bound is correctly absent with the LD-D2 reason recorded. (2) The parse
failure is reproduced and logged above, with its cause confirmed to be the locked
form, not invented syntax. Verdict is therefore ACCEPT recorded as
accepted-pending-route.

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact and the pinned corpus source — artifact
   `ac20a4e8c3fb2e93f6080d7d6a908320b3eb31b52baa3f58b410fb01cd6373e8` (matches ask),
   source `3ca2f971829a569cf4a938fb8ea999433083ba910cbfd957d1c1979a127715dc`
   (matches ask and `.clog:6`).
2. Full read of `validators/pool_validator.ak` (1199 lines) and of the artifact
   `.clog` (297 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
3. Read of `lib/stableswap/types.ak`, `lib/stableswap/utils.ak`,
   `lib/stableswap/pool_utils.ak` (pinned snapshot) — all cited line ranges and
   declaration orders verified (evidence in §1/§4).
4. `head` of `LICENSE.md` (GPLv3), `aiken.toml` lines 1-6 (line 3 Apache-2.0),
   `cat .corpus-provenance.json` (license_files [LICENSE.md]) — license-conflict
   disclosure verified.
5. `_build/install/default/bin/cardalog check <artifact>` from the repo root —
   exit 1, `CLOG-LC2-E-PARSE ... :260:37-260:37: invalid character '['` (full
   output in §6).
6. Code-line scan of the artifact: complete non-comment inventory (21 lines,
   `.clog:260-285`), tab scan (none), non-ASCII scan (none), foreign-form grep in
   code positions (none), `awk` confirmation that line 260 column 37 is `[`.
7. Style-authority reads: `sections/cardalog.md` (all CLG rules cited above),
   `test/family/locked_fc01/family_vesting_claim.clog` (20 lines), Phase 8
   authority `PHASE8-DESIGN-ACTIONS.html` LD-D1..D4 text extracted (LD-D1
   "a solution accepts; no solution rejects"; LD-D3 declarations; LD-D4
   never-unify rule; FAM-2 pkh table).
8. Precedent reads: CU-044 `.clog` (same convention, same-wave sibling),
   CU-017 `.clog:36-43` + LIMITATIONS.md:40 and CU-037 `.clog:104-111` (LD-D3
   spelling precedent), lane/date/reviewer headers of CU-110 (W4), CU-128/CU-043
   (W7 siblings).

## What I did NOT check

- The other four language cells of this unit (cabol/pascard/adabasic/karda
  artifacts and their route commands) — out of scope for this cardalog review;
  their VERIFICATION.md blocks were read but not re-run.
- The controller's "5/5 provenance_ok" claim and coverage/units ledgers — not
  verified, not credited (bias control).
- The corpus manifest row's own license/purpose columns first-hand — no manifest
  path was given in the ask; row facts (CC-0045, GPL-3.0-only, category) are
  taken from the ask and the disclosure judged, per the ask's W7 instruction.
- No corpus code was executed (hard law); no dune build/make was run (hard law);
  no file outside this dossier was written.
- The same-wave sibling reviews (CU-043/CU-044 dossiers in w7-r1/) were NOT read,
  to avoid cross-reviewer contamination; precedent was taken only from artifacts
  and the style authorities.
- Behavior of the cardalog checker beyond the first diagnostic (it stops at the
  first locked form; forms after line 260 were sanctioned by manual inventory,
  not by the route — inherent to the A6 pre-lock regime).
