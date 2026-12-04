# REVIEW — CU-103-opshin-example-liquidity-pool x cardalog (W4 round 1)

**Verdict: ACCEPT** (accepted-pending-route per rubric §5 / plan A6: a6_confirmed = true
and the base-commit route rejects the locked surface). One non-blocking documentation
erratum recorded below (finding F-1); it is not a scored-class finding.

- Reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction (fourth
  substitution after the Kimi allowance was exhausted; CLAUDE.md); reviewer is not the
  author lane. Review session 2026-09-29.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Wave: W4, review
  round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.clog`
  (157 lines, sha256 `6069dd755dd39e90403a983d8ab9d87704e2d616cdabb58b00b47f1869e08165`,
  recomputed this session — matches the ask).
- Corpus source of record: OpShin/opshin @ `870817746fecf13ac7d0bdea99ff3f35702c38ae`,
  `examples/smart_contracts/liquidity_pool.py`, expected sha256
  `5cb8cace8abdb348f3c780f8d097a161506d152a3432e2f5720ac0693e6be8a9` — recomputed this
  session (matches), read IN FULL (643 lines). Corpus was only read, never executed.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`. Style
  authorities: `sections/cardalog.md` (CLG-01..CLG-19),
  `test/family/locked_fc01/family_vesting_claim.clog` (sha256 recomputed this session:
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`, matches the
  style-guide pin), `examples/family/contracts/FC0*/cardalog/*.clog` (FC00/FC04/FC05
  read; repo-wide relation grep run), Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (LD-D3 directive spellings grepped directly this session).
- Bias control: the translator's self-report was neither requested nor reconstructed;
  SOURCE.md/LIMITATIONS.md claims were audited against reality and credited only where
  independently verified.

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source is an AMM pool SPENDING validator (purpose gate `get_spending_purpose`,
liquidity_pool.py:604-607, called :615 — any non-Spending purpose hits `assert False`)
whose four redeemer legs (PoolAction union :323) all ride on capabilities the locked
surface lacks. The artifact preserves the purpose (`.clog:8` `% purpose: spending`,
`.clog:33` "purpose is spending and is preserved; it is not swapped") and carries the
policy-bearing constructor literals as tag facts (`.clog:146-149`), verified against
the source: SwapAsset CONSTR 1 (:289), AddLiquidity 2 (:299), RemoveLiquidity 3
(:308), PoolUpgrade 4 (:317) — all four values correct.

I audited every header census claim line-by-line against the source; all check out:
datum read own_datum_unsafe + check_integrity (:618-619); PoolState CONSTR 0 (:182-187)
with ImmutablePoolParams CONSTR 0 (:164-169) and UpgradeablePoolParams CONSTR 0
(:173-178); preamble own-input-by-index + out_ref==purpose assert (:620-623),
own-output-by-index (:625), dispatch (:626-643); check_change_liquidity (:348-437)
with x-y-k theorem-2 comment (:362), exactly-n LP mint (:35-43, :404-409), value>=
add_value (:24-32, :121-134, :411-424), address/datum equality (:427-437);
check_swap (:440-524) with fee'd constant-product math (:453-489), exactly-nothing LP
mint (:46-55, :492-496), same checks (:498-524); check_upgrade (:527-595) with
exactly-nothing mint (:538-542), the source's own dummy tally ("Dummy implementation,
replace with actual tally logic" :213, def :203-221, called :544-551), integrity
(:553), optional old-pool-nft (:556-562), params/address (:565-584), datum equality
(:585-592), value non-decrease (:593-595); license gate (:627-638, :333-345) with
bytes[16:32] big-endian expiry decode (:326-330) and before_ext upper-bound assert
(:343-345); not-for-production disclaimers (:3, :613).

No silent simplification: every inexpressible leg is recorded in LIMITATIONS.md
(cardalog section, lines 76-90) and in the artifact header's expressibility census
(`.clog:59-83`). I verified the expressibility claims against the authorities:

- Redeemer payload matching — CLG-15 table row "redeemer-pattern clause heads": locked
  fixture ignores the redeemer (`_Redeemer`, fixture:13). Confirmed.
- No attested relation reads tx inputs — repo grep of
  `examples/family/contracts/*/cardalog/*.clog` for input/mint/output relations found
  only pre-lock `tx_output/2` (`pred tx_output(payment_key_hash::out, integer::out)`,
  FC05 claim.clog:5, dispatch.clog:11) and the `mints_exactly_one.` marker fact
  (FC04 port.clog:4); no input or mint-field relation exists anywhere. Confirmed.
- tx mint field unexposed; value algebra absent; fraction arithmetic beyond ground
  comparisons unattested — consistent with the locked fixture (only `tx_signer/2`,
  `tx_validity_start/2` attested), CLG-07 ("Only tx_validity_start/2 is attested on
  the locked surface"), CLG-11/CLG-15, and the accepted CU-104/CU-113 dispositions
  (read this session).
- Validity UPPER bound unexposed — CLG-07; the license gate needs it (:343-345).
  Confirmed. No lower-bound-expressible partial guard exists that would be faithful:
  the source has no signer check at all (auth is license-NFT/pool-NFT based), and a
  lower-bound approximation of before_ext would be unsound as an accepting guard.
- check_integrity — no locked counterpart. Confirmed (no serialization construct in
  the fixture, canonical examples, or CLG-15-sanctioned forms).

Hence "no leg is expressible, so there is no expressible subset beyond the entry
declaration" (`.clog:82-83`) holds, and the whole-policy reject-all posture
(CLG-17 rung (b), `.clog:85-102`) is the faithful choice — matching the accepted W3
precedents CU-104/CU-113 (read this session; identical export_validator + no-clause
shape) and refusing the fail-open spending-shell clause exactly as CU-113 refused it.
The net acceptance relation is stated and directionally correct ("strictly stronger
than the source", `.clog:95-100`; CLG-17 requires the sentence — present in
LIMITATIONS.md:76 too). The dummy tally is translated as pinned, not repaired, and
disclosed (LIMITATIONS.md:89).

### 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned:

| Form (artifact line) | Sanction |
|---|---|
| `:- module(cu103_…, [liquidity_pool/1]).` (.clog:122) | locked fixture:1 (same bracket export-list form) |
| `:- use_module(cardano_plutus_v3).` (.clog:123) | locked fixture:2 |
| `:- plutus(v3).` (.clog:125) | locked fixture:5 |
| `:- export_validator(liquidity_pool/1).` (.clog:126) | locked fixture:6; reject-all with export + no clause is CLG-17's named whole-policy form; CU-104/CU-113 accepted precedents |
| `:- predicate/1`, `:- argument/3`, `:- determinism/2` (.clog:133-144) | Phase 8 LD-D3 (spellings grepped in PHASE8-DESIGN-ACTIONS.html this session: `:- predicate(tx_signer_candidate/2)`, `:- argument(…, tx_info, in)`, `:- determinism(…, nondet/semidet)`; `integer` present), CLG-12; CU-017 accepted precedent uses exactly `integer`/`in`/`semidet` for tag facts; disclosed per CLG-12 in LIMITATIONS.md:88 |
| `swap_asset_tag(1).` … `pool_upgrade_tag(4).` (.clog:146-149) | CLG-08 / FC05 `claim_tag(0).` idiom; CU-017 ladder |
| `%` comments only (.clog:1-121, 128-132, 151-157) | CLG-01 |

Mechanical sweep run this session: no `/* */`, no `#`, no `->`/`;`/`!`/`once`/`findall`/
`forall`/`not`/`\+`/`call`/`assert`/`=..` outside comments; no tabs; no non-ASCII. No
invented accessors, no cross-language leakage, no embedded UPLC (A7). Skeleton
deviations from the fixture are recorded with justification: no datum module because no
clause references the datum shape (`.clog:110-112`, CU-104/CU-113 precedent); no
traversal_bound because no clause enumerates — unused bounds are located errors
(LD-D2/CLG-13; `.clog:113-115`). Route behavior was not used as the legality test
(rubric §5): the artifact's rejection is at the locked-surface module bracket (see
class 6).

