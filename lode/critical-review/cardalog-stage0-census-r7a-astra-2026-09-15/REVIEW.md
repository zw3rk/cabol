REJECT.

The immutable CardaLog R7a foundation does not meet its narrowed acceptance boundary. Raw physical and application coverage is accurate, but scope resolution, declaration coverage, ownership, checker independence, mutation resistance, gap accounting, and cold reproduction remain incomplete. This review requires no R7b value-flow implementation or R7c outcome/product implementation.

Candidate: `/tmp/cardalog-stage0-r7-rework.ZwoxJL`. Source pin: `e6827f7ef3aca40b685f08f7de10c36af280540e`. Review evidence: `/tmp/cardalog-r7a-acceptance-x3nomkxq`.

The four submitted SHA-256 values matched before review and remained unchanged afterward:

| File | SHA-256 |
|---|---|
| `out/foundation.json` | `e94ecf416d2e9d50e5227e6e25610518fabeaf2149fea7b8f98f6839bd70110d` |
| `out/inventory.lines` | `2754e19c40511be1018563aba72ed4ceffac085487b6f36a80c54462ba95d1ca` |
| `out/scope.json` | `a87bf12d8afe4cdc3d3683cf0b30705bb6b9efe995eec57a8f13d1bcc4a6d32a` |
| `out/dune-ownership.json` | `42c783ba0b363b83f11ece951e0fb29adeb18e8fd7f5e0fd050e150fc2f7134a` |

All inventoried candidate code/build/output hashes, all 171 selected source files, and the archive were unchanged. The archive SHA-256 is `52283bf0621d7aa161f0496ed1a418663112705279fed5cddc407d44e7f3cb34`.

Verified positive evidence:

- An independent `git ls-tree -rz e6827f7ef3aca40b685f08f7de10c36af280540e` selector reconstructs exactly 171 paths: 97 `.ml`, 27 `.mli`, 40 `.clog`, four `.md`, one `.html`, and two Dune files. Every mode, blob identity, length, SHA-256 and selected archive file matches Git. The sorted LF path SHA-256 is `1e51a5a5e149cbd380e06cb927bd763e0fdac5f6cf736f92415a44d0ef78ed1e`.
- A separately written compiler-libs AST walker parses all 124 OCaml hosts and independently reproduces every one of the 36,198 `Pexp_apply` spans, with no differences.
- Seven paired lexical/static checks pass: local-let entry/exit, branch entry/exit, nonrecursive RHS source order, parameter shadowing, nested-pattern bindings, an unknown dotted root, and partial/callback static applications. These address several earlier checkpoint failures.
- The baseline deliberately emits no semantic source-program, invocation, outcome or typed-product census. It contains explicit `R7B-value-flow` and `R7C-assertion-product` follow-ups. Their deferred implementation is not a reason for rejection.
- The supplied checker, tests and warm reproduction all return exit 0. Two fresh Git archives reproduce the frozen inventory and foundation hashes. This does not establish complete cold package reproduction, described below.

Material findings:

1. **Lexical identities remain incorrect.** `ast_inventory.ml:57` discards the top-level recursive flag; `:84` restores module/open environments but leaks module-body values; `:95` evaluates every optional default before binding preceding parameters; `:124` assigns any missing bare callee to the last open without checking its declarations; `:128` substitutes an alias string without proving the member. There is no local-module/local-open scope implementation. Independent tests show an inner `module M = String` selecting outer `List.length`, a module's inner `f` escaping to a later outer call, a recursive `loop` call unresolved, and an earlier parameter `x` unresolved inside its optional default. Later opens fail to shadow earlier values. Alias chains are not closed over the original module identity. Both `open List; fabricated_api 1` and `module M = List; M.fabricated_api 1` are marked resolved. Nine valid control sources compile with `ocamlc -c` (exit 0); both invented-member controls are refused by OCaml (exit 2). The independent suite has 7 passes and 11 failures. This affects the actual candidate too: `test/cardalog/test_tooling_cli.ml:834` and `:836` resolve record-field calls `direct.evaluate` to the nonexistent `open:Cabol_cardalog.<expression>`.

