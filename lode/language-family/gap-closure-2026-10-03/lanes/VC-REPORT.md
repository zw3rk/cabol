# V-C lane report — cabol value/multi-asset CALL catalogue

Worktree `cabol-vc-gap01`, branch `family/vc-gap01`, branch point
`0de2afb39` (WO diff base for pre-existing breakage: `28895d532`).
Work order: `work-orders/WO-VC.md`; laws: `work-orders/COMMON-LAWS.md`.

> **Round 2 — review-response status.** The round-1 review
> (`lode/critical-review/gap-closure-w1/vc/REVIEW.md`) returned REJECT
> because five of the eleven new probes failed **end-to-end compilation
> in the unbounded configuration** with
> `error: [BE-CPS-WF] Free variable in CPS (compiler bug)` and the
> report nowhere disclosed it. This section is that disclosure, now
> explicit. **History (the failing commands, at round-1 HEAD
> `9876dfb89`, as run by the reviewer):** a minimal SPENDING contract
> whose LINKAGE declares no bounds, compiled with
> `DUNE_CACHE=enabled direnv exec . dune exec cabol -- compile <prog>
> --output out.uplc`, exited 1 for `count-output-assets`
> (`cao_pol_zero_20`, `cao_tok_one_7`), `count-input-assets`
> (`cai_pol_zero_20`, `cai_tok_one_7`), `count-mint-assets`
> (`cam_pol_zero_20`, `cam_tok_one_7`),
> `count-tx-outputs-at-script-with-asset` (`cwa_zero_7`) and
> `count-tx-inputs-at-script-with-asset` (`cwi_zero_7`); the six
> sums/nth probes and every bounded configuration exited 0. **Root
> cause:** the three unbounded walkers referenced loop constants
> before any `TLet` bound them — `inner_one` was never bound at all,
> `outer_zero`/`zero_v` were bound after the `fix` terms that embed
> their references (`src/cps/transform_v3_helpers.ml`,
> `vc_count_value_assets`, `vc_count_side_at_script_with_asset`).
> **Fix (this round, commit `11f583cc8`):** all three constants are
> now bound before the fix terms, following the pre-existing
> `count_outputs_at_script_lookup` idiom. **Verification:** the new
> compile-level gate (F2 below) fails against the pre-fix helpers
> with exactly the five reviewer-reported free variables
> (`cao/cai/cam_pol_zero_*`, `cwa/cwi_zero_*`) and passes with the
> fix; the five probes now compile exit 0 unbounded and bounded via
> `dune exec cabol -- compile`. F2 (compile-level tests), F4
> (column pinning) and the F3 note are also addressed this round —
> see §3 and §6.

## 1. Summary

Eleven new CALL probes extend the cabol builtin catalogue with per-side
value folds, whole-side lovelace sums, per-asset presence censuses,
distinct-asset enumeration of a single Value, and runtime-indexed
positional asset reads. The carrier is the existing
`CALL "<name>" USING <operands> RETURNING <target>.` syntax — no new
statement grammar; every existing name keeps its exact argument shape
and lowering; the additive-only grammar/parse surface is unchanged
(zero parser changes).

Files touched:

- `src/cps/transform_v3_helpers.ml` — new "V-C gap-closure value
  probes" section (shared side-fold builders + per-probe lookups),
  `.mli` signatures appended; round 2: loop-constant binding order fix
  in the two unbounded walkers (review F1).
- `src/cps/transform.ml` — 11 CALL builder functions + 11 dispatch
  table rows.
- `test/test_call_cps.ml` — 14 new tests (positive lowering +
  bounded/unbounded shape + located diagnostics); round 2: 13 new
  compile-level gate tests (full pipeline per CALL name, unbounded +
  bounded) and `col_start` pinning in the located-diagnostic helper
  (review F2 + F4).
- `test/test_call_statement.ml` — parse-shape test pinning all 11
  spellings, arities, RETURNING targets.
- `test/dune` — round 2 only: `cabol_backend` added to the
  `test_call_cps` library list (one-word additive change) so the
  compile-level gate can drive the real backend in-process. This file
  is outside the WO ACL letter; disclosed and flagged for controller
  ratification in §6.8.
