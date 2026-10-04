# REVIEW — CU-083-withdraw-zero-stake-validator × karda (W7 round 1)

- **Verdict: ACCEPT** (record as accepted-pending-route per A6: a6_confirmed = true and the
  base-commit route rejects the locked-surface artifact)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.karda`
- **Corpus source of record:** `repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/stake-validator.ak` (CC-0083, MIT)

## Six-class scoring

### 1. Fidelity (blocking) — PASS

The source is a pattern LIBRARY of three `pub fn` helpers, zero `validator` declarations
(`grep -c '^\s*validator' stake-validator.ak` → 0), zero literals. Policy-bearing content
and its disposition:

| Source leg | Disposition | Verified |
|---|---|---|
| Credential identity of the checked withdrawal entry (`withdrawal_pair.1st == Script(withdraw_script_hash)`, source :61 and :76) | **Rendered** as `withdrawalScriptMatch` (artifact :114-117) | source read in full |
| Purpose check `Withdraw(Script(hash)) == rdmr_pair.1st` (source :57; utils.ak :24) | recorded gap — ScriptPurpose construction/inspection (header :76-81, LIMITATIONS karda) | utils.ak :24 read |
| Positional fetch `list.at(i)` under `expect Some` (source :33-37/:54-55/:59/:74; utils.ak :23) | recorded gap — no redeemers/withdrawals TxInfo view (header :66-75) | utils.ak :23 read |
| `Script(hash)` credential wrapper (source :52) | recorded gap — no locked spelling; equality over relocated comparable values (header :100-104, LIMITATIONS karda) | — |
| Callbacks `fn(Redeemer)->Bool` :31, `fn(Redeemer,Lovelace)->Bool` :50, applied :38/:63 | recorded gap — no expressible residue (header :81-88) | — |
| Pair projection `.1st/.2nd`, Lovelace plumbing :63 | recorded gap (LIMITATIONS karda) | — |
| Module docstring :1-10 | prose, not policy, not translated (CU-085 disposition) | read |

Every cross-file factual claim in the header was verified against the pinned snapshot:
`utils.ak:18-26` is exactly `get_withdraw_scripts_redeemer_at` with `expect Some(...)` at
:23 and the `Withdraw(Script(...))` purpose check at :24; the worked example
`validators/examples/stake-validator.ak` has `ExampleSpendRedeemer` with the two indices
at :8-11, the spend arm at :15-44, and `withdraw_amount == 0` at :42. Purpose recorded
`none` and never swapped — the source declares no endpoint (A9 clean). No silent
simplification: the one expressible Boolean leg is rendered, everything else is recorded.

### 2. Surface legality (blocking) — PASS

Forms used by the artifact: q slash comments (one `/` per line), one named pure lambda
`withdrawalScriptMatch:{[withdrawalCredential;withdrawScriptHash] ... };`, one
semicolon-sequenced binding `matching:...=...;`, `=` comparison, final name expression.
All are inside the authority's frozen set — "preserve q slash comments, symbol-key record
indexing, lambdas, application, Boolean atoms, semicolon sequencing, and projection
without lexical capture" (PHASE8-DESIGN-ACTIONS.html :1266-1270, sha256 prefix
`454ed2ab4878ebf5` verified) and the KRD-15 sanctioned list (comparisons included).
No imports line and no `exportValidator` registration = the KRD-17 no-export posture for
inexpressible purposes ("no-export as withholding the exportValidator registration — DO
(CU-084/CU-201 karda)"); the withdrawal/staking endpoint has no combinator (KRD-15(2),
frozen extension list is exactly module/imports:/constrType/cast/spendingValidator/
exportValidator). No pre-lock forms (no percent comments, no `plutus: v3` preamble, no
`on Tag:` dispatch, no validator block form), no dossier algebra, no Unicode glyphs
(`LC_ALL=C grep '[^ -~]'` → no matches). KRD-01 one-layer: locked layer only, cited in
header. Precedent: the accepted CU-084 (pilot r1), CU-085 (W4 r1), CU-089 (W1 r2)
karda artifacts from this same repo and commit use the identical no-entry pure-lambda
shape — verified by reading all three.

### 3. Idiomaticity (quality) — PASS

Naming lowerCamelCase `withdrawalScriptMatch` with short lowercase per-leg binding
`matching` (KRD-11); the parameter spelling `withdrawScriptHash` mirrors the source's own
`withdraw_script_hash` (not `withdrawal_`); layout and ` };` closing match the locked
fixture (`test/family/locked_fc01/family_vesting_claim.karda:3-7`); header comment style
matches KRD-02. The artifact is a structural sibling of the accepted same-repo twin
CU-085 (`.karda:105-121`), with subject, deviation disclosure, and net-relation
paragraphs in the same places. No deviation from accepted campaign precedent without
recorded justification — the header cites its precedents explicitly (:20, :97-99).

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (karda sections) audited:
- source sha256 `964a8ce3…` — reproduced by my own `shasum -a 256` ✓
- artifact sha256 `743eb029…` — reproduced ✓ (matches ask and coverage.jsonl :689)
- "no withdrawal/staking combinator sanctioned (KRD-15(2))" — style guide confirms ✓
- "the pinned repo's LICENSE was independently read (MIT, Anastasia Labs 2024)" —
  verified: pinned `LICENSE` head reads "MIT License / Copyright (c) 2024 Anastasia Labs" ✓
- net acceptance relation sentence present in both LIMITATIONS and the artifact header
  (:119-132) — KRD-17 requirement met; the "neither weaker nor stronger" claim is sound
  because the source module defines no endpoint and no surrogate predicate was invented ✓
- parse claims — reproduced (class 6 below) ✓

No overstated fidelity, no missing limitation, no fabricated verification data.

### 5. License/provenance (blocking) — PASS

All twelve A1 header keys present and correct (artifact :1-12): unit-id, corpus-row
CC-0083, repo, pin `dab059406035…`, path, source sha256 (verified), license MIT
(corpus-row value; W7 user-ruling disclosure judged per the ask — the header records the
ruled license verbatim and the lane additionally verified the upstream LICENSE, which is
true), purpose none, base-commit (matches campaign base), date 2026-09-30, lane
`w7-cu-0083-karda` (matches coverage.jsonl and the accepted `wN-cu-NNNN-karda`
convention of W1/W4), reviewer `queued` — correct for a first-round artifact (this W7 r1
is its first review; KRD-19(1)).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (karda section) records command `dune exec karda -- check <artifact>`
via `_build/install/default/bin/karda`, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`. I reproduced the gate myself:

