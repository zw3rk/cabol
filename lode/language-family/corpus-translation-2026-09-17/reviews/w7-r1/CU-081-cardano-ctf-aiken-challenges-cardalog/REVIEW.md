# W7 round-1 senior review — CU-081-cardano-ctf-aiken-challenges × cardalog

**Verdict: ACCEPT** (accepted-pending-route per plan A6 — a6_confirmed, route rejects the locked surface)
**Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); W7 r1 per campaign plan T-21.
**Date:** 2026-09-30 (review session). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
**Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-081-cardano-ctf-aiken-challenges/CU-081-cardano-ctf-aiken-challenges.clog` (sha256 `fa163dd033bab510832ffaf6723d68123ede06f005d2b86b5c4c020ef98771e8`, verified this session; committed in `0851e64b7`, unit dir clean in `git status --porcelain`).

## Verdict header line

`CU-081-cardano-ctf-aiken-challenges cardalog r1 GLM-5.3 ACCEPT accepted-pending-route a6_confirmed`

## What the artifact is

A whole-policy-inexpressible cell rendered as the CLG-17 rung-(b) reject-all posture: the
locked directive skeleton (`module/2` → `use_module(cardano_plutus_v3)` → blank →
`plutus(v3)` → `export_validator(bank/1)`, artifact :147-151) with **no clause** for
`bank/1`, a 146-line `%` provenance/policy header, and a posture comment (:153-164). The
source (`bank_10_transfer/validators/bank.ak`, 167 lines, read in full this session, sha256
verified `682a8305b27be887940bf44fc5f36f1623ffb4f92858f0d4af433ac0938dea76`) is the Cardano
CTF "bank" spend validator: a config reference-input decode, an own-input/credential check,
exactly-one bank input/output scans, and a three-arm list-shape dispatch (transfer /
deposit-withdraw / account-open, plus a >2 fail) over lovelace arithmetic, mint reads,
token-quantity checks and balance equations — every leg off-surface on locked cardalog.

## Six scored classes

### 1. Fidelity (blocking) — no finding

I traced every policy-bearing literal, branch, operator and state transition of
`bank.ak` against the artifact header and LIMITATIONS.md §cardalog, and every one is
recorded with a source citation I verified against the pinned file:

- Config decode incl. the exact `quantity_of(...) == 1` CONFIG-token find
  (`utils.ak:12-26`, quantity test at :20) — header :19-22, LIMITATIONS :71. Verified
  against the checkout: `lib/utils.ak:12-26` is exactly `get_config_datum`.
- Own-input re-find by `output_reference == own_ref` and `expect Script(own_credential)`
  (`bank.ak:25-27`) — header :23-25 (leg 2), LIMITATIONS :72.
- Exactly-one bank input/output scans (`bank.ak:29-35`), account input/output filters
  (`:40-48`, `:50-58`) — header leg 3 (:26-28, :69-74), LIMITATIONS :73.
- Lovelace reads and `fund_difference` subtraction (`:37-38`, `:63`) — header :31-32,
  :75-77 (leg 4), LIMITATIONS :74.
- Mint read and no-mint legs (`:65-66`, `:82`, `:117`) — header :33-34, :78-80 (leg 5),
  LIMITATIONS :75.
- Minted name `"A"` / quantity `1` equalities (`:141-142`) — header :46-48, :81 (leg 6),
  LIMITATIONS :76.
- `quantity_of > 0` token-presence checks (`:84-104`, `:119-129`, `:144-148`) — header
  :37-38, :82-83 (leg 7), LIMITATIONS :77.
- Other-output inline AccountDatum reads (`:59`, `:75`, `:77-78`) — header :28-30, :84-85
  (leg 8), LIMITATIONS leg via :71/:78.
- Balance equations (`:106`, `:131`, `:151`, `:160`) — header :38-39, :43-44, :50-52,
  :85-86 (leg 9), LIMITATIONS :78 (all four lines cited).
- List-shape dispatch 2/1/0/`_` and the >2 fail (`:71-155`) — header :34-35, :49-50,
  :87-90 (leg 10), LIMITATIONS :79.
- Ignored `Option<Data>` datum and `Void` redeemer (`:16-17`) — header :16-17, :122-123.
- `else(_) { fail }` purpose pin (`:164-166`) — header :52-58; purpose field `spending`
  preserved, never swapped (CU-019 convention).
- Off-surface citations verified byte-level: `types.ak:3-6` ConfigDatum
  {bank_script_credential, account_script_credential}; `types.ak:9-13` AccountDatum
  {balance: Int, owner: ByteArray}; `types.ak:22` `account_token_name = "A"`;
  `types.ak:25` `config_token_name = "CONFIG"` — all exact in the pinned checkout.
- Parameter `config_policy_id` (`bank.ak:14`): no call site, no fabricated literal, datum
  relocation refused with reasoning (source ignores its own datum, `:16`) — header
  :117-127. This matches the accepted CU-152 cardalog disposition verbatim
  (CU-152 LIMITATIONS :35: "deployment-fixed with no cardalog call site and no fabricated
  literal … datum relocation declined"). CLG-19.3 satisfied.

Nothing policy-bearing is silently simplified: the artifact contains no policy code at all,
and every absent leg is recorded. The net acceptance relation sentence CLG-17 demands is
present in both header (:107-110) and LIMITATIONS (:83): "strictly stronger than the
source" — accurate (reject-all accepts nothing; the source conditionally accepts).

### 2. Surface legality (blocking) — no finding

The artifact's entire code surface is five directives: `:- module(cu081_cardano_ctf_aiken_challenges,
[bank/1]).`, `:- use_module(cardano_plutus_v3).`, `:- plutus(v3).`,
`:- export_validator(bank/1).` (:147-151) plus percent comments. Every one is
fixture-locked (`test/family/locked_fc01/family_vesting_claim.clog:1-6`, read this session,
sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` recomputed —
matches the style-guide pin). The clauseless export is the CLG-17-sanctioned reject-all
posture ("reject-all as the entry relation … and no satisfying clause"), with accepted
campaign precedents in the identical shape: CU-033 (storage/1, no clause, :57-70), CU-103
(liquidity_pool/1, :122-152), CU-110 (pool_validator/1, :125-153) — all verified this
session. No invented syntax, no `/* */` or `#` comments, no Mercury directives, no
cross-language forms (A3/A7 clean). Omissions are each precedent-backed: no datum module
(CU-103:110, CU-110:112 — no clause references a datum shape), no traversal_bound (LD-D2:
an unused bound is a located error; CU-103:113), no LD-D3 directives (no user relations).
The refusal of a spending-shell clause is CU-103(:90-95)/CU-110 precedent applied to a
source where it would authorize bank drainage — CLG-17(b) rung correctly taken; rung (c)
fail-open is reserved for no-op-ish source legs, which this source's conditional
deposit/withdraw/transfer/open arms are not. The no-tag-fact-ladder reasoning checks out:
the source redeemer is `Void` (`bank.ak:17`) with no constructors, whereas CU-103/CU-110's
ladders carried the source's own redeemer integer constants.

