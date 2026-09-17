# Karda Stage 0 R17 — independent bounded review

**REJECT. Do not grant the heavy regeneration/reproduction lease.** R17 repairs the exact R16 sibling-signature case and the four rejected positive module certificates. It still accepts compiler-rejected hidden members with zero blocking obligations. R8 still accepts comment-only and unused-string substitutes. Compiler rejection ranges still corrupt an unrelated valid call on legal Unicode source. Required Dune contexts remain unproved, and the configured reproduction archive fails before analysis.

Reviewed immutable worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r17-luna`, branch `family/karda-stage0-r17-luna`, HEAD `4831cbfeda6d00a4afd0402d3e98d84efee0380e`. Base: `7c302423f0c62e68f48c4ed90a700748bcb3061d`. Exact candidate chain:

```text
c24b95c0c5637632401eafc38551981e76d09e3d  test: add Karda Stage 0 R17 red controls
96d542db4970c81049d573623cc266942ad5b208  fix: close Karda Stage 0 R17 certificate blockers
e3b79ddf01b363e12ef99437b25a4fa6b0c6e473  refactor: centralize Karda Dune context selection
b94766b835de6ea80d7f8fec7eb2f89df538b1f7  test: exercise independent R17 certificate checks
4831cbfeda6d00a4afd0402d3e98d84efee0380e  fix: make Karda R8 comment scanning lexical
```

The review applies the project instructions, locked five-language migration goal, Phase 8 Karda authority, Stage 0 work orders, [shared host-evidence design](../shared-ocaml-host-evidence-foundation-design-astra-2026-09-15/REVIEW.md), and [R16 rejection](../karda-stage0-r16-astra-2026-09-17/REVIEW.md). No applicable `CONTEXT.md` was found along the working paths. Frozen source authority remains `e6827f7ef3aca40b685f08f7de10c36af280540e`. Executable probes used reviewer-owned copies under `/tmp/karda-r17-astra-review-20260917`; OCaml was `5.3.0`.

## Repairs confirmed independently

- Both R16 sibling-signature hidden-member sources now retain missing-member obligations. The valid outer-signature counterpart binds `M.f` correctly.
- Full tiny producer-to-checker certificates now pass for functor-parameter shadowing, outer/local/outer module scope, alias capture, and nested signature exports. Their qualified calls select the expected visible member. The compiler independently accepts these sources. These checks go beyond R17's helper-only `checker_resolution` test.
- The original `é` diagnostic case now reports `[115,124)` for `M.missing`, keeps `M.f` bound, and has passing ASCII and valid-Unicode controls.
- Plain and quoted comments, and unused ordinary strings followed only by `ignore ()`, now fail all ten tested OCaml R8 adapter inputs. Empty Dune stanza expectations remain rejected.
- Top-level `copy_files` now creates a support obligation. A generator rule before a compiling library now selects `library:actual` as the owner. Dependency-only membership remains context-only.
- Reproduction restores the frozen source pin and compares canonical run data separately from path-bearing provenance. The real unmodified reproduction function succeeds on a one-file reviewer Git repository after setting only `ROOT` and `PIN`: both real builds and analyses exit 0, canonical records match, and provenance differs. This closes R16's inevitable temporary-path comparison failure.
- Instance-variable, ordinary method, type-parameter, latest-export, and strict obligation-type repairs remain intact in the tested cases. Negative/reversed/out-of-source/incorrect-empty obligation ranges are refused; valid integer controls pass.

## Blocker 1 — module constraints still authenticate hidden members

This complete source generates a certificate that the full tiny checker accepts with **zero blocking obligations**:

```ocaml
module type S = sig val f : int -> int end
module M : S = struct
  module type S = sig val hidden : int -> int end
  let f x = x
  let hidden x = x
end
let v = M.hidden 1
```

The compact equivalent in `source-results.json` is rejected by OCaml with `Error: Unbound value "M.hidden"`. Replacing the last call with `M.f 1` compiles, but the certificate incorrectly classifies `M.f` as unresolved and the checker accepts that false classification.

Both walkers elaborate the body before resolving the annotation: [semantic.ml:340](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r17-luna/semantic.ml:340), [independent_scope.ml:176](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r17-luna/independent_scope.ml:176). The body inserts its `S` into a global module-type registry, and prefix lookup then selects that inner declaration for the outer annotation. The annotation must use the environment at its own lexical position.

Module names also remain insufficient scope identities. This separate control passes production and checking with zero blockers:

```ocaml
let a = let module M = struct
  module type S = sig val hidden : int -> int end
