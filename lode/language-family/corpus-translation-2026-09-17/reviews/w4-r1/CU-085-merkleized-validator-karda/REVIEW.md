# Senior review — CU-085-merkleized-validator × karda (W4 round 1, T-21)

**VERDICT: ACCEPT — record as `accepted-pending-route`.** **a6_confirmed: true.**
Zero blocking findings across the six rubric classes; four non-blocking
observations (O-1..O-4) recorded below.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction (fourth substitution, CLAUDE.md); date 2026-09-28; campaign base
  commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W4 review round 1
  (campaign plan T-21). Reviewer is not the author lane.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.karda`
  (sha256 `1eeea50188d358546bf74959f239174d431844a9b7fbf65122cee4b5be9a3271` —
  verified, matches the ask).
- **Source of record:** `…/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/merkelized-validator.ak`
  — read in full (121 lines, `wc -l` = 121), sha256
  `249ba161d14bf0645c5589e0b206d45331c5198868b78c05d1946d0c23d3b2e4` verified
  against the ask and SOURCE.md. License MIT confirmed at the pinned commit
  (`LICENSE` head: "MIT License / Copyright (c) 2024 Anastasia Labs").
- **Bias control honored:** the translator self-report was not in the repo and
  was not requested or reconstructed. SOURCE.md/LIMITATIONS.md claims were
  audited against reality; none was credited as proof.

## Six scored classes

### 1. Fidelity — PASS (no finding)

Every policy-bearing element of the source traces to the artifact or to a
recorded gap. The source's entire policy content is three equality checks plus
the fetch-purpose check inside the kept-as-contract helper:

| Source element | Disposition | Evidence |
|---|---|---|
| `expect coerced_input == function_input` (source:73) | rendered — `delegatedInputMatch` (artifact:105-108) | factoring shared with :98 disclosed at artifact:97-104 |
| `coerced_input == function_input` return (source:98) | rendered — same kernel, disclosed | artifact:98-99 "shared by delegated_compute (line 73) and delegated_validation (line 98)" |
| `result == computed_result` (source:110) | rendered — `computationResultMatches` (artifact:118-121) | argument order immaterial: symmetric equality |
| fetch `get_withdraw_scripts_redeemer_at` (utils.ak:18-26: `list.at` under `expect Some` :23, `expect Withdraw(Script(h)) == rdmr_pair.1st` :24) | kept as contract, recorded | artifact:63-71; LIMITATIONS.md:59; utils.ak read and verified |
| coercer/computation/validation callbacks (source:58-59, 69, 76, 106, 118) | unspellable, recorded | artifact:79-87; LIMITATIONS.md:61 |
| generic records `ComputationRedeemer<a,b>` :37-40, `ValidationRedeemer<a>` :45-47 | undeclarable, recorded | artifact:74-79; LIMITATIONS.md:60 |
| `output_data_coercer(result)` return (source:76) | value plumbing, recorded unrendered | artifact:102-104; LIMITATIONS.md:63 |
| `validation_withdrawal_wrapper` body (source:116-121) | no expressible residue, recorded | artifact:84-86, 116-117; LIMITATIONS.md:62 |
| docstring prose (source:1-17) | not translated, recorded as non-policy | artifact:87 |

No operator inversion is possible (both kernels are symmetric equality); no
literal exists in the source's executable policy to drop (the `[1,2,3,4,5]→15`
example at source:26-36 is `///` docstring prose — see O-3). No silent
simplification found; no surrogate predicate replaces the fetch protocol or
callbacks. Net acceptance relation is stated (artifact:123-131,
LIMITATIONS.md:65) in the KRD-17-required "neither weaker nor stronger" form,
matching the accepted CU-086/CU-089 wording for a purposeless library.

Purpose: recorded `none` because the source declares no validator entry of its
own (verified: no `validator` block in merkelized-validator.ak; the consumers
at `validators/examples/merkelized-validator.ak:19-91` — spend arm 19-53,
withdraw arms 61-74 and 78-91, all line ranges verified by full read — own the
spending/withdrawal purposes). Not a swap; follows the accepted same-repo
precedent CU-089 (`.karda:8`, w1-r2 ACCEPT). See O-4.

### 2. Surface legality — PASS (no finding)

Every form in the artifact is sanctioned; nothing invented; no cross-language
leakage; single (locked) layer per KRD-01:

- `/`-comment header and per-lambda doc comments — KRD-02; fixture
  `test/family/locked_fc01/family_vesting_claim.karda:1,9,15`.
- `name:{[p;q] … };` two-parameter q lambda — fixture:3; artifact:105,118.
- `binding:expr;` statement — Phase 8 authority adapter (`fields:constrFields maybeData;`)
  and CU-084 `.karda:58`; artifact:106,119.
- `=` equality — sanctioned by the Phase 8 authority's own PlutusV3 adapter
  (`require["Expected Just";0=constrTag maybeData];`,
  `require["Not a spending script";1=constrTag scriptInfo];`, PHASE8
  "Karda actions" §LD-K3) and within KRD-15's "comparisons".