```
$ _build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Identical diagnostic and exit — the route rejects at line 1 column 1 because the
pre-lock route does not accept slash comments (the locked fixture itself fails the same
way, style-guide verification note 2026-09-22).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (PHASE8 :1266-1270; KRD-15 list; KRD-17 no-export posture; three
accepted same-shape precedents CU-084/CU-085/CU-089 karda); (b) the parse failure is
reproduced by me and logged in VERIFICATION.md. The artifact is therefore eligible for
`accepted-pending-route`.

## Findings

None blocking in any of the six classes. Three non-blocking observations, recorded for
the controller:

- **O-1 (wording nuance, not a defect):** header :83-84 says "the locked surface has no
  function-valued parameters" — q lambdas/application are themselves sanctioned
  (PHASE8 :1266-1267), so the precise impossibility is that no `Redeemer` value can be
  produced or typed on this surface (no redeemer view, KRD-15(6); no datum spelling for
  it). The net claim (callbacks not renderable) is true, and the identical wording was
  accepted in the W4 CU-085 twin (`.karda:82-83`). No correction required.
- **O-2 (convention note):** KRD-19(2) literally spells lane ids `wave-<unit-slug>-karda`,
  but accepted campaign practice since W1 is `wN-cu-NNNN-karda` (CU-089 `w1-cu-089-karda`,
  CU-085 `w4-cu-0085-karda`, both ACCEPT in coverage.jsonl). The artifact follows accepted
  practice; consistent, no finding.
- **O-3 (unit-level reconciliation, controller-owned per KRD-18 / the ask):** the unit's
  languages declare divergent postures (adabasic fail-closed reject-all; cardalog
  accept-every-spending-context; pascard bare-accept spending; cabol rendered guards;
  karda no-entry residual lambda). Each cell's choice is individually disclosed; the
  karda cell discloses the divergence itself (LIMITATIONS karda, "Lane uncertainties").
  Per the ask this is a reconciliation item between the unit's languages, not a per-cell
  defect.

## Checks run (all executed 2026-10-02 from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact and corpus source — both match expected values.
2. Full read of corpus source `stake-validator.ak` (77 lines), `utils.ak` (:18-26 focus),
   and `validators/examples/stake-validator.ak` (worked example).
3. Full read of artifact `.karda` (133 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. `_build/install/default/bin/karda check <artifact>` — exit 1, diagnostic above.
5. `grep -c '^\s*validator'` on source lib file → 0 (no validator declared).
6. `head -5` of pinned repo LICENSE → MIT, Copyright (c) 2024 Anastasia Labs.
7. Non-ASCII scan of artifact → clean.
8. Read of locked fixture `test/family/locked_fc01/family_vesting_claim.karda`,
   style guide `sections/karda.md`, rubric `REVIEW-RUBRIC.md`, and PHASE8 authority
   lines 871-885/893-940/1256-1273 (sha256 prefix verified `454ed2ab4878ebf5`).
9. Read of precedent artifacts CU-084/CU-085/CU-089 `.karda` + their coverage.jsonl rows
   (all ACCEPT; CU-085 karda W4 r1 accepted-pending-route, sha `1eeea501…`).
10. grep of coverage.jsonl rows 686-690 for this unit (authored-pending-review, gate OK).

## What I did NOT check

- Did not run `dune build`/`make` (forbidden by the ask); the karda binary at
  `_build/install/default/bin/karda` was present and ran — no staleness finding.
- Did not execute any corpus code (read-only by law).
- Did not verify the corpus row's own license record in the corpus catalogue (the ask
  states the license question was settled by the user on 2026-09-30; I judged the
  disclosure only).
- Did not review the sibling .cabol/.pascard/.abas/.clog artifacts of this unit (out of
  scope for this per-artifact review); their postures are noted only as the O-3
  reconciliation context.
- Did not check the campaign ledgers' internal consistency beyond reading the rows cited
  above; I wrote to no ledger.
- Could not and did not consult the translator's self-report (bias control, plan §9);
  SOURCE.md/LIMITATIONS.md claims were audited against reality, not credited as proof.