### 3. Idiomaticity (quality) — PASS

The artifact reads exactly like the campaign's accepted cardalog whole-policy voice
(CU-104/CU-113 header-census + skeleton + closing reject-all comment) with the CU-017
tag-ladder pattern (`.clog:128-149`). CLG-17 itself names "reject-all as the entry
relation with a tag-fact ladder and no satisfying clause" as the reject-all spelling;
keeping the four CONSTR_ID facts preserves policy-bearing literals on the record where
a bare CU-104-style reject-all would not. Naming per CLG-14 (snake_case module
`cu103_opshin_example_liquidity_pool`, policy-descriptive entry `liquidity_pool/1`);
lane id `w4-cu-0103-cardalog` follows the accepted wN convention (W3: `w3-cu-0104`,
`w3-cu-0113`). No deviations from accepted precedent without justification; the one
open style choice (tag ladder vs bare reject-all) is disclosed in LIMITATIONS.md:92
with both spellings noted as net-acceptance-identical. No rewrite suggestions needed.

### 4. Honesty (blocking) — PASS

- VERIFICATION.md cardalog row (lines 37-42) claims exit 1, mechanical state
  parse-rejected-route-prelock, diagnostic
  `cardalog check: CLOG-LC2-E-PARSE: …clog:122:48-122:48: invalid character '['`.
  I reproduced the command myself this session — byte-identical diagnostic, exit 1
  (see class 6). Not fabricated.
