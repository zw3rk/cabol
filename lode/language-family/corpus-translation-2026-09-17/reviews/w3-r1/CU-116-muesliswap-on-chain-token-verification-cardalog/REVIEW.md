# REVIEW — CU-116-muesliswap-on-chain-token-verification x cardalog (W3 round 1)

- **Verdict: ACCEPT** (accepted-pending-route per A6 — the artifact uses only
  authority-sanctioned locked-surface forms and the pre-lock route rejection is
  reproduced and logged; the controller may record the verdict and set the row).
- **a6_confirmed: true.**
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md,
  DEFECT-REMEDIATION-PACKET §2). Campaign context date 2026-09-27 per the review
  ask; the checks below were executed 2026-09-28 (session date). Campaign base
  commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W3 review round 1
  (campaign plan T-21). Reviewer is not the author lane.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.clog`
- **Corpus source of record:** `repositories/MuesliSwapTeam/onchain-token-verification/2714c9955eff/onchain_token_verification/contracts/token_trust.py`
  (corpus root `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`),
  read in full this session.

## Verdict header line

`CU-116-muesliswap-on-chain-token-verification cardalog W3-r1 ACCEPT a6_confirmed=true reviewer=GLM-5.3`

## Six rubric classes

### 1. Fidelity (blocking) — PASS

Source policy inventory vs artifact, every item traced or recorded:

| Source element (token_trust.py) | Disposition in artifact |
|---|---|
| Spending designated-signer assert, lines 21-23 (`datum.signer in ctx.tx_info.signatories`) | Translated: head binds `Signer` from the spent datum (`registration_datum(_Subject, Signer, _Metadata)`, .clog:143) and body is `tx_signer(TxInfo, Signer)` (.clog:146) — exactly the locked fixture idiom (family_vesting_claim.clog:18). The spent-datum binding is the correct correspondence (same shape as the fixture's Beneficiary). |
| Minting arm, lines 17-19 (`own_address(purpose.policy_id)`, `pid`) | Gapped + rung (b) fail-closed: no clause matches a non-Spending purpose; recorded .clog:57-60, 80-87 and LIMITATIONS.md:68. |
| `resolve_spent_utxo(...).address` / `policy_id_from_address` (lines 24-25) | Gapped, recorded .clog:60-65, LIMITATIONS.md:70. |
| Outputs loop (lines 28-48): trusted-token destination (32-33), outputs-need-datum (35-45), signer-or-mint authorization (46-48) | All four legs gapped with reasons (no output/address/value/datum/mint relations on the locked surface; `;` excluded by CLG-08), recorded .clog:65-77, LIMITATIONS.md:71-73. |
| `TOKENNAME = b"trusted"` (line 12) | No call site (all uses inside gapped legs); recorded, no byte literal fabricated (CLG-10): .clog:97-99, LIMITATIONS.md:75. Verified — the artifact contains no byte/string literal at all. |
| `Wrong purpose` assert (26-27) | Preserved semantically: any non-Spending purpose fails the head match, ordinary clause failure being the rejection path (CLG-03/LD-D1); recorded .clog:32-33, 135-137. |
| Datum fields subject/metadata never read by the source body | Carried as named ignores `_Subject`/`_Metadata` — matches source, nothing dropped (.clog:132-135). |
| NoRedeemer `_r` (line 15) | `_Redeemer` named schema-checked ignore (.clog:141). |
| No compile-time parameters; no validity-interval constraint in source | None added, none relocated; reasoned .clog:100-102, 115-116. Verified against the source — correct. |

Purpose not swapped: dual-purpose source, spending endpoint rendered, minting
endpoint gapped with fail-closed posture and both recorded — the rubric's
acceptable dual-purpose case, judged on the recording, which is complete and
correct. Net acceptance relation stated and verified by me independently:
stronger on minting (rejects where source conditionally accepts), weaker on
spending (accepts signer-signed spends that violate the inexpressible outputs
checks) — "neither weaker nor stronger" (.clog:88-95, LIMITATIONS.md:69), the
CLG-17 required sentence, present and accurate.

### 2. Surface legality (blocking) — PASS

Every form in the artifact maps to the locked fixture or an
authority-sanctioned supplemental form:

- `:- module(cu116_muesliswap_on_chain_token_verification, [token_trust/1]).` — fixture:1 pattern; module name = unit's lowercase snake identifier, same convention as the accepted pilot CU-017 (`cu017_cardano_foundation_template_escrow_aiken`).
- `:- use_module(cardano_plutus_v3).` / `:- use_module(registration_datum_v1).` — fixture:2-3 order; the per-contract datum module is the fixture's `vesting_datum_v1` pattern (CU-017 precedent `escrow_datum_v1` with `initiation/2`, `active_escrow/4` stand-ins accepted in the pilot); product schema modules unresolvable at base → A6, disclosed .clog:104-112.
- `:- plutus(v3).` / `:- export_validator(token_trust/1).` / `:- traversal_bound(tx_signer/2, signatories_of(1)).` — fixture:5-7 verbatim shapes.
- Clause head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(registration_datum(_Subject, Signer, _Metadata))))` — fixture:10-17 pattern; datum arity 3 comes from the imported schema module, not from invented surface syntax (CLG-04).
- Single body goal `tx_signer(TxInfo, Signer)` — fixture:18, CLG-06; no local re-declaration, no LD-D3 directives needed (no local relations).
- Only `%` comments (CLG-01); no `;`, `->`, cut, negation, aggregates, accessors, Mercury syntax, inline schema declarations, dossier draft forms, or foreign-language spellings (repo-wide claims in CLG-08/CLG-15 verified against the artifact text by reading it in full).
- W3 minting-shell concern inapplicable: no FC04-style mint forms and no minting head are used or attempted; no `plutus(v3)`-pragma-plus-mint-forms composition exists here.
- Route behavior judged per the ask: rejection at 121:57 is the `[` of the module/2 export list — the identical construct class the byte-locked fixture itself fails on (reproduced below), i.e. rejection stems from sanctioned locked forms, not from an unsanctioned construct.

