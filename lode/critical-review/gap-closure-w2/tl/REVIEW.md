# T-L LANE REVIEW — cardalog validity upper bound + strict fences (gap-closure W2)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-tl-gap01`, branch `family/tl-gap01`
(no upstream — never pushed), range `ac04a625e..HEAD` (4 commits:
2f9f9a68b, 662411826, 1b6ff0eac, 5da4f58ec). WO read from the worktree copy and
verified byte-identical to the controller-side amended copy
(`git show integration/corpus-idiomatic-translation-20260917:…/WO-T-L.md` →
identical; no ACL amendments exist and none are claimed in the report — consistent).

## Verdict: REVISE

The core implementation is sound, well-tested, additive-only, and law-abiding:
`tx_validity_end` materialization (one closed row / exactly zero rows on the
infinite corner), the `E <= t` inclusive spelling over the existing comparison
machinery, and the computed strict fence (`u < t`, one-tick corner pinned,
fail-closed on the infinite bound) all do what the report's semantics table
claims, and the 14-case suite is genuine value-level evidence. Two blocking
findings must be fixed before merge: a broken pinned API-contract test inside
the lane's own ACL (with a materially false "every cardalog suite is green"
claim in the report), and a fail-open soundness hole in the new fence under
negation.

## Findings

### F1 (blocking — merge gate / report honesty): three pinned API digests broken, test_ox_h11_installed_client fails at lane HEAD; report claims every cardalog suite green

The lane changed `src/cardalog/cardano_relations.mli`, `reference_runtime.ml`,
and `reference_types.ml`, but did not re-pin the API-digest contract in
`test/cardalog/test_ox_h11_installed_client.ml`:

- `cardano_relations.mli` — pinned `9ab3d030e872451a4459a5875894a711`
  (`test/cardalog/test_ox_h11_installed_client.ml:201`, the V-L+R-L re-pin),
  now computes `1e20df8afcf79e7a05b91a83a42c2916` at lane HEAD.
- `reference_runtime.ml` — pinned `a4f3e2bd…` (line 289), now `1d4c1f1f…`
  (new top-level `computed_in_key`, `validity_strict_before_rows`, `computed_rows`).
- `reference_types.ml` — pinned `77498543…` (line 290), now `096ea145…`
  (new `Validity_strict_before` proof constructor and `Computed_validity_strict_before`).

Reproduction (this session, worktree):

```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1            # green
$ DUNE_CACHE=enabled direnv exec . dune build --force @test/cardalog/runtest -j 1
Error: ox-h11-installed-client:1:exact public API delta.
reference_runtime.ml inferred interface digest
not equal
FAILED: Cases: 2 Tried: 2 Errors: 0 Failures: 1 Skip: 0
$ direnv exec . _build/default/test/cardalog/test_ox_h11_installed_client.exe
… identical failure (same digest assertion)
```

Digests recomputed independently with the test's own command shape
(`ocamlfind ocamlc -package cabol.cardalog -open Cabol_cardalog -i` over
`_build/install/default/lib/cabol/cardalog/…`) — values above.

Why the author's run missed it (and why this is REVISE, not REJECT): the test's
dune stanza declares only its fixture as a dep
(`test/cardalog/dune:199-203`) while it dynamically reads
`_build/install/default/lib/cabol/cardalog` — an undeclared input. A cached or
stale install tree (pre-T-L sources) makes the test pass falsely; the plain
non-forced `dune build @test/cardalog/runtest` still replays green from cache
in this very worktree. So `TL-REPORT.md` §3/§7's "Every cardalog suite is
green" is a false green the author could not see through the cache, not a
fabrication — the same report carefully demonstrates the *other* pre-existing
failures at the clean base (§7 signatures all check out against
`gap-closure-2026-10-03/base-test-failures.txt`, verified in this review).
Nevertheless the claim is materially false at any clean/fresh state, and the
controller's serialized merge suite fails on a cardalog suite.

Required fix (in-ACL, precedented): re-pin the three digests in
`test/cardalog/test_ox_h11_installed_client.ml` with a T-L comment, exactly as
V-L+R-L did (comment at line 198-199), and correct the report's §3/§7 claims.

### F2 (blocking — soundness): the strict fence is vacuously TRUE under negation — new fail-open surface, undisclosed