- `lode/language-family/gap-closure-2026-10-03/lanes/VC-REPORT.md` —
  this file.

Commits (this branch, in order):

1. `defd65a72` — gap-closure(VC): 11 new value/multi-asset CALL probes
2. `5e49faab6` — gap-closure(VC): value-level + located-diagnostic tests
3. `9876dfb89` — gap-closure(VC): land the delta-shape fix for the
   bounded with-asset scan
4. `7f9879c59` — this report's round-1 commit
5. `11f583cc8` — gap-closure(VC): bind loop constants before the fix
   terms (review F1) — round 2
6. `4996ad6fe` — gap-closure(VC): compile-level gate per new CALL
   name; pin diagnostic column (review F2 + F4) — round 2
7. the round-2 report update commit (the commit carrying this text)

## 2. Semantics table

All probes RETURNING an integer; all fail closed on malformed value
shapes (a `PUnMapData` on a non-Map errors at runtime — 0 is never
substituted for malformed structure, matching the existing probes).
Absent map keys contribute 0 (the established probe semantics, since
ledger-normalized Values carry no zero entries).

| Surface spelling | USING | Return | Lowering (one sentence) | Missing/malformed behavior |
|---|---|---|---|---|
| `sum-output-value-of-asset` | policy, name | integer amount | fold over all `txInfo.outputs` (bounded `TailList` scan when `OUTPUTS OCCURS` declared, `fix` walker otherwise), reading each `value` via the bounds-aware two-level asset lookup and accumulating with `PAdd` | absent key contributes 0; malformed value shape errors at runtime |
| `sum-output-value-of-asset` `""` `""` | empty literals | integer lovelace | same fold with `lovelace_of_value_pairs_lookup` per output (the established empty-key lovelace convention) | as above |
| `sum-reference-input-value-of-asset` | policy, name | integer amount | fold over `txInfo.referenceInputs` (TxInInfo wrapper: resolved TxOut at field 1), same per-entry asset lookup and accumulation | reference inputs have no declared value-map bound names, so each per-entry read keeps its two-level map walkers; absent key → 0; malformed → runtime error |
| `sum-reference-input-value-of-asset` `""` `""` | empty literals | integer lovelace | same fold with the lovelace read per resolved value | as above |
| `sum-input-lovelace` | — | integer lovelace | fold over all `txInfo.inputs`, summing each resolved value's lovelace entry (occurs-bounded scan / `fix` walker) | absent ADA entry reads 0; malformed → runtime error |
| `sum-output-lovelace` | — | integer lovelace | the outputs-side mirror | as above |
| `count-tx-outputs-at-script-with-asset` | script-hash, policy, name | integer count | fold over outputs: per output whose payment credential is a `ScriptCredential` matching the hash, compare the `(policy,name)` quantity with `0 < amount` and add a 0/1 delta (delta shape: one `PAdd`, one tail per slot — no decision-point duplication) | non-carrying or non-matching outputs contribute 0; malformed → runtime error |
| `count-tx-inputs-at-script-with-asset` | script-hash, policy, name | integer count | inputs-side mirror over resolved inputs | as above |
| `count-output-assets` | N (compile-time integer literal) | integer count | decode `txInfo.outputs[N].value` and count its distinct `(policy,name)` entries — outer policy walk × inner token walk, bounded by declared `OUTPUT-VALUE-{POLICIES,TOKENS}` `OCCURS` bounds, two `fix` walkers otherwise | a malformed (non-Map) value errors at runtime; an empty inner map contributes 0 |
| `count-input-assets` | N (literal) | integer count | the same census over `txInfo.inputs[N].resolved.value` (bounded by `INPUT-VALUE-*` bounds) | as above |
| `count-mint-assets` | — | integer count | the same census over `txInfo.mint` (bounded by `MINT-VALUE-*` bounds) | as above |
| `value-of-nth-input-asset` | i (any runtime integer operand), policy, name | integer amount | `fix` walker over inputs decrementing i (`PEq` against 0, `PSub` per step), reading the matched element's value via the bounds-aware asset lookup; the LINKAGE index operand is unwrapped once like every CALL integer operand | **out-of-range or negative index fails closed** with `TError "value-of-nth-input-asset: input index out of range"` — the runtime analogue of a literal `HeadList` past the end; empty policy/name literals walk the `(empty, empty)` ledger ADA key (the element's lovelace) |
| `value-of-nth-output-asset` | i (runtime), policy, name | integer amount | outputs-side mirror, `TError "value-of-nth-output-asset: output index out of range"` on exhaustion | as above |