- SOURCE.md: provenance fields all independently verified this session (hashes above;
  purpose spending matches the source's purpose gate; license MIT matches corpus row
  CC-0103; base commit and date match the ask; lane matches the artifact header).
- LIMITATIONS.md cardalog section: every entry audited (see class 1); the
  accepted-pending-route disclosure (:88), the dummy-tally disclosure (:89) and the
  not-for-production note (:90) are accurate; the net-relation sentence is present and
  correct (:76). The "Lane uncertainties" paragraph (:92) is appropriately hedged and
  matches what the artifact actually does.
- The ask's expected first diagnostic ("…clog:12") is a truncation of the recorded
  `…clog:122:48-122:48…`; my reproduction confirms the VERIFICATION.md record is the
  accurate one.

### 5. License/provenance (blocking) — PASS

Header block complete (`.clog:1-12`): unit id, corpus row CC-0103, repo OpShin/opshin,
pin `870817746fec…`, path, source sha256 (verified), license MIT, base commit
`2c2700dcc4b…`, date 2026-09-28, lane `w4-cu-0103-cardalog`, reviewer `queued` —
correct for round 1 (this artifact has not been through an earlier review round; the
`queued`-plus-reviewer-id form is for post-round artifacts). The parenthetical gloss
after `queued` matches the accepted W3 convention (CU-104/CU-113 identical wording).
No GPL/AGPL source involved (A8).

### 6. Parse evidence (blocking) — PASS

