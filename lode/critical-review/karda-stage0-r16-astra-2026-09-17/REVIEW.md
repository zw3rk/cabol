# Karda Stage 0 R16 — independent bounded review

**REJECT. Do not grant the heavy regeneration/reproduction lease.** Candidate `7c302423f0c62e68f48c4ed90a700748bcb3061d` repairs several R15 cases, but still accepts a compiler-rejected hidden member with zero obligations, rejects valid scope certificates, and accepts comment-only R8 substitutes. The new compiler-error guard corrupts byte locations. The reproduction driver cannot complete even on a valid one-file fixture. These are tool defects that a full census or heavy gate cannot repair.

Reviewed immutable worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r16-luna`, branch `family/karda-stage0-r16-luna`, base `6b90262e560b9c06687e8e55ac2f4c681b665010`. Range: `37e60c2`, `56a54b6`, `eea8559`, `1077218`, `46658f8`, `7c30242`. Frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`.

The review applies the project instructions, locked migration goal and Karda design, Stage 0 work orders, [shared host-evidence design](../shared-ocaml-host-evidence-foundation-design-astra-2026-09-15/REVIEW.md), and [R15 rejection](../karda-stage0-census-r15-astra-2026-09-17/REVIEW.md). No applicable `CONTEXT.md` was found along the working paths. Executable probes ran only in reviewer-owned copies under `/tmp/karda-r16-astra-review-20260917`. OCaml was `5.3.0`.

## Repairs confirmed independently

- Production `scope_graph.main` now calls `semantic_records`; verification compiles `independent_scope.ml`. The checker has its own Dune support-obligation function. Poisoning both the copied producer executable/stamp and the producer source does not prevent the tiny checker from passing. The checker changes no input/cache files. The direct R15 shared-oracle call defect is repaired. This does not establish the accepted shared-foundation architecture or correct independent reconstruction.
- The exact R15 top-level named-signature hidden-member case now produces a missing-member obligation. Its `M.f` counterpart binds correctly. Latest duplicate exports now select the last declaration and pass the checker.
- Instance-variable calls bind to `instance-variable`, ordinary method names leave the outer value visible, and a same-named type parameter no longer captures a value application. Independent Typedtree controls show respectively `Texp_instvar "f/280"`, outer `Texp_ident "f/270"`, and outer `Texp_ident "f/270"`. The raw environments still place type parameters in the value list; the resolver filters them. This is evidence for the tested application binding, not complete namespace separation.
- Global obligation offsets reject equal-valued floats and booleans through the actual checker. The direct decoder also rejects null, strings, lists, objects, NaN, infinity, missing fields and added fields. Coherently changed negative, reversed, past-source and wrong empty ranges fail semantic reconstruction. Correct integer controls pass.
- Dependency-only Dune membership now produces matching context-only ownership. Top-level `include` inputs now create support obligations. Empty R8 Dune stanza expectations and the original ordinary-comment substitutes fail.
- All eight supplied R16 tests pass. The selected R15 source tests also pass. These results do not exercise full producer-to-checker acceptance for the valid certificates below.

## Blocker 1 — hidden members still pass; authentic positive certificates still fail

This complete tiny source produces a **passing production certificate with zero blocking obligations**:

```ocaml
module type S = sig val f : int -> int end
module A = struct module type S = sig val hidden : int -> int end end
module B = struct
  module M : S = struct let f x = x let hidden x = x end
  let v = M.hidden 1
end
```

The compact equivalent retained in `source-results.json` is rejected by OCaml with `Error: Unbound value "M.hidden"`. Replacing `M.hidden` with `M.f` compiles, but the checker accepts its false unresolved classification instead. Removing the outer `S` also lets a sibling's out-of-scope module type authenticate `M.hidden`; OCaml rejects that source as well.

The cause is visible in both reconstructions: [semantic.ml:333](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r16-luna/semantic.ml:333) and [independent_scope.ml:172](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r16-luna/independent_scope.ml:172) assign every ordinary structure at the same depth the same `<module>` path. Both keep module types in a mutable registry and choose entries by path prefix. Thus sibling `A` and `B` share a module-type scope. Removing the duplicate body walk repaired the original top-level example, but did not remove this scope collision. Separate files still reproduce the same incorrect semantic model.

The following independently compiled positive sources still fail the full tiny checker:

| Positive source control | Generator/checker result |
| --- | --- |
| Functor parameter `X` shadows outer `X` | `FAIL: module identity probe.ml` |
| Outer/local/outer `let module M` calls | `FAIL: module identity probe.ml` |
| Alias `N = M` captured before local `M` rebinding | `FAIL: module identity probe.ml` |
| Nested constrained signature exposing `M.N.f` | `FAIL: module identity probe.ml` |

The declaration-domain repair for `module-parameter` does not fix the module-table loop at [check_scope.py:540](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r16-luna/check_scope.py:540). It still gathers only same-named `kind="module"` declarations, and rejects a real parameter/local/signature module when an unrelated same-named declaration exists.

R15's other missing evidence also persists: qualified `A.S` loses its valid member; top-level class bodies lose outer bindings; object self and unpacked-module binders are omitted; an or-pattern produces two logical declarations for one compiler binding; `let v = M.f` gets a false missing-export obligation; and `let open struct end in 1` gets a false missing-open obligation. These were checked through tiny source generation, certificate checking and compiler controls, not inferred from old review results.

The required accepted shared host-evidence certificate and versioned Karda consumer adapter remain absent. The shared design explicitly requires replacing these local scope implementations, and does not permit M2 acceptance with unproved required contexts.

## Blocker 2 — the new compiler rejection guard changes the wrong call

[scope_graph.py:189](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r16-luna/scope_graph.py:189) computes line starts with Python character lengths, while OCaml locations are byte offsets. With twenty `é` characters in a preceding string:

```ocaml
let marker = "éééééééééééééééééééé"
module M = struct let f x=x end
let good = M.f 1
let bad = M.missing 1
```

The actual callee spans are `M.f = [99,102)` and `M.missing = [115,124)`. The guard reconstructs the compiler's error as `[95,104)`. Consequently, `inspect_source` changes the valid `M.f` call to unresolved and adds a false `compiler rejected qualified reference` obligation. It also leaves that call's old binding IDs and export proof attached. The ASCII counterpart keeps `M.f` bound; the Unicode source without the bad declaration compiles and keeps it bound.

This guard runs only in `inspect_source`, not production generation or verification. It therefore gives helper tests different semantics from the certificate path. It parses only single-line diagnostic headings and has no authenticated Dune/import context. A test-helper compiler rejection must not substitute for correct scope reconstruction or silently rewrite unrelated binding evidence.

## Blocker 3 — all three Dune inputs authenticate, but compilation contexts do not

Fresh read-only comparison against the pinned Git blobs authenticated every Dune source. Both current parsers agree on all three records:

| File | Stanzas | SHA-256 |
| --- | ---: | --- |
| `src/karda/dune` | 2 | `ad0437b62f640d1254008cda2f3931bb28d7febf06e694737f8efd6f9baaa1eb` |
| `src/karda/public_publish/dune` | 1 | `3a0ab9fb5c82a0d015125086fb5e20c87af971e1a1fb181fd3c2533e199d24ab` |
| `test/karda/dune` | 34 | `a7391272d02a8b8d74183c61b858ec9791be21204d5f08774356c34f3e46e3fe` |

This proves stanza-source consistency. It does not supply the required support closure, unit identities, interface/wrapper/private views, effective flags, installed-client command contexts, or authenticated generated/copy input-output edges.

Ten tiny Dune source controls establish the remaining gaps:

- `(copy_files ../missing.ml)` still disappears: zero support obligations and a passing certificate. The parser special-cases only `copy_files#` at [scope_graph.py:484](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r16-luna/scope_graph.py:484); listing `copy_files` among nested fields does not handle the top-level stanza.
- `copy_files#` and `include missing.inc` produce zero-span text obligations, not authenticated input edges. A missing include can coexist with ordinary library ownership and certificate acceptance; it remains an explicit blocker, not a proved context.
- A rule before its compiling library assigns `probe.ml` to `rule:src/dune`. Generated targets without any recipe merely create target obligations. Support rows still lack distinct stanza identities and exact spans.
- `(flags -nopervasives)` is retained as text, but `ignore` still binds to the hard-coded prelude with zero blockers. The independent tiny `ocamlc -nopervasives` control rejects it. A disabled library still owns the source with zero blockers.

The R8 Dune adapter also accepts `(tests (names fake))`, a nonexistent copy input, and a generated target whose only action is `(echo unrelated)`. Requiring any action does not prove the target bytes or their provenance.

