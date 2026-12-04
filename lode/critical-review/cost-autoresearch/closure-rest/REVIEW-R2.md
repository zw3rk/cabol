verdict: REVISE
# Remaining validity-closure decoders — round 2, narrow

reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Reviewed exactly `git diff 6819f0a89..5a0204650` on `family/closure-rest`: `64e78a64a`, `765810a49`, and `5a0204650`. Read the round-1 dossier, the end of the author's `closure-rest-r2-run.log`, the supplied round-2 evidence and proposal, and the affected lowering and tests. Round-1 accepted points remain closed.

The requested owned-reader examples now work, and P2 is closed. Revision is required because the new fatal handling also changes unrelated user predicates whose schema happens to name a type `closure`. This violates P1's requirement to preserve unrelated semidet misses.

No Dune, Lake, build, source/test edit, or commit was performed. Writes were confined to this dossier and the designated probe directory. `git diff --check 6819f0a89..HEAD` passed. Commands and arguments are recorded in the probe scripts and JSON below.

```sh
R=/Users/angerman/Projects/zw3rk/cabol-closure-rest
S=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
A=$S/grok/closure-rest
P=$S/codex/eq/closure-rest-probes
Q=$P/r2
BASE=$S/bin-merged
NEW=$R/_build/install/default/bin
FIXED=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
```

Every evaluation and size measurement explicitly selected FIXED, SHA-256 `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`. The two existing OUnit executables received FIXED's directory first on PATH. All ten compiler hashes match their respective author matrices (`guard-base` / `guard-r2`). All seven newly emitted P2 artifacts match `probes-after`. The compilers are not stale relative to that evidence; this is not an independent source-to-binary rebuild. Evidence: `$Q/freshness.json`, `$Q/values.json`.

## P1

**The original positive, fallback, and negation reproducers pass.** `review_values.py` recompiles the successful round-1 sources from `$P/new/cardalog-{lower,upper}-{positive,fallback,negated}.clog` using both public compiler sets. It also compiles direct count-one, count-zero, and sum probes in both directions. New CardaLog results: **182 rows, zero expectation mismatches**.

- Tags 3 and 127, `Constr 0 [I 5]`, `Constr 1 [I 5]`, and integer closures stop with the script error on all twelve finite reader/program combinations: positive, fallback, negation, count-one, count-zero, and sum, in both directions. None accepts or faults.
- Closed lower 1000 and open lower 999 yield 1000; closed upper 2000 and open upper 2001 yield 2000. The opposite endpoint comparisons still miss.
- A well-formed comparison miss remains false: the raw-endpoint alternative accepts open lower 1000 and open upper 2000; negation accepts those misses and the corresponding closed misses. Counts distinguish zero from one, and sums return the effective endpoint once.
- Both infinite extended tags were tested with all five bad closure shapes on the original six programs. Negation accepts; positive and raw-fallback programs reject because there is no finite endpoint. The closure is not inspected on those arms. Source inspection confirms closure decoding is inside the finite pattern.
- BASE reproduces the malformed fallback accepts, malformed negation accepts/integer faults, and the old open-bound aggregate/negation misses. These are discriminating runtime probes, not text assertions.

The new six-case `test_closure_bool.exe` passes with FIXED through the authentic public tooling seam. Its assertions require unit on acceptance and an error term on rejection. The committed cases cover the five requested shapes, endpoint shifts, well-formed fallback/negation misses, and infinite bounds. Count and sum coverage above is independent additional evidence.