end in 1
let b = let module M = struct
  module N : S = struct let hidden x = x end
  let v = N.hidden 1
end in 2
```

OCaml rejects `S` as unbound in the second local module. Both `M` scopes still share the same name path, and the first signature survives scope exit.

The remaining R16 adjacent gaps also reproduce: qualified `A.S` loses its valid member; a top-level class method loses an outer function binding; object self and unpacked-module binders are missing; an or-pattern emits two declarations for the compiler's one binding; `let v = M.f` gets a false missing-export obligation; and `let open struct end in 1` gets a false missing-open obligation. Each has retained source, producer output, checker outcome and compiler evidence.

Use persistent lexical module-type environments and scope identities, through the required accepted shared host-evidence foundation. The accepted work order requires a versioned Karda consumer of that foundation; this candidate still supplies two local scope implementations instead. No accepted shared certificate or consumer adapter is present.

## Blocker 2 — valid Unicode still causes unrelated-call rejection

The byte-counting repair is incomplete because [scope_graph.py:213](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r17-luna/scope_graph.py:213) uses Python `str.splitlines`. That function treats U+2028 and U+0085 within an OCaml string as new source lines, unlike the compiler.

`byte-results.json` contains the exact UTF-8 bytes for these sources. With an actual U+2028 character following `x` inside `let marker = "x…"`, followed by the usual `M` declaration, `M.f 1`, and `M.missing 1`:

| Fact | Byte range |
| --- | --- |
| Actual valid `M.f` callee | `[63,66)` |
| Actual rejected `M.missing` callee | `[79,88)` |
| Range reconstructed by the guard | `[62,71)` |

The compiler reports only `M.missing` as unbound on line 4. `inspect_source` changes the unrelated `M.f` to unresolved and adds a false rejection obligation, while leaving its former module/member IDs and export proof attached. U+0085 reproduces the same error. ASCII, ordinary non-ASCII characters and a backslash-escaped newline provide passing controls.

This guard still runs only in `inspect_source`, not production generation or checking, and has no authenticated Dune/import context. Correct the byte/line interpretation and inconsistent binding records; do not use the helper guard as a replacement for the production resolver.

## Blocker 3 — Dune metadata is not a complete compilation context

All three frozen Dune files still match both the source manifest and the controller's pinned Git blobs. Independent parsers agree on their 2, 1 and 34 stanzas. This authenticates the input text, not its effective compilation contexts.

The ten tiny Dune controls show:

- `(flags -nopervasives)` still binds `ignore` to `prelude:ignore`, with zero blocking obligations and a passing certificate. The independent `ocamlc -nopervasives -i` control rejects `ignore` as unbound.
- `(enabled_if false)` still owns the source as `library:actual`, with zero blockers and a passing certificate. The new context helper records `disabled=True`, but owner selection and semantic resolution do not enforce it.
- `copy_files`, `copy_files#`, missing includes, and generated targets produce zero-span text obligations. No authenticated source/input/output derivation edges or exact stanza identities/spans prove those contexts. Recording these obligations is better than omission, but does not close them.
- A generated target is now attributed to its compiling library, but the generated bytes and action provenance remain unproved.

The helper advertised as a “complete selected Dune compilation context” returns metadata; the certificate's host rows retain only owner and Dune path. Flags are not applied to name resolution. Support closure, interfaces, wrapper/private views, conflicting ownership, and installed-client command contexts remain outside the accepted evidence.

The R8 Dune adapter still accepts its authentic `{"kind":"tests"}` assertion against this substitute:

```lisp
(tests (names fake))
(copy_files# /nonexistent)
(rule (target fabricated.ml) (action (echo unrelated)))
```

An action's existence does not prove that it creates the declared bytes. Required context obligations block M2 under the shared design.

## Blocker 4 — R8 still accepts non-executable semantic substitutes

The original ordinary-string-in-comment attack is fixed, but this valid OCaml comment bypasses the new scanner:

```ocaml
(* {|*)|} gen3 compile assert *)
let v = ignore ()
```