2. **Required forms and declarations are absent.** Only function, match, let and try appear in `forms`. The independent corpus scan finds 802 let-operators, 345 guards, 259 optional parameters, 20 local modules, 13 local opens, 381 signature value declarations, 32 signature module declarations, and one signature include. The candidate does not inventory these forms/declarations. It also lacks a complete pattern inventory and external declaration binding support. Recording some top-level aliases/opens/includes in a separate array does not cover the missing constructs. A standalone interface probe produces empty bindings and forms. The let-operator probe omits both its form and the introduced `y` binding.

3. **Dune/interface ownership remains disconnected from callee resolution.** `dune_ownership.py:50` indexes owners globally by lowercase basename. It does not establish directory-qualified compilation-unit identity, private/wrapped visibility, interface member declarations, or resolver authority. The actual pinned library declares three `private_modules`; they are dropped from the ownership representation. The AST analyzer receives neither ownership nor declaration data. All 11,580 non-binding resolved sites lack declaration-backed resolution evidence; 10,153 are assigned by the last-open rule. Two installed-client fixture files have unresolved Dune ownership. Keeping their uncertainty is correct, but the required foundation ownership proof is not complete.

4. **The checker mirrors the producer instead of independently checking lexical facts.** `validate_foundation.py:71-74` runs the same `build/analyzer` that produced the supplied inventory and compares outputs wholesale. This now catches coherent application deletion and changed resolution strings, but also reproduces the analyzer's errors. A source-supported correction of the two fabricated `direct.evaluate` resolutions to explicit unresolved sites, with matching inventory, added gaps, counts and recomputed report hash, is refused with exit 1: `inventory is not independently rebuilt from source AST`. The checker does not reconstruct lexical or declaration ownership independently.

5. **Coherent false evidence still passes the checker.** Of 13 independent false-candidate attacks, 11 return exit 0. Each includes recomputed report content hashes and matching changed views. Accepted attacks are listed below. The strongest replaces the CardaLog HTML row with the bytes and Git blob of an unrelated `.clog` source, updates its scope/host/hash views, and supplies matching altered archive bytes. `validate_foundation.py:82` computes the pinned path-to-blob map but never checks it; `:85` trusts the candidate's chosen blob. The honest baseline is byte-correct, but the acceptance gate does not enforce that fact. Module-scope arrays, scope nesting, mode/row identity, most counts, and duplicate static sites are also not validated fully.

6. **13,536 is not a precise foundation-gap closure.** It counts 13,534 entries with the same generic reason, `identifier is outside the inventory lexical environment`, plus the two later-stage follow-ups. The lexical entries have no owner and do not distinguish missing local scope support, known interface/standard-library declarations, nonidentifier callees, or actual external uncertainty. Two additional Dune gaps are nested outside that count. Fabricated resolved sites get no gap, and omitted forms/declarations get none. The checker accepts duplicate invented gap IDs, invented hosts/reasons, and changing both later-stage blockers to `kind: complete`, `owner: nobody`, with a claim that all semantics are proved. The baseline's two follow-ups are explicit; their preservation and meaning are not enforced.

7. **The package does not reproduce its full gate from clean output.** In a scratch copy containing the same tools and exact selected pinned source files but no prior `out` directory, `make -j1 check` returns exit 2. `artifact_evidence.py` reads `out/red-tests.json` before the Make dependency graph generates it. The same ordering reads reproduction evidence before reproduction. The frozen `hashes-counts-opens.json` already contains a stale `out/reproducibility.json` hash: recorded `ef46393495a3df9dc668ffeb14ad1f86e51b416b01703f3c499ea662a872913c`, actual `622e0982d43a3d8a1504b7f205737ec4ccbde6511b3da33c16af0a0322425295`. `red_tests.py` also requires the rejected `/tmp/cardalog-stage0-r7.RXQefm` package and merely asserts strings/files in its old implementation. These are not self-contained source-level regression tests. One supplied source-hash mutation calls the checker before creating its mutated scope file, so it proves missing-file refusal instead of the advertised hash check. No rejected-ledger dependency was found in the foundation generator itself.