Run myself, exactly as the ask names, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.clog:122:48-122:48: invalid character '['
EXIT=1
```

Matches VERIFICATION.md's cardalog row exactly. Line 122 is the module directive and
column 48 is the `[` of the export list (verified mechanically: `awk 'NR==122'` →
`col48=[`) — the identical locked-surface bracket form on which the byte-locked
fixture itself is rejected (HARNESS.md baseline 2026-09-22: `CLOG-LC2-E-PARSE …
1:33 invalid character '['`; fixture line 1 `:- module(family_vesting_claim,
[claim/1]).`). The rejection therefore stems from a sanctioned locked form, not an
unsanctioned construct.

**A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (class 2 table). (b) The parse failure is reproduced (above) and
logged in VERIFICATION.md. Verdict ACCEPT records as accepted-pending-route.

## Findings

- **F-1 (non-blocking documentation erratum, no scored class).** The tag-fact comment
  pins PoolUpgrade's CONSTR_ID at `liquidity_pool.py:319` (`.clog:131`: "PoolUpgrade 4
  (:319)"); the actual `CONSTR_ID = 4` line is **:317** (verified by
  `sed -n '315,320p'` — :319 is `pool_output_index: int`). The other three pins
  (:289/:299/:308) are exact, the fact value `pool_upgrade_tag(4).` is correct, and
  the header's range citation "(316-322)" (`.clog:27`) contains the right line. No
  policy-bearing literal, branch, or operator is missing, altered, or inverted (class
  1 untouched); no header datum is wrong (class 5 covers the provenance block, which
  is correct); no fidelity is overstated (class 4). I therefore do not raise it to
  REVISE — the controller may correct `:319` → `:317` editorially in any later pass.
  Reviewer does not fix artifacts (hard law).

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact.clog> <corpus liquidity_pool.py>` — artifact
   `6069dd75…8165` (matches ask), source `5cb8cace…e8a9` (matches ask, SOURCE.md:9,
   artifact header `.clog:6`).
2. `_build/install/default/bin/cardalog check <artifact.clog>` — exit 1, diagnostic
   above (reproduces VERIFICATION.md cardalog row).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` —
   `a806be07…2ff5`, matches the style-guide pin.
4. `awk 'NR==122{print; printf "col48=%s\n", substr($0,48,1)}' <artifact.clog>` —
   `col48=[`.
5. `sed -n '287,289p;297,299p;306,308p;315,320p' <liquidity_pool.py>` — CONSTR_ID 1/2/
   3/4 at :289/:299/:308/:317.
6. Forbidden-form sweep of the artifact: grep for `/*`, `#`, `->`, `;`, `!`, `once(`,
   `findall`, `forall`, `not(`, `\+`, `call(`, `assert(`, `=..` outside `%` comments —
   clean; tab grep (`grep -n "$(printf '\t')"` — macOS grep lacks -P) — clean;
   non-ASCII grep (`LC_ALL=C grep -n '[^ -~]'`) — clean.
7. `grep -rniE "input|mint|datum_of|output" examples/family/contracts/*/cardalog/*.clog`
   — only pre-lock `tx_output/2` (payee + integer) and the `mints_exactly_one.`
   marker; no input/mint-field relation.
8. `grep -o ':- predicate(…) / :- argument(…) / :- determinism(…)' PHASE8-DESIGN-ACTIONS.html`
   + `grep -c integer` — LD-D3 directive spellings and `integer` type sanctioned.
9. `grep -n cardalog …/HARNESS.md` — route baseline `check`, exit 1, fixture rejected
   at `1:33 invalid character '['`.
10. Read in full: artifact (157 lines), source (643 lines), REVIEW-RUBRIC.md,
    sections/cardalog.md, locked fixture, FC00/FC04/FC05 cardalog ports, CU-017/
    CU-104/CU-113 cardalog artifacts, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.

## What I did NOT check

- The unit's other four language artifacts (cabol/pascard/adabasic/karda) — out of
  scope for this per-artifact review; their VERIFICATION.md rows were not re-run.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — untouched per hard law; the
  controller's "90/90 provenance_ok" claim in SOURCE.md:15 is ledger data I did not
  re-derive (this row's provenance was independently re-verified, see check 1).
- Corpus code never executed (hard law); the OpShin repo was only read.
- Cross-cited prior-wave headers (CU-018/CU-025/CU-026/CU-050/CU-084/CU-108/CU-205)
  were credited through their quotation inside the accepted CU-104/CU-113 artifacts
  read this session, not re-opened file-by-file; the underlying relation census was
  independently confirmed by my own repo grep (check 7).
- No dune build / make was run (per the ask); the pre-existing
  `_build/install/default/bin/cardalog` binary (symlink dated 2026-09-28) was used as
  found and was not stale for this purpose — it produced the recorded diagnostic.
- No other cardalog subcommands or routes beyond the single named `check` command.