Malformed use of any new name refuses at transform time with a typed
`Located` diagnostic carrying the CALL statement's exact
`file:line:col` (e.g.
`vc_malformed.cabol:18:9: value-of-nth-output-asset requires (index,
policy, name) and a RETURNING variable`). The pre-existing catalogue
keeps its bare `InvalidCallUsage` channel — additive-only.

### Naming decisions recorded against the WO coverage targets

- **Per-asset sums on each side** — outputs and reference inputs ship
  as the new names above. The inputs-side and mint-side targets are
  already closed by the existing `value-spent-of-asset (policy, name)`
  and `value-of-mint-asset (policy, name)`; adding
  `sum-input-value-of-asset` / `sum-mint-value-of-asset` would have
  shipped two catalogue names with byte-identical lowerings, so the
  lane maps those two WO targets onto the existing names instead
  (constraint 2: "new names must not shadow existing ones"; the FE
  lanes can cite either spelling).
- **Per-asset quantity of one positional input/output** — covered at
  compile-time indices by the existing `value-of-{input,output}-asset
  N policy name` (and per-index lovelace via the empty-literal
  convention); the genuinely-new half the census class lacked — a
  runtime index — ships as `value-of-nth-{input,output}-asset`.
- **Lovelace per side** — at-script and per-index lovelace already
  exist (`sum-{input,output}-value-at-script h "" ""`,
  `value-of-{input,output}-asset N "" ""`); the missing piece was the
  unfiltered whole-side sum, shipped as `sum-{input,output}-lovelace`.
