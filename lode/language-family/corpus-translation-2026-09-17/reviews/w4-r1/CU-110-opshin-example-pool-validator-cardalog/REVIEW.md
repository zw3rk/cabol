# REVIEW — CU-110-opshin-example-pool-validator × cardalog (W4 round 1)

**Verdict: ACCEPT** (accepted-pending-route per A6 — a6_confirmed = true; today's
`cardalog check` route rejects the locked surface, reproduced below)
**Reviewer:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
context, reasoning max — review provider per the user's 2026-09-28 fourth
substitution direction after the Kimi allowance was exhausted (CLAUDE.md; same
terms as the Qwen/Kimi/GLM-Flash substitutions: reviewer never the author,
verdict with evidence, provenance recorded honestly).
**Date:** 2026-09-28. **Campaign base commit:**
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified present: `git log --oneline -1
2c2700dcc…` → `2c2700dcc review(stage0): accept finite R4 exit correction`).
**Round:** W4 r1 (campaign plan T-21). **Bias control:** translator self-report
not in repo, not requested, not reconstructed; SOURCE.md/LIMITATIONS.md audited
claim-by-claim against reality and none of their claims credited as proof.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.clog`
Source of record: `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/pool_validator.py`
(corpus root `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`)

## Summary of the artifact

A whole-policy reject-all translation (CLG-17 rung (b)): `export_validator(pool_validator/1)`
with intentionally zero clauses, plus a tag-fact ladder carrying the source's
plain-integer redeemer constants (`swap_tag(0). deposit_liquidity_tag(1).
withdraw_liquidity_tag(2).`, artifact:148-150) under LD-D3
predicate/argument/determinism declarations (artifact:138-146). The full source
policy census — purpose gate, 6-tuple datum contract, own-output scan, mint read,
reserve reads, inline output datum, NoScriptHash, five parameter-preservation
equalities, the three redeemer branches with the CPMM k bound and check_swap fee
inequality, `fee_den = 1000` — is carried in the `%` header (artifact:14-123) and
mirrored leg-by-leg in LIMITATIONS.md (cardalog section).

## Checks run (all executed this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `4218e9c1d4b8c8c186c560d13626f9637ed72ce6e1c1a7b682be3ade80da6bfa` — equals the ask's pin.
2. `shasum -a 256` on the corpus source → `8fa5826aaffb55c75c89bab3c638e48bc0a1c06047630914099054bfe62241c7` — equals the pinned source sha in the ask, SOURCE.md:9 and the artifact header (artifact:6).
3. Read the corpus source `pool_validator.py` IN FULL (131 lines) and audited every line citation in the artifact header and LIMITATIONS.md against it (detail under class 1/4 below).
4. Reproduced the mechanical parse gate exactly as the ask names it:
   `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.clog`
   → stdout `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.clog:125:48-125:48: invalid character '['`, **exit 1** — byte-identical to the diagnostic recorded in VERIFICATION.md (cardalog section). (The ask's quoted first diagnostic `…clog:12` is a truncation of `…clog:125:48-125:48…`; the full lines match.)
5. Located the failing form: artifact:125 is `:- module(cu110_opshin_example_pool_validator, [pool_validator/1]).` and column 48 is the `[` of the export list — the same locked `module/2` form whose rejection is the HARNESS.md baseline (`lode/language-family/corpus-translation-2026-09-17/HARNESS.md:74`: "cardalog `check` — exit 1, `CLOG-LC2-E-PARSE … 1:33 invalid character '['`" on the locked fixture itself, `test/family/locked_fc01/family_vesting_claim.clog:1`). The rejection therefore stems from a locked-surface form, not an unsanctioned construct.
6. Full code-body extraction (all non-comment, non-blank lines past the header block, artifact:125-150) — exactly: `module/2`, `use_module(cardano_plutus_v3)`, `plutus(v3)`, `export_validator(pool_validator/1)`, three `predicate/argument/determinism` triplets, three integer tag facts. Nothing else.
7. Tab scan (`perl -ne 'print if /\t/'`) → none; `/* … */`, `#` and `//` comment scan → none; comments are `%`-only (CLG-01).
8. Read the locked fixture `test/family/locked_fc01/family_vesting_claim.clog` (20 lines) and confirmed the artifact's fixture citations: `module/2` skeleton (fixture:1-7), `_Redeemer` at fixture:13 (cited in the artifact header line 56).
9. Read the style authorities: `sections/cardalog.md` (CLG-01..CLG-19), the FC00-FC07 cardalog example inventory, and extracted LD-D1/LD-D3 from `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (LD-D1 "Bounded typed policy Horn subset, written as Prolog"; LD-D3 "Typed Prolog declarations keep modes and determinism separate").
10. Precedent verification via `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` (read-only): CU-017 cardalog pilot r2 ACCEPT (2026-09-23), CU-104 cardalog W3 r1 ACCEPT (2026-09-28), CU-113 cardalog W3 r1 ACCEPT (2026-09-28); CU-103 and CU-110 have no review entries yet (unreviewed W4 siblings). Read the full bodies of CU-017, CU-104, CU-113 and CU-103 `.clog` artifacts for shape comparison.
11. Corpus row: `catalogue/tables/contract_catalogue.csv:111` and `.jsonl:110` → CC-0110, "OpShin example — Pool validator", "Pool / shared state", Script purpose "Spending" — matches SOURCE.md:3-5 and the ask. License: pinned checkout `repositories/OpShin/opshin/870817746fec/LICENSE.txt` is the MIT text and `pyproject.toml` declares `license = "MIT"` (A8 clean).
12. W4 selection: `waves/W4-selection.md:72` lists `CU-110-opshin-example-pool-validator | CC-0110 pool / shared state | MIT`; counted 18 distinct `w4-cu-NNNN-cardalog` lane ids across the tree (18 units × 5 languages = 90, consistent with SOURCE.md:14-15 "90/90 provenance_ok").
13. Cited prior dispositions spot-checked in the pinned corpus tree and prior units: CU-108 cardalog LIMITATIONS does record the mint-field-unexposed disposition; CU-113 header:85-88 does contain the spending-shell refusal; CU-103 header:90-95 contains the same refusal (unreviewed sibling, but its conventions trace to the accepted CU-113); CU-112 clog:24-28 contains the spending_script/own_spent_utxo reading the artifact header cites.
14. opshin prelude semantics read in the pinned checkout (`opshin/prelude.py:75-119`): `resolve_datum_unsafe` resolves both hash and inline datums; `own_spent_utxo` selects by out_ref — the companions' claims about both are accurate.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing literal, branch, operator and state transition of the source
is either traceable in the artifact or recorded in LIMITATIONS.md; no silent
simplification; purpose preserved (spending, header:8; corpus row purpose
"Spending"). Literal-by-literal audit against my own full read of
`pool_validator.py`:

- `CONSTR_ID = 0` AssetClass (source:6-10) → header:22-24 ("AssetClass = CONSTR_ID 0 [PolicyId, TokenName]").
- `DexRedeemerSwap/DepositLiquidity/WithdrawLiquidity = 0/1/2` (source:13-15) → tag facts artifact:148-150, with the source names' shared prefix explained (artifact:131-137).
- `get_diff` clamp `return 0` (source:29-33) → header:48 ("get_diff = max(0, new - old)"); LIMITATIONS.md cardalog (`check_swap fee inequality with fee_den=1000 and get_diff=max(0, new-old)`).
- `fee_den: int = 1000` (source:36) → header:47 and header:107; LIMITATIONS.md cardalog lane-uncertainties records "fee_den=1000 (:36) lives only in the header census because no arithmetic is written" — same treatment as accepted CU-104 ("no constant fact to fix").
- `== 1` own-NFT quantity checks (source:53, 98) → header:26 and header:32-33; the value-read gap recorded (LIMITATIONS.md cardalog "Reserve quantity reads over input/output values (source :76-80,:98)").
- Purpose gate `isinstance(purpose, Spending)` / `assert False "Invalid purpose"` (source:62-65) → header:16-18; spending purpose preserved.
- `resolve_datum_unsafe` 6-tuple datum and field unpack (source:68-71) → header:21-25; hash-datum nuance honestly recorded in LIMITATIONS.md cardalog lane-uncertainties (verified against prelude.py:81-83).
- `find_own_output` scan + `"Missing own output"` (source:51-56, 73) → header:26-27; LIMITATIONS.md cardalog gap entry.
- `tx.mint` LP read (source:74) → header:27-29; LIMITATIONS.md cardalog gap entry.
- Reserve amounts in/out (source:76-80) → header:29-30; gap entry.
- `SomeOutputDatum` inline requirement + 6-field out unpack + `"Missing inline output datum"` (source:82-96) → header:30-31; gap entry.
- `NoScriptHash` reference-script check (source:99-100) → header:33; gap entry.
- Five parameter-preservation equalities (source:101-105) → header:33-35; gap entry.
- Deposit branch: continuity `minted_lp_tokens + new_minted_lp == out_minted_lp_tokens`, `new_minted_lp > 0`, k bound `out_minted_lp_tokens² <= out_a_amount * out_b_amount` (source:107-112) → header:37-41; gap entries.
- Withdraw branch with `< 0` and the same bound (source:113-118) → header:41-43; gap entries.
- Swap branch: `minted_lp_tokens == out_minted_lp_tokens`, `new_minted_lp == 0`, `check_swap(fee_den²·old_a·old_b <= (new_a·fee_den − get_diff·fee_num)·(new_b·fee_den − get_diff·fee_num))` (source:39-48, 119-128) → header:43-49 with the inequality spelled out; gap entries.
- `"Invalid redeemer"` else (source:129-130) → header:49-50.
- `quantity_of_asset` missing-key fault vs `quantity_of` default-0 (source:18-26) → LIMITATIONS.md cardalog records both readings with "no behavioral choice made" — verified accurate against source:19 vs 22-26.

Posture: whole-policy reject-all is the CLG-17 rung (b) form for a policy whose
every leg is inexpressible; the net-relation sentence is present and correct
("strictly stronger than the source … nothing is accepted where the source
rejects", LIMITATIONS.md cardalog; the artifact accepts the empty set, which is a
subset of the source's acceptance set by construction). The header's refusal of a
bare spending-shell clause follows the accepted CU-113 precedent (header:85-88
verified) — a head-only clause would accept every well-formed spending context,
which is fail-open, not fidelity.

## Class 2 — Surface legality (blocking): PASS

The entire code body (artifact:125-150, extracted verbatim in check 6) uses only:

- `:- module(<unit-snake-id>, [<entry>/1]).` — locked fixture:1; CLG-02.
- `:- use_module(cardano_plutus_v3).` — fixture:2; CLG-02.
- `:- plutus(v3).` — fixture:5; CLG-02.
- `:- export_validator(pool_validator/1).` — fixture:6; CLG-03.
- `:- predicate/1`, `:- argument/3`, `:- determinism/2` with type `integer` and modes `in`/`semidet` — LD-D3 authority-sanctioned supplemental forms (CLG-12); byte-shape identical to accepted CU-017 (`deposit_tag` declarations, CU-017 clog:10-18).
- Integer ground facts `swap_tag(0).` etc. — CLG-08 tag facts; accepted CU-017 (`deposit_tag(0).` CU-017 clog:26).

No invented syntax (no `->`, `;`, `!`, `once/1`, `findall/3`, negation, no
dossier draft forms, no `import/include/purpose` directives — CLG-02/CLG-08/CLG-15
greps clean by my read of the full body); no cross-language leakage; no embedded
UPLC or pseudo-imports (A7). No datum module import and no `traversal_bound`
follow the accepted CU-104/CU-113 skeleton precedent and are affirmatively
correct under CLG-02 (no clause references a datum shape) and CLG-13/LD-D2 (no
clause enumerates signatories — an unused bound is a located error). The
zero-clause entry is explicitly sanctioned by CLG-17 ("reject-all as the entry
relation with a tag-fact ladder and no satisfying clause") and by accepted
CU-104/CU-113 (export + no clause). The route's rejection at 125:48 is the
locked `module/2` export-list form itself (check 5) — legality judged by
sanction, not route acceptance, per the ask. Wave-relevant FC04 mint-form trap:
not applicable — spending purpose, no `MintsExactlyOne`/`AuthoritySpent`, no v3
pragma composition issue.

## Class 3 — Idiomaticity (quality): PASS

- Module name `cu110_opshin_example_pool_validator` = the unit's snake id (CLG-14; CU-017/CU-103/CU-104 convention).
- Entry `pool_validator/1` = the source file stem, policy-descriptive (CLG-03/CLG-14; CU-103 used `liquidity_pool/1` from `liquidity_pool.py` the same way).
- `*_tag` predicate naming, LD-D3 declaration triplets, tag-fact ladder, closing comment block — the CU-017 lineage, extended to whole-policy reject-all exactly as CLG-17 describes.
- Provenance header first, `%`-only comments, one comment per line (CLG-01); header census structure matches the accepted CU-104/CU-113/CU-103 shape (posture paragraph, CLG-19.3 parameters paragraph, CLG-02 skeleton notes).
- No non-idiomatic-but-legal constructs found; no rewrite suggestions warranted.

Two deviations-from-sibling conventions I examined and cleared: (a) tag facts
present where accepted CU-104/CU-113 went bare — CU-104's source has no redeemer
constants to carry and CU-113's are constructor ids recorded in header prose;
the ladder is CLG-17's named form and CU-017-accepted, and it improves literal
traceability (A2), so it is a justified, recorded choice (header:85-94), not an
unjustified deviation; (b) reviewer field carries a parenthetical beyond bare
`queued` — same string as CU-103 and the W4 siblings; the required content is
present.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md/LIMITATIONS.md was audited; none overstated,
none fabricated:

- Both sha256 pins verified myself (checks 1-2). "Provenance verified by lane: yes" is true.
- All ~30 source line citations in the header and the cardalog LIMITATIONS section verified against my full source read (class 1 list above); zero mis-citations found.
- `fixture:13` = `_Redeemer,` verified; FC05 `dispatch.clog:22` tx_output/2 idiom matches the style guide's own quote (CLG-11).
- CU-103:90-95 and CU-113:85-88 refusal precedents exist as cited (CU-113 accepted; CU-103 is an unreviewed same-wave sibling — the artifact's reliance on it is backed by the accepted CU-113 for the same proposition, so no claim rests solely on an unaccepted artifact).
- CU-084/CU-104/CU-108/CU-113 mint disposition, CU-050/CU-026 value algebra, CU-018/CU-050 output-datums, CU-025/CU-026/CU-205 arithmetic census — the cited units all exist; CU-108's cardalog LIMITATIONS spot-checked and does record the mint-field disposition claimed.
- opshin prelude claims (`resolve_datum_unsafe` hash+inline, `own_spent_utxo` by out_ref) verified in the pinned checkout (check 14); the lane-uncertainties paragraph correctly discloses that reading opshin's compiled int redeemer as constructor-indexed would not change the reject-all posture.
- VERIFICATION.md's cardalog record (exit 1, `125:48-125:48: invalid character '['`, mechanical state parse-rejected-route-prelock) reproduced byte-identically (check 4) — not fabricated.
- Corpus row/license/W4-selection claims verified (checks 11-12); the "90/90 provenance_ok" controller claim is arithmetically consistent with the counted 18 W4 units × 5 lanes.
- Net-relation sentence present and mathematically correct (class 1).

## Class 5 — License/provenance (blocking): PASS

Header carries all required fields: unit id (artifact:1), corpus row CC-0110
(artifact:2), repo OpShin/opshin (artifact:3), pinned commit
870817746fecf13ac7d0bdea99ff3f35702c38ae (artifact:4), source path
(artifact:5), source sha256 (artifact:6), license MIT (artifact:7 — verified in
the pinned checkout), purpose spending (artifact:8), base commit 2c2700dcc…
(artifact:9 — verified present in git), date 2026-09-28 (artifact:10), lane
`w4-cu-0110-cardalog` (artifact:11 — unit-based wave lane id, same form as the
accepted W3 precedents' `w3-cu-NNNN-cardalog`). Reviewer field reads `queued`
with a no-self-accept parenthetical (artifact:12) — correct for a round-1
artifact per the ask and CLG-19.1. SOURCE.md repeats the block consistently.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md's cardalog section records the command
(`dune exec cardalog -- check <artifact>`, via the
`_build/install/default/bin/cardalog` snapshot copy), exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line — all matching my
own reproduction exactly (check 4). The rejected form is the locked `module/2`
export list (check 5), i.e. the same class of rejection the locked fixture
itself suffers at the base commit (HARNESS.md baseline), so the nonzero exit is
evidence of locked-surface forms, not a defect.

## A6 determination

a6_confirmed = **true**: (a) every form in the artifact is sanctioned by the
locked fixture (module/use_module/plutus/export_validator), the Phase 8
authority (LD-D3 declarations), or the style guide + accepted precedent
(integer tag facts, CLG-08/CU-017; zero-clause entry, CLG-17/CU-104/CU-113); and
(b) the parse failure is reproduced (exit 1, identical diagnostic) and logged in
VERIFICATION.md. Verdict consequence: the artifact may be recorded
**accepted-pending-route**.

## What I did NOT check

- I did not run `dune build`/`make` (forbidden by the ask); the parse gate used the pre-existing `_build/install/default/bin/cardalog` binary exactly as the ask instructed.
- I did not execute any corpus code (forbidden); the opshin repo was read only.
- I did not review CU-110's sibling-language artifacts (.cabol/.pascard/.abas/.karda) — out of scope for this per-artifact review; their LIMITATIONS entries were read only where they bore on shared-source facts.
- I did not independently verify the controller's campaign-wide "90/90 provenance_ok" beyond the sha pins for this unit and the 18-unit wave count.
- I did not check the artifact's git-committed state vs working tree (out of scope; the on-disk file hashes to the pin).
- Kimi/Qwen availability and provider-substitution bookkeeping are outside this review; reviewer identity is as stated above per the ask.