## Blocker 4 — R8 still accepts comment-only forms and does not preserve source-string semantics

The authentic copied runner returns `PASS source-bound R8 controls=9`. Deleting all supplied declaration expectations also returns that success. Empty Dune stanza expectations now fail.

The ordinary-comment attack is fixed, but this valid OCaml comment defeats the replacement scanner:

```ocaml
(* "*)" gen3 compile assert *)
let v = ignore ()
```

OCaml keeps the quoted `*)` inside the comment. The hand-written scanner closes the comment at that delimiter, exposes the required terms, and accepts the GEN3 adapter. Using the actual frozen assertion objects, all **ten** OCaml adapter inputs accept this form: MODE/local call, GEN3/5/7/10/11, located client, installed client, and both file/argv inputs. Required declaration names, where present, are unit-valued placeholders. All ten sources compile and each has exactly one application: unrelated `ignore ()`.

All ten adapters also accept their required terms in an unused ordinary string plus `ignore ()`. [characterize_r8.py:136](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r16-luna/characterize_r8.py:136) still tests substrings rather than corresponding executable AST nodes, input derivations, calls or assertions.

These direct tests isolate adapter semantics from the outer frozen-byte check. They do **not** claim that the full runner accepts modified authentic source bytes.

The string-preservation follow-up remains incomplete:

- Ordinary `"Surface.compile_auto (*kept*)"` retains the literal comment markers.
- The equivalent valid quoted string `{|Surface.compile_auto (*kept*)|}` loses `(*kept*)` in `_executable_text` and fails the same required-form check.
- A multiline ordinary string containing a line `% kept` loses that line through the final regex, although the compiler retains it in the decoded constant.

These are observable inspection errors; no claim is made that the original source files were rewritten. Use compiler-decoded constants with source provenance and real call/value relationships. A text scanner that counts arbitrary string content as executable evidence cannot establish string fidelity or any of the nine required historical semantics. The earlier gaps in locked FC01 coverage, actual MODE sites, GEN builders/outcomes, located input bytes, virtual installed hosts, file/argv edges and coherent semantic deletion therefore remain open.

## Blocker 5 — reproduction has two deterministic failures and incomplete scope

[reproduce.py:14](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r16-luna/reproduce.py:14) changes the source pin from `e6827f7...` to the R15 **tool** commit `6b90262...`. The physical manifest still names `e6827f7...`. Read-only `git cat-file -e` proves `6b90262:src/karda/karda.ml` is absent, while `6b90262:source/src/karda/karda.ml` exists. The analyzer receives the former layout beneath the extracted archive, so the configured production reproduction cannot find its source paths.

Independently, [reproduce.py:102](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r16-luna/reproduce.py:102) compares complete run dictionaries. Each dictionary now contains the distinct temporary paths in `build_command` and `analyze_command`. Two successful runs can never compare equal.

A tiny controlled execution of the unmodified `main` confirmed this second failure. Only `ROOT` and `PIN` were set to a reviewer-owned Git repository containing `let v = 1`; the real compiler built and ran the real candidate analyzer twice. Both executions exited 0, produced identical inventory/application digests, and matched the tiny candidate. Reproduction nevertheless raised `FAIL complete fresh-source reproduction`. The only differing run fields were `build_command` and `analyze_command`. The existing incomplete receipt stayed incomplete: this failure is closed, but prevents qualification.

Archive/build/analyze argv and exit metadata improve, but the driver still reproduces only the physical application projection. It does not reproduce scope resolution, checker acceptance, R8 semantic evidence or a complete current seal. Compiler version strings are not the full toolchain identity; captured diagnostics and commands' working directories are not retained in the receipt. Separate deterministic semantic artifacts from per-run operational metadata.

Existing `out/reproducibility.json` remains `complete: false` from R15. The supplied scope graph still declares the R15 resolver. Six sealed tool hashes are stale (`scope_graph.py`, `check_scope.py`, both semantic walkers, `characterize_r8.py`, `reproduce.py`), and the seal's file list omits `test_r16_red.py`. These retained artifacts do not qualify R16. They were not regenerated during review.

## Commands, outcomes and limits