- Bare Boolean binding as lambda result — CU-084 `.karda:60` (`mintedOrBurnt`)
  and CU-089 `.karda:80` (`ordered`), both accepted; the adapter's `unwrapJust`
  likewise ends in a value expression. KRD-07's `1b`-termination rule governs
  `require`-guard validator policies; these are unregistered pure helper
  lambdas, for which the accepted precedent shape governs.
- No imports line / no registration — KRD-17 no-export posture, CU-084/CU-086/
  CU-089 disposition (all three read; all three accepted).
- No pre-lock vocabulary present (no `%` comments, no `plutus: v3`, no `on Tag:`,
  no dot paths, no retired dossier algebra) — KRD-01/KRD-13 satisfied by
  inspection of the full artifact.
- Identifiers (`matching`, `delegatedInputMatch`, `computationResultMatches`,
  `withdrawalInput`, `delegatingInput`, `computedResult`, `declaredResult`) are
  free lowerCamelCase names per KRD-11; no keyword collision found in
  `src/karda/` reserved-word material (migration.ml retired keywords are
  statement-leading uppercase forms).

Route behavior correctly not treated as the legality test: the base-commit
route rejects the locked surface itself (see class 6).

### 3. Idiomaticity — PASS (no finding; one cosmetic observation O-1)

The artifact reads like the accepted same-repo precedents: it is shape-identical
to CU-089's `closedRangeValid` (slash-comment doc block + pure two-parameter
Boolean lambda + ` };` close) and CU-084's `validateMintMinimal`. Naming is
lowerCamelCase (KRD-11); the per-leg binding `matching` follows the short
lowercase leg-binding idiom (fixture:4-5). Parameter-relocation of source
arguments is the recorded CU-084-amounts / CU-089-resolved-bounds convention,
cited in the artifact itself (artifact:93-94).

### 4. Honesty — PASS (no finding)

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md (karda) audited:

- "121 lines" (artifact:21) — `wc -l` = 121 ✓.
- "a case-insensitive search for merkle over the file returns zero occurrences,
  and over the repo's lib and validators trees at this commit returns no file"
  (artifact:21-24, LIMITATIONS.md:65,69) — `grep -ic merkle <file>` → 0;
  `grep -ril merkle lib validators` → no output ✓.
- "no merkle tree, no proof, and no hashing" (artifact:21-22) — only
  hash-adjacent occurrences are the `ScriptHash` type import/params
  (source:19,55,83); no hash builtin calls ✓.
- utils.ak:18-26 fetch description (artifact:46-49) — verified verbatim
  against utils.ak ✓.
- Example-file line ranges (artifact:44-45) — verified ✓.
- All source line cites (37-40, 45-47, 53-77, 81-99, 104-111, 116-121, 73, 76,
  98, 110, 1-17) — verified against the full read ✓.
- Precedent citations: CU-084 kept its Mint-purpose fetch as contract
  (CU-084 `.karda:40-48` ✓), CU-086 generics/function-parameter disposition
  (CU-086 `.karda:70-81` ✓), CU-084 amounts / CU-089 resolved-bounds
  parameter-relocation (CU-084 `.karda:38-39`, CU-089 `.karda:69-70` ✓) —
  and all three precedents are genuinely accepted (review dossiers:
  pilot-r1 CU-084 ACCEPT/a6-true; w1-r1 CU-086 ACCEPT/a6-true; w1-r2 CU-089
  ACCEPT/a6-true).
- KRD cites (KRD-15(6), KRD-06, KRD-14, KRD-17, KRD-18) — all exist in
  `sections/karda.md` and say what is claimed ✓.
- VERIFICATION.md karda entry — reproduced exactly by me (class 6) ✓.
- Divergent purpose records across the unit's five languages are disclosed, not
  hidden (LIMITATIONS.md:66, "Lane uncertainties") ✓.

Nothing overstated; nothing fabricated; LIMITATIONS.md exists and its karda
section carries the required net-acceptance-relation sentence.

### 5. License / provenance — PASS (no finding)

Artifact header (artifact:1-12) carries all required fields with values
matching the ask and reality: unit id, corpus row CC-0085, repo, pin
`dab0594…`, path, source sha256 (byte-verified), license MIT (verified at the
pinned commit's LICENSE), base commit `2c2700dcc4b…` (matches the campaign
pin), date 2026-09-28, lane `w4-cu-0085-karda` (unit-based, KRD-19(2)
conformant with the attested `w1-cu-NNNN-karda` accepted format). Reviewer
field reads `queued (a senior review is pending; you never self-accept)`
(artifact:12) — `queued` is correct for a first-round artifact and no reviewer
id is self-filled; the parenthetical is byte-identical across all 18 W4 karda
artifacts (verified by survey), i.e. a wave convention, not a per-artifact
deviation (O-2). SOURCE.md mirrors the header block. MIT license hygiene: no
GPL/AGPL involvement.

### 6. Parse evidence — PASS (no finding); A6 determination