The new `tx_validity_strict_before(integer::in)` is the first computed
relation whose columns are all In. V-L's sum relations carry an
`integer::out` total, and the planner refuses negation there ("negative goal
has an out argument" — verified by probe). The fence has no out column, so
`not tx_validity_strict_before(D)` schedules — and the negative path inspects
`relation.rows` (`src/cardalog/reference_runtime.ml:428` `negative_inspection`),
which is always empty for computed relations (computed rows are never stored;
the positive path re-derives via `computed_rows` at
`reference_runtime.ml:861-864`). Negation-as-absence therefore succeeds for
every ground bound regardless of the captured interval bound.

Probe (compiled against the lane's built library, u=1000, deadline fact 1001):

```prolog
pred deadline(integer::out) is semidet.  deadline(1001).
pred late()     is semidet.  late()     :- deadline(D), tx_validity_strict_before(D).
pred not_late() is semidet.  not_late() :- deadline(D), not tx_validity_strict_before(D).
```

```
relation late rows=1        (* fence holds: 1000 < 1001 *)
relation not_late rows=1    (* its negation ALSO holds — unsound *)
```

Both the fence and its negation derive in the same program. A policy spelling
"the deadline has passed" as `not tx_validity_strict_before(D)` silently
evaluates to always-TRUE — exactly the fail-open class the WO's fail-closed
law ("a fence demanding a finite upper bound … is FALSE when the interval's
upper bound is infinite — fail-closed, never wall-clock, never a sentinel")
exists to prevent, and it is not in the report's semantics-table failure modes
(TL-REPORT.md §2) nor its uncertainties (§6).

Required fix (in-ACL, either shape): refuse negated goals over computed
relations with a located diagnostic (fail-closed, mirrors the planner's
existing "negative goal has an out argument" refusal), or make
`negative_inspection` consult the computed semantics; add a test pinning the
chosen behavior (ground D, finite u<t; the infinite corner), and disclose it
in the report's semantics table.

### F3 (minor): cosmetic misindentation introduced by the refactor

`src/cardalog/reference_runtime.ml:584` — the CLOG-E2612 message literal lost
its alignment with the surrounding `error` call when `in_key` was extracted
into `computed_in_key` (message string dedented one level). Pure formatting;
no behavior change.

### F4 (minor, observation — no action required): synthetic empty-plan span

The undeclared-`tx_validity_end` fallback plan reuses
`registry.signatory.declaration.span` as `declaration_span`
(`src/cardalog/cardano_relations.ml`, the `None -> Ok { Planner.name =
relation_name Tx_validity_end; … }` arm added by this lane). It copies the
pre-existing pattern used by `validity_lower`'s `None` arm and the plan is
only consumed for `finite_bound = Z.zero`, so no observable behavior rides on
the span — noted for the record only.

## Law compliance (dimension A) — PASS

- **ACL**: diff touches exactly `src/cardalog/`, `test/cardalog/`, and
  `lanes/TL-REPORT.md` (`git diff --stat ac04a625e..HEAD`: 21 files, all in
  WO-ACL ∪ report file). No ACL amendments claimed; WO verified unamended
  controller-side. No ledger/corpus/`test/family/locked_fc01`/`flake.nix`
  paths in the diff.
- **Fixture pins**: digests recomputed this session —
  `e04afa5e…` (cabol), `3a8ae2ce…` (pascard), `964b9604…` (abas),
  `ad279f33…` (karda), `a806be07…` (clog) — byte-identical to the report's
  before/after table. All five route rejections reproduced with exit 1 and
  the recorded diagnostics (PASC-E2001 at 2:5; ABAS-E2101 at 2:1; karda
  "unexpected character" 1:1; `CLOG-LC2-E-PARSE …:1:33-1:33: invalid character
  '['`).
- **Commits**: 4 commits, plain messages, no attribution trailers, author
  `Moritz Angermann <moritz@angermann@gmail.com>` only. Branch has no
  upstream (`git for-each-ref` → empty) — never pushed. Working tree clean.

## Additive-only (dimension B) — PASS

No parser/grammar file is touched; the new surface enters through reserved
relation names (`reserved_kind`, `expected_signature`,
`expected_determinism` in `src/cardalog/cardano_relations.ml`), so every
previously rejected program stays rejected and existing signatures are
unchanged. Spot-checked five pre-existing cardalog corpus units
(read-only, controller repo) through the lane's binaries — all reject
exactly per their VERIFICATION.md baselines:

| unit | baseline | observed |
|---|---|---|
| CU-001 | exit 1, `CLOG-LC2-E-PARSE …:97:59-97:59: invalid character '['` | identical |
| CU-005 | exit 1, `…:31:59-31:59` | identical |
| CU-011 | exit 1, `…:128:59-128:59` | identical |
| CU-017 | exit 1, `…:14:59-14:59` | identical |
| CU-021 | exit 1, `…:78:57-78:57` | identical |

Existing tests: every hunk in the seven touched test files adds the new
`Validity_strict_before` arm to an existing exhaustive match with the same
`assert_failure` message — extensions only, zero reductions (verified hunk by
hunk in the diff).

## Implementation correctness (dimension C) — PASS except F2

- `tx_validity_end`: finite `Some u` materializes exactly one typed row
  `[Integer u]` with zero-based `External_typed` provenance
  (`analyze_checked_impl` validity_end_values + `materialize_typed`);
  absent/infinite → `[]`, `admitted_count=0`, never a sentinel — matches the
  report table.
- Inclusive fence is the existing planner-certified `<=` comparison over the
  readable row (no new comparison machinery) — boundary behavior t-1/t/t+1
  exercised in tests with recorded comparison evidence (left=u, right=tick).
- Strict fence: `validity_strict_before_rows`
  (`reference_runtime.ml:681-711`) accepts exactly when
  `Z.compare upper bound < 0` — `u < t`, rejects at `u = t` (one-tick
  corner), `Ok []` on `None` for every bound; non-Integer/non-ground key →
  located CLOG-E2617. Matches the report table.
- E2512 admission: `Some validity_upper` with neither view declared →
  located CLOG-E2512 (test covers); fence-only programs admissible (test
  covers).
- Honest observed counts: the executor/aggregate/replay seams now report
  `Z.of_int (List.length candidate_rows)` instead of hardcoded `Ok Z.one`
  (`reference_executor.ml`, `reference_aggregate.ml`) — disclosed in the
  report §1/§6; sums unchanged (always one row); no existing assertion
  depended on the hardcoded value (all value-relation suites green).
- New diagnostic codes E2590-E2600/E2620: no collisions (each occurs only at
  its definition + T-L's tests).
- The negation hole F2 is the one correctness defect.

## Test quality (dimension D) — PASS

`test/cardalog/test_validity_upper.ml` (548 lines, 14 cases) is concrete-case
semantic evidence: finite-bound read with typed provenance and zero-based
index; boundary ticks 999/1000/1001 for both spellings plus a combined
program where they disagree exactly at `u = t`; infinite corner (zero rows,
`admitted_count=0`, fence FALSE for 999999999999, `explain` states
`upper_bound=infinite`); located diagnostics asserting code + message +
line:col (CLOG-E2301 at 4:37 and 4:38, E2100 at 3:6, shape codes
E2592/E2593/E2597/E2599, E2512); an additive-only guard on the lower-bound
family. Commands run this session (all `-j 1`, `DUNE_CACHE=enabled`):

```
$ direnv exec . dune build -j 1                                    # green
$ direnv exec . dune exec -- test/cardalog/test_validity_upper.exe
..............
Ran: 14 tests in: 0.12 seconds.
OK
$ DUNE_CACHE=enabled direnv exec . dune build --force @test/cardalog/runtest -j 1
→ FAILED only in ox-h11-installed-client (F1); every other summary line OK,
  including all seven touched suites re-run directly:
  test_reference_executor 39 OK, test_c4g_extensional 9 OK,
  test_fc01_live 7 OK, test_fc03_live 10 OK, test_fc05_claim_live 5 OK,
  test_count_execution 15 OK, test_redeemer_relation 8 OK,
  test_cardano_relations 13 OK, test_value_relations 23 OK.
```

Note: plain `dune test -j 1 test/cardalog` and the non-forced
`dune build @test/cardalog/runtest` replay green **from dune cache** in this
worktree despite F1 — the ox-h11 action's declared deps do not cover the
install tree it reads; the forced run is the honest one. (This is also,
almost certainly, how the author's full-suite run produced its false green.)

## Report honesty

The report is detailed and mostly accurate: commit list, files, census
numbers (`validity-upper-bound` cardalog 26/122,
`strict-upper-infinite-fences` 21/108 — verified against
`census-stage0.json`), baseline-failure demonstration (all cited signatures
present in `base-test-failures.txt`), fixture pins, and the disclosed
match-count honesty fix all check out. Two deviations: the false "every
cardalog suite is green" (F1 — false green via stale/undeclared install
input, not fabrication) and the undisclosed negation semantics of the new
fence (F2 — the semantics table's failure-mode column simply does not cover
the negated spelling). Under COMMON-LAWS an admitted limitation is a revise
round; these are fixable, hence REVISE rather than REJECT.

## Required for the next round

1. Re-pin the three digests in `test_ox_h11_installed_client.ml` (cardano_relations.mli,
   reference_runtime.ml, reference_types.ml) with a T-L comment; correct §3/§7
   of the report; ideally also state the stale-install-tree trap.
2. Close F2 (located refusal of `not` over computed relations, or
   computed-aware negation) with a value-level test, and add the negated
   spelling's failure mode to the report's semantics table.