All collectors and raw fixtures are retained under `/tmp/karda-r16-astra-review-20260917`. The source and Dune wrappers set only the checker's two trusted physical-file hashes to the corresponding tiny fixtures; they do not patch semantic logic or expected bindings. Commands inside collectors retain their argv, outcomes and compiler/checker diagnostics. No production parse, census regeneration, full checker, full mutation suite, corpus/integration gate, Dune build or heavy reproduction gate ran. No heavy lease was requested.

```sh
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r16-astra-review-20260917/source_controls.py
timeout 45 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r16-astra-review-20260917/source_controls.py
timeout 25 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r16-astra-review-20260917/source_controls.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r16-astra-review-20260917/dune_controls.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r16-astra-review-20260917/focused_controls.py
timeout 90 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r16-astra-review-20260917/r8_extra_controls.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r16-astra-review-20260917/schema_controls.py
timeout 45 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r16-astra-review-20260917/extra_controls.py
timeout 30 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r16-astra-review-20260917/reproduction_control.py
timeout 80 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r16-astra-review-20260917/r8_runner_controls.py
timeout 25 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r16-astra-review-20260917/paired_controls.py
```

The first source collector reached its aggregate 60-second limit after 20 complete cases (exit 124). Its partial evidence was preserved; the resumable collector ran only unfinished/new cases under the next two bounds (both exit 0). All **28 source/compiler/checker cases** then completed. No individual 10/15-second compiler/checker/generation control timed out. All other collectors exited 0 as evidence collectors; expected test refusals and the deliberate reproduction failure are recorded within their results.

The ten tiny Dune cases completed. All 17 negative tiny certificate mutations were refused; the poisoned-cache positive passed without changing files. The selected 17 focused tests recorded 16 passes and one failure: the existing R14 object test incorrectly requires an outer-value binding for an instance-variable call. Typedtree establishes that this expectation is wrong. It was left unchanged and is not used to reject the corrected instance-variable implementation. Any test correction needs its own explicit review under the project test policy.

`make -n check` omits R14 and R16; `make -n test-r14` does nothing; `make -n test-r16-red` exits 2 because no target exists. The R16 positive test directly calls `checker_resolution` on checker-produced records; it does not run the full certificate checker, which is why the four positive failures are missed.

The smallest next useful gate is a compiler-controlled producer-to-checker suite using the accepted shared scope/context foundation. It must include the exact hidden-member pair above, the four valid certificate cases, Unicode diagnostic locations, lexical OCaml comment/string cases, and a successful one-file reproduction before any production lease. Complete required Dune contexts and actual R8 semantic adapters before requesting M2 acceptance. This review grants no integration, milestone closure, or later-stage approval.

## Retained evidence and immutability

All **263 candidate files** retain their bytes, size, inode and mtime; no file was added. Candidate HEAD and clean Git status are unchanged. The dirty migration ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size 11,628,007, inode `233350408` and mtime_ns `1789392383807807861`. It was neither changed nor staged. Only this report is committed. No push or integration occurred.

| Evidence in `/tmp/karda-r16-astra-review-20260917` | SHA-256 |
| --- | --- |
| `source-results.json` | `a8ffcf0539ced96f57f78f9db8f584eaded611456b39709e18793fa6abde89d7` |
| `dune-results.json` | `522868795f161c7ba1c78c561f38f38fd3696d40d624761064498ce692c10988` |
| `schema-results.json` | `28dec36f54a1ca1e581ec8e8b6f38613a0b11afd31b7e7b9b214f83541e86a6e` |
| `focused-results.json` | `9e34b0f76600c9be47f67d7371a0db18b647ce83e778d51fd48ed9d7c23bde8d` |
| `r8-extra-results.json` | `a3249eae84c13a692d2f107b912cdedff9053f1433fb2a025ea7a72f0bbd0748` |
| `r8-runner-results.json` | `1df2d1ecfb44f563635a640cbef4014494442afb9ddd9c18e90ac2e1e55f34e0` |
| `extra-results.json` | `d96562127e0d9a9336c143c36d426deb76160283150468ac6ca58c2972457ebf` |
| `reproduction-results.json` | `c76a9f2bb046b753507d456e4a15d6014b8bd752e8d0d2511ecab4dc9b73201d` |
| `paired-results.json` | `ab14c026c41411019a64ca9718ec3bd94ebbe79545d6b154e2e91dda5457ec39` |

`final-results.json` records the complete collector/result hashes and final preservation check.