### 3. Idiomaticity (quality) — no finding

Module name = unit snake case (`cu081_cardano_ctf_aiken_challenges`, CU-017/CU-103
pattern, CLG-14); entry name `bank/1` describes the policy (source validator `bank`,
`bank.ak:14`); directive order byte-matches the fixture skeleton; header technical prose
modeled on the FC05 `dispatch.clog:1-4` source-anchored style extended per campaign A1
convention; posture comment mirrors CU-103:132-152/CU-110:153-164. No non-idiomatic-but-
legal construct found.

### 4. Honesty (blocking) — no finding

Every testable claim in the companions audited:

- Provenance (SOURCE.md): row CC-0081, repo/pin/path/sha256, license GPL-3.0, base commit,
  date 2026-09-30 — all independently verified (shasum runs above; `units.jsonl:137`
  matches field-for-field, including the recorded 2026-09-23 user promotion of this
  GPL row). Lane `w7-cu-0081-cardalog` matches `coverage.jsonl:680` (CLG-19.2).
- LICENSE grounding: LIMITATIONS :86 claims "the pinned checkout's LICENSE file is GNU
  GPL v3" — verified: `LICENSE` head reads "GNU GENERAL PUBLIC LICENSE Version 3";
  `bank_10_transfer/aiken.toml:5` `license = "GPL-3.0"`. The W7 promotion disclosure is
  present in SOURCE.md and LIMITATIONS per the ask's disclosure standard.
- VERIFICATION.md cardalog: exit 1, state parse-rejected-route-prelock, diagnostic
  `...clog:147:47-` — reproduced exactly (see class 6). No fake data.
- Cross-language note (header :111-115: pascard sibling is fail-open bare accept) —
  verified against the pascard artifact's own header (:38-42: "bare accept … its
  acceptance set strictly contains the source-accepted spending set; PAS-19").
- Precedent citations spot-checked and exact: CU-152's input-reading grep record
  (CU-152 .clog:42-47: `tx_input|tx_inputs|… — grep zero matches across campaign *.clog`)
  and CU-110's `tx_output/2` leg (header :72-74) — verified against
  `FC05-vault-claim-cancel/cardalog/dispatch.clog:11,22`: `tx_output(payment_key_hash::out,
  integer::out)` really is pkh-payee + lovelace only, so it can indeed neither select
  script-credential outputs nor reach inputs.
- No overstated fidelity: the artifact claims nothing expressible; the header's "strictly
  stronger" net relation is correct.

### 5. License/provenance (blocking) — no finding