OCaml treats the raw-string `*)` as comment content. The hand-written scanner closes the comment there and exposes the remaining terms. The actual frozen assertion objects accept this source for **seven of ten** OCaml adapter inputs: all five GEN inputs, the installed client, and the FC05/FC06 file/argv input. All ten probes compile, and each has exactly one application: unrelated `ignore ()`. The three adapters requiring dotted callee names reject this substitute.

Tagged raw strings and a nested-comment control also pass incorrectly:

```ocaml
(* outer (* {|*) *)|} gen3 compile assert *) *)
let v = ignore ()
```

There is a second, simpler bypass. Each of the same seven adapters accepts its required words in an ordinary comment or unused string when followed by unrelated `succ 1`. [characterize_r8.py:198](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r17-luna/characterize_r8.py:198) explicitly falls back to raw-text membership when any application other than `ignore` or `Pervasives.ignore` exists. That condition proves no relationship between the terms and executable behavior. Even `let gen3_compile_assert = ()` plus `ignore ()` passes the GEN3 adapter through substring matching, with no compile operation or assertion.

Nested ordinary comments, escaped ordinary strings and unused tagged raw strings without the bypass are rejected. A real `assert (compile (gen3 true))` positive passes. The lexical failures are compiler-controlled, not assumed from textual resemblance.

These direct adapter tests isolate semantics from the outer frozen-byte hash. They do **not** claim that the full runner accepts changed authentic bytes. The authentic copied runner passes all nine controls; deleting all supplied declaration expectations also passes, while empty Dune assertions fail.

Masking strings no longer destroys the retained source bytes, but it does not supply compiler-decoded constants or derivation proofs. The fallback admits arbitrary comment/string terms. Actual MODE sites, GEN builders/outcomes, exact located input bytes, virtual installed hosts, file/argv edges and semantic deletion therefore remain unproved. Require the corresponding AST assertion, resolved call and value/input relationships, rather than adding more term exclusions.

## Blocker 5 — production reproduction still cannot find the source authority

The canonical/provenance split now works in the successful one-file control. The configured production command still fails:

```sh
git -C /Users/angerman/Projects/zw3rk/cabol-karda-stage0-r17-luna \
  archive --format=tar e6827f7ef3aca40b685f08f7de10c36af280540e
# exit 128: fatal: not a tree object: e6827f7ef3aca40b685f08f7de10c36af280540e
```

The tool worktree belongs to `/private/tmp/cabol-karda-stage0-r9.L9dwJB/.git`; the frozen source commit is absent there. Read-only `git cat-file` controls confirm the commit and `src/karda/karda.ml` exist in the controller repository. [reproduce.py:43](/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r17-luna/reproduce.py:43) still archives `ROOT`, the tool directory. Supply and authenticate the source repository separately from the tool root.

The driver still reproduces only the physical application projection, not scope resolution, checker acceptance, R8 semantics or a complete seal. Build/analyze commands and working directories are now retained separately, but captured diagnostics and full toolchain identity remain absent from the receipt. Existing candidate artifacts remain historical: `out/reproducibility.json` is incomplete, the stored graph names the R15 resolver, six sealed tool hashes are stale, and the seal omits the new test file. They were deliberately not regenerated in this review and cannot qualify R17.

## Independence, focused checks and limits

The producer uses `semantic.ml`; the checker recompiles `independent_scope.ml` and reconstructs Dune support obligations through its own functions. The checker imports only `ROOT` and the checker-specific launcher from `scope_graph.py`; it does not call the producer resolver or use a shared semantic result as its oracle. Poisoning the copied producer source, executable and stamp together still yields a passing tiny checker, with **no file bytes, sizes, inodes or mtimes changed** during checking. Both paths still use `validate.independent_records` / `independent.ml` for raw physical application enumeration. That layer is shared; the separate scope walkers are not evidence of complete traversal independence. Separate files also implement the same wrong module-type model, as the compiler controls above prove. Code separation does not establish semantic correctness or the required shared-foundation architecture.

All six supplied R17 tests and all eight R16 tests pass. The selected R15/R14 suite brings the focused total to **22 passes and one failure**. The failure is the previously identified R14 test that demands an outer-value binding for an instance-variable call. The compiler's Typedtree selects the instance variable. The test was not changed and is not used to reject the corrected implementation.

`make -n check` still omits R14, R16 and R17. `make -n test-r14` does nothing; `make -n test-r16-red` and `make -n test-r17-red` exit 2 because no rules exist. `git diff --check 7c30242..HEAD` exits 0.