VERIFICATION.md (karda section, lines 30-35) records command, exit 1,
mechanical state `parse-rejected-route-prelock`, and first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character` —
exactly the rubric's expected shape. Reproduced by me, from
`/Users/angerman/Projects/zw3rk/cabol`, using the ask's exact command:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
$ echo $?
1
```

The binary existed and was not stale for this purpose (it reproduced the
recorded diagnostic byte-for-byte); no dune build or make was run. Baseline
confirmation: the locked fixture itself gets the identical rejection
(`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
→ exit 1, same diagnostic; fixture sha256 `ad279f33…` matches the style-guide
pin), so the artifact's rejection is the route rejecting the locked
slash-comment surface at line 1 column 1 — A6 evidence, not a defect.

**a6_confirmed = true:** (a) every locked-surface form the artifact uses is
authority-sanctioned (class 2 list above); (b) the parse failure is reproduced
here and logged in VERIFICATION.md. Per the verdict law, ACCEPT records as
`accepted-pending-route`.

## Non-blocking observations (no rubric class breached)

- **O-1 (cosmetic, no style-rule id violated):** sibling lambda names mix
  grammatical categories — `delegatedInputMatch` (noun phrase) vs
  `computationResultMatches` (verb clause). Both are KRD-11-lowerCamelCase;
  no rewrite required. If a revise lane ever touches the file for other
  reasons, `delegatedInputMatches` would harmonize.
- **O-2:** reviewer field spelled `queued (a senior review is pending; you
  never self-accept)` rather than bare `queued` — uniform across all 18 W4
  karda artifacts (surveyed), starts with `queued`, no self-filled id;
  correct for round 1. Noted for the controller's A11/A12 fill-in only.
- **O-3:** the karda header records the module docstring (source:1-17) as
  un-translated prose but does not separately enumerate the type-level
  docstrings (source:23-36 incl. the `[1,2,3,4,5]→15` summation example,
  :42-47, :49-52, :79-80, :101-103, :113-115); the cabol/pascard/cardalog
  sections of LIMITATIONS.md do enumerate the summation example. Docstrings
  are non-policy prose — no fidelity duty attaches — so this is a
  completeness asymmetry only.
- **O-4:** purpose-token divergence across the unit's five languages (karda
  `none` per accepted CU-089 precedent; adabasic `spending`; pascard
  clauseless; cardalog `spending+withdrawal`; cabol none-with-disclosed
  spending wrapper). The karda LIMITATIONS section discloses the divergence
  and flags it for controller reconciliation (KRD-18). This is controller
  business per KRD-18/PAS-20/CLG-18; it is not a karda-cell finding.

## Checks run (all executed in this review)

1. `shasum -a 256` artifact → `1eeea501…a3271` (matches ask).
2. `shasum -a 256` source → `249ba161…3b2e4` (matches ask + SOURCE.md).
3. Full read of the source (121 lines) and the artifact (131 lines).
4. `grep -ic merkle` on source → 0; `grep -ril merkle lib validators` at the
   pinned commit → no files.
5. `grep -inE "hash|blake|sha|merkle"` on source → only `ScriptHash` type
   occurrences (:19,:55,:83); `wc -l` → 121.
6. Full read of `lib/aiken-design-patterns/utils.ak` (fetch helper at :18-26
   verified) and `validators/examples/merkelized-validator.ak` (spend 19-53,
   withdraws 61-74/78-91 verified).
7. `_build/install/default/bin/karda check <artifact>` from the repo root →
   exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected
   character` (matches VERIFICATION.md exactly).
8. `_build/install/default/bin/karda check test/family/locked_fc01/
   family_vesting_claim.karda` → exit 1, identical diagnostic; fixture
   sha256 `ad279f33…b6153` matches the style-guide pin.
9. Read of the Phase 8 authority "Karda actions" (LD-K1/K2/K3 incl. the
   PlutusV3 adapter source sanctioning `=` equality and `name:expr;`
   bindings); read of `sections/karda.md` in full (KRD-01..KRD-19);
   read of the locked exemplar.
10. Read of precedent artifacts CU-084/CU-086/CU-089 `.karda` in full and
    their review-dossier verdict headers (pilot-r1 ACCEPT; w1-r1 ACCEPT;
    w1-r1 REVISE → w1-r2 ACCEPT).
11. W4 reviewer-field survey: all 18 `lane: w4-` karda artifacts carry the
    identical `queued (…)` spelling.
12. `head -5 LICENSE` at the pinned upstream commit → MIT.

## What I did NOT check

- The other four language artifacts of this unit (cabol/pascard/adabasic/
  cardalog) — out of scope for this karda cell; their VERIFICATION.md entries
  were not reproduced.
- No dune build or make was run (ask forbids); the pre-existing
  `_build/install/default/bin/karda` binary was used as named and reproduced
  the recorded diagnostic, so staleness was not an issue in practice.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) were neither read for state
  nor modified (review-log.jsonl was not present at the tried path); the
  precedent verdicts above come from the review dossiers under `reviews/`,
  which are reviewer output, not translator self-report.
- The controller-side purpose-token reconciliation (O-4) was not decided
  here.
- No semantic execution of the artifact or corpus code (corpus root is
  read-only; never executed).