Commands, both exit 0:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 "$Q/review_values.py" > "$Q/values.log" 2>&1
PYTHONDONTWRITEBYTECODE=1 python3 "$Q/review_scope.py" > "$Q/scope.log" 2>&1
```

**P1's scope restriction is not closed.** `locked_lower_common.ml:754` selects `decode_closure_endpoint` for every zero-field pattern with `type_head = "closure"` and index 0/1. `locked_lower.ml:596` similarly marks any shared fork of that name fatal. Neither establishes the owning module or the owned endpoint-reader call. Thus the report/proposal's “Only `lower_endpoint` and `upper_endpoint`” is false.

Independent counterexample, with no validity-reader call and one entry clause:

```prolog
% workflow_schema.clog
:- constructor(closure, 0, draft).
:- constructor(closure, 1, sealed).
:- constructor(closure, 3, archived).
:- constructor(datum, 0, package(closure)).
```

```prolog
:- module(scope_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- use_module(workflow_schema).
:- plutus(v3).
:- export_validator(go/1).
:- predicate(two/1).
:- argument(two/1, 1, datum, in).
:- determinism(two/1, semidet).
:- predicate(choice/1).
:- argument(choice/1, 1, datum, in).
:- determinism(choice/1, semidet).
two(package(draft)).
two(package(sealed)).
choice(_).
choice(D) :- two(D).
go(script_context(_,_,spending_script(_,just(D)))) :- choice(D).
```

On a proper spending context with datum `Constr 0 [Constr 3 []]`, `archived` is a declared, well-formed user constructor. BASE accepts after the ordinary helper miss; NEW rejects/check. Removing the `sealed` clause gives the same flip through the single-pattern decoder. Replacing the entry body with `count(two(D), N), N <= 0` also flips accept → reject/check. Tags 0/1 behave as expected. Renaming only the schema type from `closure` to `workflow_state`, keeping the constructors and Data identical, restores NEW acceptance. This isolates the name-based dispatch, independently of the entry-order change. Evidence: `$Q/workflow_schema*.clog`, `$Q/unrelated-closure-{shared,single,count,control-renamed-type}.clog`, `$Q/scope.{json,log}`.

## The clause-order change

**Extent and documented law.** The order edit is confined to the locked route's `Locked_lower.compile_program` entry assembly (`locked_lower.ml:775–796`). Previously the collected terms were reversed twice for nesting: the **last source entry clause ran first**, stopping on its success. Now the first source entry clause runs first. Ordinary inlined helper/library disjunctions still use the old `List.rev disjuncts` nesting (`locked_lower.ml:686`); aggregate enumeration has its own lowering. This is not a global change to all CardaLog clause ordering.

CLG-08 in `sections/cardalog.md` says “Alternative clauses are ordinary Prolog; a failing clause lets the next try.” It does not promise reverse-source entry execution. Source order is consistent with that ordinary-Prolog wording. I do not identify the reversal itself as a documented-law violation, or require its reversal merely to preserve undocumented last-first execution. The source-order sentence must describe **entry clauses**, not all helper clauses.

**Observable verdict effect.** The edit is not semantics-neutral. Pure, total boolean disjuncts keep their verdict, but errors/faults short-circuit too. The existing library's `tx_redeemer_constr/1` calls `redeemer_constr_tag/2`, whose `data_constr_tag` lowering directly invokes `unConstrData` (`locked_lower_common.ml:1038`). That fault-capable call occurs in non-last entry clauses of existing corpus programs, including CU-031 and CU-214 via their selectors. The locked primitive table has no general source-level `error`/`require` goal; the newly inserted closure errors are another abrupt-exit case.

`$Q/order-fault.clog` makes the distinction concrete:

```prolog
go(script_context(_, _, spending_script(_, _))) :- tx_redeemer_constr(0).
go(script_context(_, _, spending_script(_, _))).
```

With the usual module/import/export header, both versions compile. A well-formed V3 context with integer redeemer 42, or a bytes redeemer, accepts on BASE and rejects/evaluator on NEW. The V3 redeemer slot carries arbitrary Data; these are not malformed context records or closures. A constructor redeemer accepts on both. This is the operational consequence of first-source-clause error propagation, consistent with the ordinary-Prolog interpretation, not evidence that all valid-context verdicts are invariant.

**Existing-program checks.** Searched existing example/test `.clog` sources for multi-entry programs and followed the locked library/primitive lowering. `$Q/entry-inventory.json` records 50 multi-entry corpus programs. Fresh BASE/NEW public compilations agree on every assigned accepting context for all **13 family CardaLog contracts**, plus the locked fixture and rewarding program. The older family diagnostic routes do not exercise this changed locked entry assembly; the corpus checks below do.

- Unmodified CU-214, two entries: its RewardVote context accepts on both.
- CU-031, two entries: both ExecuteTx and Withdraw contexts accept on both after filling its declared `funds_owner/1` deployment relation with one concrete key fact. `$Q/CU-031-deployed.clog` is the exact corpus source plus that fact; no policy rule changed. The deployment completion is disclosed rather than presented as an unmodified fixture.

No existing-program accepting verdict flip was found in these checks. The synthesized library-call probe above demonstrates why that finite result cannot establish universal verdict preservation.

**Measured order cost.** FIXED execution CPU/memory units, with no closure decoder reached in these examples:

| Program / accepting arm | BASE CPU / memory | NEW CPU / memory |
|---|---:|---:|
| CU-214, first-source RewardVote | 42,105,407 / 166,100 | 22,543,449 / 89,031 |
| CU-031 deployed, first-source ExecuteTx | 58,700,029 / 232,036 | 39,138,071 / 154,967 |
| CU-031 deployed, last-source Withdraw | 39,138,071 / 154,967 | 58,700,029 / 232,036 |

Each saved or added clause miss is **19,561,958 CPU / 77,069 memory** here. Flat sizes remain 1,494 bytes for CU-214 and 2,770 for CU-031. Order shifts execution cost between arms; it is not a uniform saving. Evidence and exact compile/evaluator arguments: `$Q/review_order.py`, `$Q/order.{json,log}`. Command: `PYTHONDONTWRITEBYTECODE=1 python3 "$Q/review_order.py" > "$Q/order.log" 2>&1` (exit 0).

The reversed-entry and helper-fallback diagnostic probes also show the boundary of the claim: an earlier accepting entry can skip a later reader, and an inlined helper's last-source fallback can still skip its earlier reader. Neither result means that a decoder which actually ran recovered from its explicit error. I do not require eager validation of unused clauses or infinite-bound closures.

## P2

**Closed.** The three changed implementations now use Bool-producing `chooseData` directly as the constructor-kind condition. Their rejection branches, single `unConstrData`, shared pair, zero-field test, exact tag 1/0 admission, and endpoint arithmetic are preserved. `transform_v3_helpers.require_kind` and CABOL's pre-proved arm are unchanged.

Fresh emission/evaluation of the seven source programs gives **77 rows, zero mismatches**. All seven UPLC hashes match the author's `probes-after`. The authentic declared-range CABOL AFTER program from round 1 adds eleven matching BASE/NEW rows, including its accepting open/closed endpoints and malformed closures; this does not reopen its accepted proof-chain analysis.

Independent spot-measurement of Karda's lower view compares the newly compiled source artifact against the round-1 integer-kind artifact:

| Accepting read | Integer-kind CPU / memory | Bool-kind CPU / memory | Saving |
|---|---:|---:|---:|
| Closed 1000 | 10,977,322 / 41,396 | 10,812,989 / 40,695 | 164,333 / 701 |
| Open 999 | 11,574,912 / 43,700 | 11,410,579 / 42,999 | 164,333 / 701 |

Flat size is 395 → 383 bytes; witness size 401 → 389. These are real emitted artifacts evaluated with FIXED, not a new hand-edited UPLC experiment. Evidence: `$Q/values.json`. The previously accepted decoder coverage and pre-proved-arm reasoning remain closed.

## Never-looser

`review_guards.py` completed with exit 0. Its individual statuses and exact argument arrays are in `$Q/commands.json`; FIXED is explicit in the matrix invocations.

- Recomputed `guard.py compare "$A/guard-base/matrix.json" "$A/guard-r2/matrix.json" --out "$Q/guard-flips.json"`: exit 1 for exactly **12 flips**, JSON-identical to the author's result. Matrices contain 71 cases, 66 measured plus five declared exclusions, and 8,963 evaluated rows per side. All flips are CABOL at `root.0.7.0.1`: eight accept → reject/check and four reject/evaluator → reject/check, across fc01, fc05's two accepting contexts, and fc06 refund. No looser or off-closure flip in this matrix.
- Fresh all-five locked fixture matrix and equality check: both exit 0; each language has 118 rows, 48 accepts / 70 rejects; zero differences from PasCard.
- Fresh all-five rewarding matrix and `expect`: both exit 0; all declared accepts/rejects hold.
- Existing `test_closure_bool.exe -runner sequential`: exit 0, six tests OK. Existing `test_locked_m4.exe -runner sequential`: exit 0, seventeen tests OK. Cwd/TMPDIR were inside `$Q`.

The one moved pin is justified: the canonical library change is comment text only, while `Locked_schema.library_fingerprint` digests framed **full text**, including comments. Independently computing MD5 of `cardano_plutus_v3\0` plus the current library bytes gives `63c4d7ae3c0bc792358f0529d0853b00`, exactly the new `epf1-m4:15` value. The old value was `4b4912a4d84e2a072a61ac59da21f7b8`. No size/cost cap was relaxed, and neither PasCard pin moved.

The author's full suite log is **not green** (`SUITE_EXIT:1`); its new fingerprint failure was addressed and the seventeen-case rerun independently passes. Existing failures accepted in round 1 were not reopened. The author's sweep records 775 HOLD / 0 IMPROVE / 0 REGRESS; inspected, not rerun. Neither that sweep nor the guard manifest covers the newly demonstrated user-schema regression.

## Register text

CLG-37 is the next entry after CLG-36. Its owned-reader Bool shape, fatal malformed rows, well-formed misses, endpoint shifts, and infinite-bound examples are supported by the fresh probes. Its before/after open-bound negation observations also reproduce. The proposal's entry-source-order sentence is true for the changed locked entry assembly, with the short-circuit qualification above.

**The proposal is not wholly true yet.** The site list says “Only `lower_endpoint` and `upper_endpoint`,” and it and CLG-37 say other semidet misses stay false. The user-schema counterexample disproves those scope claims at HEAD. Correct the implementation to meet them, then retain the accurate owned-reader description. Do not broaden the register to legalize unrelated failures. The accepted ABA-43, KRD-38, and CBL-50 semantics and cost claims remain supported; no register was applied.

## Findings and exact change list

1. **P1 — Fatal closure handling escapes the owned validity readers.** Scope both `locked_lower_common.ml:754`'s special pattern decoder and `locked_lower.ml:596`'s fatal shared-fork selection to the actual owned validity-reader closure boundary. Carry/check the relevant reader and schema ownership; a type-name string (or merely matching constructor indices) is insufficient. Preserve generic semidet behavior for user constructors, including a user sum type named `closure`. Keep the now-passing positive/fallback/negation/count/sum endpoint cases and infinite-bound behavior. Add value regressions for the supplied shared-pattern, single-pattern, and count counterexamples, including the renamed-type control. Rerun those probes and the affected owned-reader/fixture checks, and verify the proposal's “only”/other-misses claims after the fix.

There is no remaining P2 finding. I do not require an additional clause-order change for CLG-08 compliance; the review records its actual error and cost consequences explicitly.

## What I did not check

- No source-to-binary rebuild, Dune/Lake/Lean invocation, full suite rerun, commit, or register application.
- No fresh full 71-case guard campaign or route sweep; recomputed the supplied full comparison, verified compiler identities, and freshly ran the fixture/rewarding subsets and public source probes.
- No exhaustive qualification of all 50 multi-entry corpus programs, all deployment instances, inline source strings in every test, optimization levels, or arbitrary module combinations. The verdict preservation statement is limited to the tested accepting contexts.
- An additional CU-214 instance with its recovery deployment facts exceeded FIXED's term-parser nesting limit (1024) on both compiler sets. Its rows are recorded as experiment errors in `order.json`, not script rejections or acceptance evidence. The unmodified CU-214 and both CU-031 deployed acceptance rows above evaluated normally.
- No absolute minimum-cost proof. P2's saving is a direct comparable measurement of the two checked local forms.