- **Value-level equality (WO target 5, documentation deliverable).**
  A translation expresses "value equality" through quantity
  comparisons exactly as follows. For a fixed, contract-relevant
  asset set A (typically the set the datum declares):
  `sum-{side}-value-of-asset p n` for each `(p,n) ∈ A`, compared with
  the expected quantity (datum-declared or the other side's sum).
  Presence on a side without a known expected quantity uses
  `count-tx-{inputs,outputs}-at-script-with-asset` ≥ 1, and the
  bounded shape of an expected value is checked with
  `count-{output,input,mint}-assets` against the declared asset
  count. What the probes cannot do without enumeration: quantify
  over unknown asset identities — "the two sides carry exactly the
  same assets and nothing else" needs the full asset set to be fixed
  by the contract (a datum-declared expectation enumerates it); a
  count probe bounds the asset count but cannot name unlisted assets,
  so a side carrying an extra asset outside A is only caught when the
  contract also asserts `count-*-assets = |A|` (bounded) — which is
  exactly why the enumeration probes ship alongside the sums.

## 3. Test evidence

Commands (serialized, shared dune cache per the host-load law). Round-2
runs are marked; round-1 evidence is retained below as history.

**Round 2 (at `4996ad6fe` + report commit):**

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → green (exit 0),
  re-run after every edit.
- `DUNE_CACHE=enabled direnv exec . dune exec -j 1
  test/test_call_cps.exe` → `Ran: 142 tests … OK` (115 pre-existing +
  14 round-1 + 13 new compile-gate tests). The 13 compile-gate tests
  each drive a full-pipeline `Backend.Compile.compile_from_cps` per
  new CALL name (the same entry point `dune exec cabol -- compile`
  uses) in the unbounded AND the bounded configuration — 26 end-to-end
  compiles per suite run.
- `DUNE_CACHE=enabled direnv exec . dune exec -j 1
  test/test_call_statement.exe` → `Ran: 4 tests … OK`.
- **Compile-gate regression check (F2 blindness cure, run at round-2
  HEAD):** with the pre-fix `transform_v3_helpers.ml` temporarily
  restored (`git show 208f337d6:src/cps/transform_v3_helpers.ml`), the
  same suite fails with exactly the five reviewer-reported free
  variables —
  `test_vc_compile_cao_free … cao_pol_zero_20`,
  `test_vc_compile_cai_free … cai_pol_zero_20`,
  `test_vc_compile_cam_free … cam_pol_zero_20`,
  `test_vc_compile_cwa_free … cwa_zero_7`,
  `test_vc_compile_cwi_free … cwi_zero_7` —
  `FAILED: Cases: 142 … Failures: 5`; with the fix, all 142 pass. The
  round-1 transform-shape tests alone stayed green against the broken
  walkers (that was F2's point).
- `DUNE_CACHE=enabled direnv exec . dune test -j 1` (full suite) →
  exit 1 with 48 test executables OK (including `test_call_cps.exe`
  Ran: 142 OK and `test_call_statement.exe` Ran: 4 OK inside the full
  run) and 7 executables FAILED: `test_constant_provenance`
  (Cases 10 / 2 failures), `test_cps_producer_seams` (18 / 6 errors),
  `test_threshold_v2` (19 / 1), `test_flagship_envelope` (16 / 1),
  `test_a4g_fc05_residual` (20 / 1), `test_blaster_theorem_keywords`
  (7 / 1), `test_pascard_pc03_installed_api` (3 / 1). All seven are
  in the round-1 base-attested pre-existing set (§ round-1 table
  below — each demonstrated failing at base `0de2afb39` in round 1);
  the failing set is a strict subset of round 1's nine
  (`test_driver_d2` and `test_l4_public_compile` passed this run), and
  the intra-suite failure counts fluctuate run-to-run exactly as the
  round-1 contention analysis described. No failure touches this
  lane's diff (`transform_v3_helpers.ml`, `test_call_cps.ml`,
  `test/dune`).
- `DUNE_CACHE=enabled direnv exec . make test-golden-uplc` → exactly
  one failure, `always_accept - UPLC differs from golden` (shell exit
  2; the make log prints `[Makefile:602: test-golden-uplc] Error 1`;
  the diff is the pre-existing v3-shape drift round 1 reproduced
  byte-identically at the base commit). No new golden
  diffs: the golden corpus recompiles `test/contracts/` +
  `examples/**`, and the lane adds no new contract files.
- `DUNE_CACHE=enabled direnv exec . make compile-examples` → exit 2,
  `examples: 92 passed, 160 failed` (252 compiled, same total as
  round 1's `86 passed, 166 failed`). The split moves within the
  contention noise round 1 documented (per-file ✗ membership varies
  run-to-run; summary counts were the round-1 base-vs-HEAD criterion).
  No compile delta is reachable from this corpus: none of the 11 new
  CALL names occurs anywhere under `examples/` or `test/contracts/`
  (grep, run this round), and the two functions the F1 fix edits are
  referenced only by the new census lookups — the pass/fail movement
  is the documented pre-lock-route rejection class (✗ dominated by
  `examples/corpus-idiomatic/**`, `midnight/**`, …, three sampled ✗
  files recompiled individually: exit 1 each, the designed route
  rejection).

**Round 1 (at `9876dfb89`; retained as history):**

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → green (exit 0)
  at commit `defd65a72` and re-run green at `5e49faab6`.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1` (full suite) →
  exit 1 with **74 test executables OK** (including the aggregate
  runner line `OK: Cases: 759 Skip: 2`) and 9 executables FAILED;
  all 9 demonstrated pre-existing or contention-only (see §6). All
  lane-touched suites pass: `test_call_cps.exe` Ran: 129, OK (115
  pre-existing + 14 new), `test_call_statement.exe` Ran: 4, OK.
- `DUNE_CACHE=enabled direnv exec . make test-golden-uplc` → exit 1
  with exactly one failure, `always_accept - UPLC differs from
  golden`; reproduced byte-identically at the base commit
  (`0de2afb39`) with the same single failure — pre-existing golden
  drift, zero new golden diffs from this lane. No new goldens are
  required: the golden corpus recompiles `test/contracts/` +
  `examples/**` sources against committed goldens, and the lane adds
  no new contract files (not in the ACL).
- `DUNE_CACHE=enabled direnv exec . make compile-examples` → exit 2,
  `examples: 86 passed, 166 failed` — reproduced with the identical
  count at the base commit (`0de2afb39`, full-project build,
  `examples: 86 passed, 166 failed`). The 166 are the locked-surface
  corpus artifacts (`examples/corpus-idiomatic/**`, `midnight/**`,
  `plutarch/**`, …) that reject on the pre-lock route by design
  (style-guide A6; the campaign's 618 accepted-pending-route rows).
  Caveat recorded honestly: the gate compiles 252 contracts as
  separate `dune exec` subprocesses, and per-file membership in the
  ✗ list is contention-noisy — two noisy runs showed different ✗
  subsets (e.g. `complex/treasury.cabol`, `opshin/multisig.cabol`),
  but all ten sampled differing files pass when compiled individually
  at BOTH commits (exit 0 each), and the quiet-machine summary counts
  are identical at base and HEAD. No compile delta from this lane.
- Pre-existing-failure demonstration method: for each failing
  executable, the same executable was built and run at a clean
  checkout of the branch base `0de2afb39` (temporary git worktree,
  removed afterwards) — failure counts at base in the table below.

Failing-executable evidence (base = `0de2afb39`, HEAD isolated =
this branch, run alone after the full suite):

| Executable | Base result | HEAD isolated result | Verdict |
|---|---|---|---|
| `test/backend/test_cps_producer_seams.exe` | FAILED 18 cases / 11 errors | FAILED 18 / 11 | pre-existing |
| `test/backend/test_constant_provenance.exe` | FAILED 10 / 4 errors | FAILED 10 / 4 | pre-existing |
| `test/family_driver/test_driver_d2.exe` | FAILED 50 / 3 failures | FAILED 50 / 2 | pre-existing (flaky count, failing both) |
| `test/pascard/test_flagship_envelope.exe` | FAILED 16 / 1 | FAILED 16 / 1 | pre-existing |
| `test/pascard/test_threshold_v2.exe` | FAILED 19 / 1 | FAILED 19 / 2 | pre-existing |
| `test/blaster_theorem_keywords.exe` | FAILED 7 / 1 | FAILED 7 / 1 | pre-existing |
| `test/adabasic/test_a4g_fc05_residual.exe` | FAILED 20 / 1 | FAILED in full run 20 / 1 | pre-existing |
| `test/pascard/test_pc03_installed_api.exe` | FAILED 3 / 1 | FAILED in full run 3 / 1 | pre-existing |
| `test/adabasic/test_l4_public_compile.exe` | OK 28 (5.55 s) | OK 28 (13.85 s) | contention-only flake: failed once inside the full suite, passes isolated at both base and HEAD |

## 4. Fixture pin check

Round 2 re-verified at `4996ad6fe` + report commit: the five sha256
digests are byte-identical to the round-1 pins below, and all five
route commands exit 1 with byte-identical diagnostics (the cabol tail
is quoted verbatim below). Round-1 before/after record retained:

sha256 before (recorded at branch point, before any edit) and after
(all five committed files byte-identical):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits (before / after):

| Route | Before | After |
|---|---|---|
| `dune exec cabol -- parse …claim.cabol` | exit 1 | exit 1 (same diagnostic at 10:36, `USAGE DATA TAG 0`) |
| `dune exec pascard -- parse …claim.pascard` | exit 1 | exit 1 |
| `dune exec adabasic -- parse …claim.abas` | exit 1 | exit 1 |
| `dune exec karda -- check …claim.karda` | exit 1 | exit 1 |
| `dune exec cardalog -- check …claim.clog` | exit 1 | exit 1 |

Route outputs were diffed byte-for-byte before vs after: all five
IDENTICAL. The cabol diagnostic tail (verbatim):

```
  10 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
```

## 5. GAP-class retirement claim

Census: `gap-closure-2026-10-03/census-stage0.json` (cabol column):

- **`value-multi-asset` (cabol 91, the campaign's #1 class)** —
  retired for the read+fold+compare probe surface: per-side unfiltered
  sums (outputs, reference inputs), whole-side lovelace, per-asset
  presence census at script (both sides), per-Value distinct-asset
  enumeration, and quantity-comparison value equality as documented in
  §2. Unblocks LIMITATIONS bullets of the shape "cannot read/fold
  output-side value", "cannot compare value totals against the
  expected amount", "cannot verify the pool token is present".
- **`reference-input-access` (cabol 22)** — narrowed: reference-input
  VALUE access now exists (sum + presence via the same probes);
  reference-input datum reads already existed
  (`read-reference-input-datum-field-*`). Remaining within the class:
  reference-input identity/credential views (P1 self-identity class).
- **`positional-io-access` (cabol 7)** — narrowed to near-retirement:
  compile-time positional asset reads already existed; the
  runtime-indexed reads (`value-of-nth-*`) remove the remaining
  "cannot access the i-th element at runtime" value bullets. Remaining
  in the class: positional access to non-value TxOut fields (address,
  datum) at runtime indices — a different probe family.
- **`mint-field-views` (cabol 34)** — narrowed: per-asset mint
  quantity (existing), distinct-asset mint census (new), whole-mint
  shape checks via counts. Remaining in the class: minting-policy
  self-identity (P1 class), non-spending-purpose minting boundaries.

## 6. Uncertainties / findings

1. **First-draft bug, fixed and pinned by tests.** The first draft of
   the bounded with-asset census re-embedded the rest-scan term at
   every decision point (match/no-match/skip), growing the unrolled
   scan tree with the declared slot count (2 slots → 4 static
   `PAdd`s). Shipped shape is the delta form used by
   `bounded_count_outputs_at_script_lookup` (one `PAdd`, one tail per
   slot); the bounded-shape tests pin the per-slot counts so a
   regression of that shape fails the suite.
2. **Reference inputs keep map walkers under a declared side bound.**
   `INPUT/OUTPUT/MINT-VALUE-{POLICIES,TOKENS}` bound names have no
   reference-input counterparts, so a reference-input sum honors the
   side `OCCURS` bound (no side walker) but each per-entry asset read
   uses the recursive two-level map lookup (2 `fix` terms per slot).
   The test documents and pins this. Adding
   `REFERENCE-INPUT-VALUE-*` bound names would be a further additive
   optimization; left out of this lane's scope.
3. **Dynamic-CALL dispatch chain grows by 11 comparison branches.**
   `CALL <identifier>` (dynamic target) compiles to a
   string-comparison chain over the whole dispatch table, so existing
   dynamic-CALL programs produce 11 more equality branches (semantics
   unchanged; same-name dispatch and unknown-name `TError` fallback
   identical). No golden-corpus program uses dynamic CALL (verified by
   grep over `test/contracts/*.cabol` and golden sources), so no
   golden moved because of this; noted because the additive-only law
   is about behavior, and the behavior is unchanged.
4. **Pre-existing suite/golden failures are recorded, not fixed**
   (outside the ACL): eight failing executables fail identically at
   the base commit (§3 table); one adabasic compile-profile test is a
   contention flake (passes isolated at base and HEAD); the
   `always_accept` golden mismatch exists at the base commit. None of
   the nine is touched by this lane's diff.
5. **Located diagnostics only for the new names.** The new probes
   raise `Error.raise_located !Utils.current_stmt_loc`, which yields
   `file:line:col` because statement transforms run under
   `with_stmt_loc` (`transform.ml:1987`). Retrofitting the ~30
   pre-existing catalogue entries to the located channel would change
   existing diagnostics (asserted by existing tests) — additive-only
   law says leave them; flagged as a candidate substrate cleanup.
6. **utop is unusable in this dev shell** (stdlib prelude broken:
   `( + )` unbound); the design verification was done with a
   temporary in-ACL debug test (removed before commit) instead of a
   utop probe.
7. **[Round 2] F1 disclosure — the five broken unbounded walkers.**
   Full disclosure, failing-command history, root cause, fix and
   verification are in the blockquote at the top of this report.
   Round-1 accountability, stated plainly: §2 asserted the unbounded
   census lowerings as shipped, §3 presented gate evidence that could
   not see the defect (no example or golden exercises any new name),
   and §6 listed six uncertainties without this one — a hidden defect
   per the return contract, hence the REJECT. The round-2 §2 table is
   accurate for the fixed tree, and §5's retirement claim now rests on
   the compile-level gate (item 8) rather than transform-shape tests.
8. **[Round 2] F2 — compile-level gate; and the `test/dune` ACL
   note.** Every new CALL name now has a test case that compiles a
   minimal program through the full pipeline — parse →
   `Transform.transform_program_with_locations` →
   `Field_analysis.analyze_program` → `Backend.Compile.compile_from_cps`,
   the same entry `dune exec cabol -- compile` drives — in the
   unbounded AND bounded configuration (13 cases, 26 compiles; the two
   empty-literal lovelace spellings and both with-asset censuses
   explicit; the census hash operand spelled as an ON-CHAIN-IO SELECT
   SCRIPT-HASH name, the shape real contracts write). To link the
   backend into `test_call_cps.exe`, `test/dune` gained
   `cabol_backend` in the `test_call_cps` library list — a one-word
   additive change to a file outside the WO ACL letter (the ACL names
   `test_call_cps.ml`/`test_call_statement.ml`, and `test_v3_preamble.ml`
   — which already links the backend — only "if your lowering touches
   the preamble", which it does not). Alternatives rejected: spawning
   `dune exec cabol` from inside a `dune test` action risks build-lock
   re-entrancy; asserting only `Cps_validator.validate_program` would
   be narrower than the ruling's full-pipeline gate. Flagged for
   controller ratification; reverting the stanza edit would disable
   the F2 gate, not the F1 fix. Regression check (§3): pre-fix
   helpers fail exactly the five reported free variables; fixed tree
   passes 142/142.
9. **[Round 2] F4 — located diagnostics now pin the column.**
   `vc_expect_located_error` asserts `loc.col_start` in addition to
   message, `line_start`, and `filename`. The pinned value is the RAW
   0-based field (the 8-space-indented malformed CALLs pin column 8);
   diagnostics print it 1-based (`vc_malformed.cabol:18:9`, as quoted
   in §2), so both notations describe the same position.
10. **[Round 2] F3 — controller-side corpus record drift (CU-045).**
    The review's spot-check found CU-045's `VERIFICATION.md` baseline
    records `295:36` while the artifact diagnoses at `300:36`, and
    verified via a temp worktree that the drift exists at this lane's
    base commit `0de2afb39` — record-vs-artifact drift, not caused by
    this lane (no parser code touched). Per the controller ruling this
    lane takes no corpus-record action; noted here for the controller
    to reconcile.
11. **[Round 2] Observed pre-existing behavior (no finding against
    this lane): an undeclared operand identifier reaches the backend.**
    While authoring the probe contracts, a draft that referenced an
    ON-CHAIN-IO-style name without declaring the
    `ON-CHAIN-IO SECTION` block compiled to a CPS term whose free
    variable is the identifier itself, surfacing as
    `error: [BE-CPS-WF] Free variable in CPS (compiler bug):
    POOL-SCRIPT` — a compiler-bug-shaped diagnostic for what is a
    user program error (an undeclared identifier). Pre-existing
    validation gap (the semantic validator does not reject undeclared
    identifiers before CPS); outside this lane's findings and ACL —
    recorded as a substrate diagnostic-quality candidate.

## 7. REGISTER PROPOSAL

Cite as an amendment to the cabol register
(`corpus-translation-2026-09-17/sections/cabol.md`). CBL-25's CALL
sentence and CBL-26 are unchanged; the sanctioned spellings are added
to the CALL catalogue CBL-25 already documents (LD-C4). Proposal:
append the following block after CBL-30 (numbering continues
CBL-31..CBL-32; the CBL-25 CALL bullet gains the pointer sentence
quoted in CBL-31).

---

**CBL-31 — Value probes are CALL spellings, not invented syntax.**
Per-side value reads, folds, presence censuses, and distinct-asset
enumerations are spelled as documented CALL builtins (LD-C4; CBL-25
CALL sentence): `sum-output-value-of-asset`,
`sum-reference-input-value-of-asset`, `sum-input-lovelace`,
`sum-output-lovelace`, `count-tx-outputs-at-script-with-asset`,
`count-tx-inputs-at-script-with-asset`, `count-output-assets`,
`count-input-assets`, `count-mint-assets`,
`value-of-nth-input-asset`, `value-of-nth-output-asset`. The
input-side fold and the mint quantity keep their existing names
`value-spent-of-asset` and `value-of-mint-asset` — prefer the
existing spelling. An empty-string policy AND name pair reads the
side's lovelace (`sum-output-value-of-asset "" ""`), the same
convention the at-script sums already use. Value-level equality is a
quantity comparison: for each contract-relevant asset, compare the
side sums; assert the expected asset-shape with the count probes;
never write a "value equals value" verb — it does not exist. DO
(AMM reserve check, FC-shaped):

```cobol
       PROCEDURE DIVISION.
           MAIN.
               CALL "sum-input-value-at-script"
                    USING POOL-SCRIPT POOL-POLICY POOL-NAME
                    RETURNING WS-RESERVES.
               CALL "sum-output-value-at-script"
                    USING POOL-SCRIPT POOL-POLICY POOL-NAME
                    RETURNING WS-PAYOUT.
               IF WS-RESERVES IS NOT EQUAL TO WS-PAYOUT
                  REJECT BECAUSE "pool token not conserved"
               END-IF.
               CALL "count-tx-outputs-at-script-with-asset"
                    USING POOL-SCRIPT POOL-POLICY POOL-NAME
                    RETURNING WS-CARRIED.
               IF WS-CARRIED IS LESS THAN 1
                  REJECT BECAUSE "continuing output carries no pool token"
               END-IF.
               ACCEPT.
```

DON'T: `IF OUTPUT-VALUE OF TX IS EQUAL TO INPUT-VALUE OF TX`
(whole-value equality verb — does not exist; enumerate the relevant
assets through the probes instead), or a runtime-index read without
an out-of-range guard when the index comes from datum/redeemer data —
the probe fails closed, so spell the accept path assuming the index
is in range only after the count guard:

```cobol
      * DON'T: unguarded datum-supplied index into positional read
               CALL "value-of-nth-output-asset"
                    USING WS-DATUM-INDEX POOL-POLICY POOL-NAME
                    RETURNING WS-AMOUNT.
```

**CBL-32 — Runtime-indexed positional reads fail closed; guard the
index first.** `value-of-nth-{input,output}-asset i` walks to the
i-th element at runtime; an index past the last element (or negative)
errors the script. When `i` originates from datum or redeemer data,
guard it with a count or occurs bound before the read. DO:

```cobol
               CALL "count-tx-inputs-at-script"
                    USING POOL-SCRIPT
                    RETURNING WS-POOL-INPUTS.
               IF WS-POOL-INPUTS IS LESS THAN WS-REQUESTED-INDEX
                  REJECT BECAUSE "requested input index out of range"
               END-IF.
               CALL "value-of-nth-input-asset"
                    USING WS-REQUESTED-INDEX POOL-POLICY POOL-NAME
                    RETURNING WS-AMOUNT.
```

DON'T: reading `value-of-nth-*` with an unguarded datum index and
treating the failure as a zero amount — the probe never substitutes 0
for an absent position.

---

*Checks run for this report: §3 records the round-2 commands verbatim
(including the compile-gate regression check against the pre-fix
helpers) and §4 the round-2 digests + route exits; the round-1 record
is retained beneath each as history.*