Complete 12-key header block (:1-12): unit id, corpus row, repo, commit, path, source
sha256, license, purpose, base commit, date, lane, reviewer — all present and all
matching the ledgers and my verification. Reviewer field reads `queued (a senior review is
pending; you never self-accept)` — the leading token is `queued`, correct for a first-round
artifact (rubric: queued-plus-reviewer-id only after an earlier round); the parenthetical
is the campaign-standard spelling, byte-identical to accepted CU-033/CU-103/CU-110 and the
other W7 cells. GPL-3.0 recorded verbatim per the user's settled 2026-09-30 ruling path;
disclosure judged adequate (SOURCE.md "per campaign law (see units.jsonl)" + LIMITATIONS
:86 independent grounding + units.jsonl promotion record).

### 6. Parse evidence (blocking) — no finding

Reproduced myself, exact command per the ask, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-081-cardano-ctf-aiken-challenges/CU-081-cardano-ctf-aiken-challenges.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-081-cardano-ctf-aiken-challenges/CU-081-cardano-ctf-aiken-challenges.clog:147:47-147:47: invalid character '['
exit=1
```

Exit 1 and diagnostic match VERIFICATION.md (whose recorded value is a prefix of this
line) and `coverage.jsonl:680`. Column check: line 147 col 47 is the `[` of the module
export list — i.e. the rejection lands on the **locked directive skeleton itself**, the
same form for which the byte-locked fixture rejects (reproduced this session:
`family_vesting_claim.clog` → exit 1, `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character
'['`, exactly the HARNESS.md 2026-09-22 baseline the header cites at :143-144). The
rejection is therefore the sanctioned locked-form/pre-lock-route mismatch, not an
unsanctioned construct.

## A6 determination

`a6_confirmed = true`: (a) every form the artifact uses (module/2 export list,
use_module/1, plutus(v3), export_validator/1, percent comments, zero clauses) is
fixture-locked or CLG-17-authority-sanctioned with accepted precedent; (b) the parse
failure is reproduced and logged above and in VERIFICATION.md. The artifact is
**accepted-pending-route**; it must not be weakened to satisfy today's pre-lock route.

## Reconciliation item (not a per-cell defect)

Unit-level posture divergence, disclosed not hidden (header :111-115, LIMITATIONS :86):
cardalog rejects all (strictly stronger than source) while the pascard sibling is a
fail-open bare accept (strictly weaker), each under its own language's ladder law
(CLG-17(b) vs PAS-19). Per the W7 review instruction this is a controller reconciliation
item for the unit dossier, not a defect of this cell.

## Checks run (this session)

1. `shasum -a 256` artifact → `fa163dd033bab510832ffaf6723d68123ede06f005d2b86b5c4c020ef98771e8` (matches ask).
2. `shasum -a 256` corpus source `…/repositories/Invariant-0/cardano-ctf/43de1e418667/bank_10_transfer/validators/bank.ak` → `682a8305b27be887940bf44fc5f36f1623ffb4f92858f0d4af433ac0938dea76` (matches ask).
3. Read `bank.ak` (167 lines), `lib/types.ak` (25), `lib/utils.ak` (26) in full; verified every header/LIMITATIONS line citation listed in class 1.
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, `CLOG-LC2-E-PARSE: …:147:47-147:47: invalid character '['` (recorded above).
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `:1:33-1:33: invalid character '['`; fixture sha256 recomputed = style-guide pin.
6. Read locked fixture, style guide `sections/cardalog.md` (444 lines), rubric, Phase 8 authority fc01-cardalog + LD-D1..D4 sections.
7. Precedent reads: CU-017, CU-033, CU-103, CU-110, CU-152 cardalog artifacts (+ CU-152 LIMITATIONS); FC05 `dispatch.clog`; pascard sibling header.
8. Ledger reads (read-only): `units.jsonl:137`, `coverage.jsonl:676-680`.
9. `LICENSE` + `bank_10_transfer/aiken.toml` in the pinned checkout.
10. `git log -- <artifact>` → committed in `0851e64b7`; `git status --porcelain` on the unit dir → clean.

## Not checked

- The controller's "5/5 provenance_ok" claim (SOURCE.md) covers the other four lanes'
  internal acts — not testable from this cell; this lane's provenance I verified myself.
- The `dune exec cardalog -- check` spelling itself: I ran the installed binary
  `_build/install/default/bin/cardalog check` per the ask's instruction (the `_build`
  symlink target `src/cardalog/cardalog_main.exe`); no build was run.
- The remaining prior-wave sweep citations (CU-018/CU-050/CU-026/CU-084/CU-088/
  CU-104/CU-108/CU-113/CU-148) beyond the CU-152/CU-110/FC05 spot-checks above — they are
  descriptions of accepted earlier-round records, and none is load-bearing for this
  artifact's own legality.
- Any future-base route behavior (none exists; that is the A6 pending-route protocol).
- Per instructions, no corpus code was executed and no campaign ledger, src/, test/ or
  locked-surface file was modified; my only writes are this REVIEW.md and SHA256SUMS in
  this dossier.