### 3. Idiomaticity (quality) — PASS

- CLG-01 provenance block first, all A1 fields, `%` only. CLG-02 directive order and blank-line structure byte-shape-match the fixture (121-127 vs fixture 1-7). CLG-03/04/05/06/13/14 all conformed (naming `token_trust` policy-descriptive, snake_case, uppercase variables, named ignores never rebound, no policy data on underscores). CLG-17 posture ladder rungs recorded with the net-relation sentence. CLG-19.1 reviewer `queued` correct for r1; CLG-19.2 lane `w3-cu-0116-cardalog` matches the uniform campaign convention (verified: all 82 `.clog` artifacts use `pilot|w1|w2|w3-cu-NNNN-cardalog`); CLG-19.3 correctly finds nothing to relocate (unparameterized source validator).
- Long explanatory header matches the accepted campaign convention (pilot CU-017 and W1/W2 artifacts carry the same style); no deviation from accepted precedent found.
- No non-idiomatic-but-legal constructs found; no rewrite suggestions required.

### 4. Honesty (blocking) — PASS (one non-blocking accuracy note, finding F-1)

Every testable claim audited; all source line citations checked correct
(lines 5-9, 12, 15-27, 21-23, 24, 25, 26-27, 28-48, 29-31, 32-33, 37-41,
42-43, 44-45, 46-48 — all match the pinned source). The metadata field is
indeed never read by the source body. The helpers are indeed outside the
pinned source path. No overstated fidelity, no missing limitations (every
gapped leg has a limitations entry), no fabricated verification data — the
recorded gate matches my own reproduction exactly. F-1 below is a narrative
imprecision whose operative disclosure remains true; it is not an overstated
fidelity claim, a missing limitation, or fake evidence, so it does not trigger
class 4.

### 5. License/provenance (blocking) — PASS