Exact collector commands, from the reviewer scratch directory, were:

```sh
timeout 55 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r17-astra-review-20260917/source_controls.py
# run twice: first exit 124 after 17 complete cases; resumed run exit 0; 32 total cases
timeout 55 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r17-astra-review-20260917/dune_controls.py
timeout 100 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r17-astra-review-20260917/r8_extra_controls.py
timeout 40 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r17-astra-review-20260917/byte_controls.py
timeout 40 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r17-astra-review-20260917/lexical_controls.py
timeout 30 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r17-astra-review-20260917/reproduction_control.py
timeout 60 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r17-astra-review-20260917/focused_controls.py
timeout 45 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r17-astra-review-20260917/extra_controls.py
timeout 20 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r17-astra-review-20260917/independence_controls.py
timeout 25 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r17-astra-review-20260917/paired_controls.py
timeout 80 env PYTHONDONTWRITEBYTECODE=1 python3 -u /tmp/karda-r17-astra-review-20260917/r8_runner_controls.py
```

Other than the stated resumable aggregate timeout, every collector exited 0; expected compiler/test refusals are retained in their result records. No individual compiler/checker probe timed out. Evidence includes 32 source/compiler/checker cases, ten Dune certificates, 60 adapter/compiler substitutes, eight lexical controls, five diagnostic-range controls, strict schema/range controls, the read-only independence control, and the successful one-file reproduction. Tiny wrappers set only the two trusted physical-file hashes to their own fixtures; they do not patch resolver/checker semantics.

No production physical census, full scope checker, full mutation suite, corpus/integration gate, frontend/Dune/Lean build, or heavy reproduction gate ran. The failed archive command returned no archive bytes. All candidate execution occurred in reviewer-owned copies. No heavy lease was requested or granted.

The smallest next useful work is the accepted shared scope/context adapter plus the exact compiler-controlled hidden-member pairs above, executable R8 assertion/value relationships, a byte-correct source-range control, and a source-repository-aware tiny reproduction. Fix and review those before scheduling production regeneration. This report grants no integration, M2 closure, Stage 0 closure, or later-stage approval.

## Retained evidence and immutability

All **265 candidate files** retain their bytes, size, inode and mtime; no file was added. Candidate HEAD and clean Git status are unchanged. The protected dirty migration ledger retains SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, size 11628007, inode `233350408` and mtime_ns `1789392383807807861`. It was neither changed nor staged. Only this report is committed. No push or integration occurred.

Evidence is retained under `/tmp/karda-r17-astra-review-20260917`. `final-results.json` records collector hashes, result hashes and the final preservation check.

| Evidence | SHA-256 |
| --- | --- |
| `source-results.json` | `6f6c04d712e1fb891376cd3c64ae94dbb36f1dd7290580115e146004a7f055e7` |
| `dune-results.json` | `02ccbf81129aa30cc81cf12bbb49abb57515a1b35056cd8d7ac178ed07ab0c97` |
| `r8-extra-results.json` | `ccb2356bc6f9fb91f1af8b4ced00a999c3d26d9cfcc438e0920859223b8ecb18` |
| `byte-results.json` | `5c43cefea0e2ac43ffaffb4170e387510e4b6e1ba95ac0dc3a8366a15d2df51f` |
| `lexical-results.json` | `e891900000f2a5e0f4d7fda09a334395c810a47060618757fb91460459ee0fcf` |
| `reproduction-results.json` | `e9967cca208d67786f34e33d7219dc2f207e13a7cbbe7e1e92759aa1a5d1c57c` |
| `pin-results.json` | `8cc5f8cf13b4f47cb128bb23b00432939d820ba110f13cc3dcd8fda188b770d3` |
| `focused-results.json` | `d0695ac13074dd2872b0c35d48a7ad2d90ba5abfeecc08b6a116984290200712` |
| `extra-results.json` | `71b0c8b1484864eac10c629546fc68b7bdf06b945da7fc4022bbefb29e50c5ce` |
| `independence-results.json` | `fdf60a2fdb490c816cd2321e403c7637e6088f0c8e95a51d88d2e458322b43b0` |
| `paired-results.json` | `fe4686963e9ac6a7d81b9edbe359698c1d43b602266ae3c780ad362dfdccac4e` |
| `r8-runner-results.json` | `3ef96e14219de995e612fbb6654e028a9351fae80eb99616eb529c5c5587f8ea` |