Independent coherent mutation outcomes:

| Attack | Checker exit |
|---|---:|
| Delete one application from inventory and all report views | 1 |
| Invent resolved callee in inventory and matching report | 1 |
| Invent Dune module owner in ownership and report | 0 |
| Forge Dune stanza path and SHA-256 in matching views | 0 |
| Delete all module-scope evidence and update count | 0 |
| Forge lexical-gap host/reason and duplicate gap IDs | 0 |
| Change both R7b/R7c blockers to completed semantics | 0 |
| False derived counts plus nested semantic claims | 0 |
| Empty the embedded report scope | 0 |
| Change tracked file mode to symlink | 0 |
| Invent physical row identity in matching views | 0 |
| Duplicate a static site and update counts | 0 |
| Replace a path's Git blob/bytes with an unrelated source | 0 |

Exact commands and outcomes are preserved in `command-results.json`, `mutation-results.json`, `lexical-expectations.json`, `supported-correction-result.json`, and `cold-check.json`. Replay commands from the repository cwd:

```sh
python3 /tmp/cardalog-r7a-acceptance-x3nomkxq/run_checks.py
python3 /tmp/cardalog-r7a-acceptance-x3nomkxq/probe_inventory.py
python3 /tmp/cardalog-r7a-acceptance-x3nomkxq/check_lexical_expectations.py
python3 /tmp/cardalog-r7a-acceptance-x3nomkxq/mutate.py
python3 /tmp/cardalog-r7a-acceptance-x3nomkxq/semantic_correction_probe.py
python3 /tmp/cardalog-r7a-acceptance-x3nomkxq/verify_immutable.py
```

The build/check subprocesses in `run_checks.py`, with cwd `/tmp/cardalog-r7a-acceptance-x3nomkxq/snapshot`, are:

```sh
make -j1 build
python3 validate_foundation.py --repo /Users/angerman/Projects/zw3rk/cabol
python3 test_foundation.py
python3 red_tests.py
python3 reproduce_foundation.py
```

Each returns 0. The independent span inventory script returns 0 with zero application-span differences. The independent lexical expectation script returns 1 with 7 passing and 11 failing checks. The mutation driver returns 0 after recording 11 false acceptances and two correct refusals. The supported-correction driver records checker exit 1. The cold command, cwd `/tmp/cardalog-r7a-acceptance-x3nomkxq/cold-package`, is `make -j1 check`, exit 2. Compilation and per-probe timeouts are 60 and 10 seconds; checker subprocesses have 60-second bounds; reproduction and combined checks have 120-second bounds. Full compiler, Dune frontend and runtime gates were outside this foundation review and were not run.

The source walker is `independent_inventory.ml`; raw evidence is `independent-inventory.jsonl`, `independent-inventory-summary.json`, `lexical-probes.json`, `lexical-expectations.json`, `independent-denominator.json`, and `physical-verification.json`. Coherent mutants are preserved as compressed JSON/JSONL under `mutations/`; the altered source archive for the wrong-blob attack is also preserved. Unzip a mutant before replaying its recorded checker command. The supported correction is under `supported-correction/`.

Require a focused R7a repair and new immutable acceptance review before beginning R7b/R7c: explicit scoped environments and declaration identities; complete form/declaration coverage; directory/interface-backed Dune ownership; an independent checker that enforces pinned path-to-blob identity and every exposed field; owned precise gaps; paired source regressions; and a cold deterministic gate with current evidence hashes.

No repository or candidate edits, frontend builds, commits, or writer contact occurred. Only scratch audit files and temporary test outputs were written. Final `git status --short` is unchanged:

```text
 M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json
```