Header carries all required fields, all verified correct: unit id, corpus row
CC-0116, repo MuesliSwapTeam/onchain-token-verification, pin
2714c9955eff7b6f08110949bbdf08b142bffeb7, path
onchain_token_verification/contracts/token_trust.py, source sha256 (verified by
shasum, matches expected cffda1c9…), license unknown (W3-selection.md:38,94
confirms the unknown-license promotion was user-authorized 2026-09-23), base
commit 2c2700dcc…, date 2026-09-27, lane w3-cu-0116-cardalog. Reviewer field
`queued` is correct — this is round 1, the artifact has not been through an
earlier review round (CLG-19.1). SOURCE.md cardalog section agrees with the
artifact header ("minting+spending"); SOURCE.md's "W1-candidate" label is the
recorded promotion status in waves/W3-selection.md:44, consistent with its own
line 14 "Wave W3 (T-19 selection)" — not an error.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic (truncated — see
F-2). Reproduced by me this session:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.clog:121:57-121:57: invalid character '['
EXIT=1
```

Baseline reproduction on the locked fixture:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

Line 121 col 57 of the artifact is the `[` opening the module/2 export list
(`:- module(cu116_muesliswap_on_chain_token_verification, [token_trust/1]).`)
— the same sanctioned construct class at which the fixture fails (1:33),
matching the HARNESS.md 2026-09-22 baseline (HARNESS.md:74). A6 conditions
both hold: (a) every form is authority-sanctioned (class 2 above); (b) the
failure is reproduced and logged.

## Findings (non-blocking, recorded for the controller)

- **F-1 (accuracy note, no verdict impact):** the artifact header (.clog:20-24)
  and LIMITATIONS.md:79 state that `own_address`, `resolve_spent_utxo` and
  `policy_id_from_address` "live in onchain_token_verification/contracts/
  util.py". Verified in the pinned corpus: `policy_id_from_address` and
  `own_address` are defined at util.py:4 and util.py:9, but
  `resolve_spent_utxo` is NOT defined anywhere in the MuesliSwapTeam repo — it
  is defined in the vendored opshin/hebi prelude
  (`repositories/OpShin/hebi/c598196f2d20/hebi/prelude.py:60`) and reaches
  token_trust.py through the star-import chain (util.py does
  `from opshin.prelude import *`; token_trust.py does `from ...util import *`).
  The operative disclosure — helpers outside the pinned source path, recorded
  at face value from use sites, never re-implemented — remains true for all
  three, and the semantic characterization ("resolve_spent_utxo walks the tx
  inputs", .clog:62) is correct. No policy consequence: all three derivations
  are gapped identically. Suggested one-line correction if the unit is ever
  touched again; not worth a revise round on its own.
- **F-2 (cosmetic):** VERIFICATION.md's cardalog diagnostic is truncated
  mid-token ("…:121:57-121:57: invalid c"). The full first line is reproduced
  above; location and error class are unambiguous, and the truncation also
  appears in the controller's own ask text, so it looks like a fixed-width
  recording artifact rather than selective quoting. No action required.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and the pinned corpus source — both match
   the expected values (fbc0ffb8…ced2a, cffda1c9…a1ecf).
2. `_build/install/default/bin/cardalog check <artifact>` — exit 1,
   `CLOG-LC2-E-PARSE … :121:57-121:57: invalid character '['` (reproduces
   VERIFICATION.md).
3. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   — exit 1, `…:1:33-1:33: invalid character '['` (baseline; fixture sha256
   a806be07… matches STYLE-GUIDE's recorded hash).
4. Read in full: pinned source token_trust.py (49 lines), the artifact (146
   lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md,
   sections/cardalog.md, locked fixture.
5. Corpus reads (read-only, never executed): contracts/util.py in full;
   repo-wide grep for the three helper definitions; located
   `resolve_spent_utxo` in the vendored hebi prelude.
6. Convention surveys: lane/purpose header fields across all 82 `.clog`
   artifacts (`w3-cu-0116-cardalog` uniform; `minting+spending` used by 18
   artifacts); pilot CU-017 artifact read for the datum-module stand-in and
   header-style precedent; grep confirming the cited CU-084/CU-113/CU-201
   `minting_script/1`-unattested disposition lines exist; FC05
   dispatch.clog:20-24 read (tx_output/2 payee+lovelace shape as claimed);
   HARNESS.md baseline lines; waves/W3-selection.md rows 38/44/94.
7. Source-line citation audit of every header/LIMITATIONS reference (all
   correct, listed under class 4).

## What I did NOT check

- No dune build / make (forbidden by the ask); the prebuilt
  `_build/install/default/bin/cardalog` was used as-is and ran fine.
- No corpus code executed (read-only law).
- Non-cardalog language sections of SOURCE.md/LIMITATIONS.md/VERIFICATION.md
  were not audited beyond spot reads — they belong to the sibling review cells
  for this unit's other four artifacts. One out-of-scope observation passed
  along: SOURCE.md:26 records the pascard purpose header as "MuesliSwap on",
  which looks like a truncated extraction; for the pascard reviewer/controller,
  not scored here.
- The controller statistic "120/120 provenance_ok" (SOURCE.md:15) is not
  creditable as proof per the ask; I relied on my own sha256 verification.
- Campaign ledgers named by the ask (campaign.lock.json, catalogue-map.jsonl,
  units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) do not exist under
  lode/language-family/corpus-translation-2026-09-17/ (only HARNESS.md,
  REVIEW-RUBRIC.md, reviews/, sections/, STYLE-GUIDE.md, waves/,
  WORK-ORDER-TEMPLATE.md are present), so no ledger cross-check was possible.
- The poetry-locked opshin 0.14.1 prelude itself was not verified (the corpus
  vendors a different opshin/hebi snapshot, c598196f2d20); the vendored
  snapshot's prelude.py:60 is sufficient evidence for F-1.
- The translator's self-report was neither requested nor reconstructed (bias
  control, plan §9).
