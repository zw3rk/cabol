REJECT.

CardaLog R7a6 repairs several R7a5 inconsistencies, but it is not an accepted Stage 0 language-tooling foundation. The adapter crashes on an ordinary unqualified binding group. Both local walkers still omit required source declarations, and a valid constrained signature include makes them disagree. The Dune checker shares the producer's ownership function. Shared Milestones C–F remain explicitly unavailable. These findings prevent acceptance independently of the heavy checks deliberately excluded from this review.

Candidate: `/tmp/cardalog-stage0-r7a5-work`, immutable commit `f47fca5c13831862f2ab7d93ead73a7cdba66072`. The directory name still says R7a5; this review concerns R7a6 at that exact commit. Compared with the prior reviewed commit `9657ad032bd1e7c895ccd0a4d9ca318285c4325c`, the candidate contains eight commits and 16 changed files. Authoritative census source: `/Users/angerman/Projects/zw3rk/cabol` at `e6827f7ef3aca40b685f08f7de10c36af280540e`. Controller HEAD when the executable controls started: `d5cb498dde512555e915e63b386b4d250e75f791`, branch `integration/four-language-completion-20260908`.

This review uses the applicable agent instructions, the active five-language goal's Stage 0 and independent-review requirements, `locked-surface-migration-2026-09-14/STAGE0-WORK-ORDERS.md`, the shared host-evidence design review of 2026-09-15, and the complete R7a5 rejection. It does not change locked language syntax or accept later value-flow, assertion, product or migration claims.

Independent commands, exact fixture bytes, outputs and snapshots are retained at `/tmp/cardalog-r7a6-astra-review.WxUa1Q` (resolved path `/private/tmp/cardalog-r7a6-astra-review.WxUa1Q`). The principal files are `review_controls.py`, `adapter_positive_control.py`, `commands.json`, `tiny-walkers.json`, `adapter-positive-controls.json`, `adapter-controls.json`, `dune-controls.json`, `frozen-audit.json`, `binary-audit.json`, `retained-receipts.json` and `immutability.json`. This review reproduced the reported issues independently; it does not rely on the interrupted review's conclusions as evidence.

**1. The adapter rejects a legitimate binding-group representation before reaching the shared checker.**

At `shared_adapter.py:183`, the expected ordinary group is `_hash("binding-group", [owner_key])`. `qualified` is assigned only when the supplied group differs from that value, but line 188 uses it unconditionally. For the first ordinary source declaration this raises:

```text
UnboundLocalError: cannot access local variable 'qualified' where it is not associated with a value
```

The independent control compiles this source successfully with OCaml 5.3.0:

```ocaml
let f x = x
let a = f 1
let b = f 2
let c = f 3
```

It constructs source-bound local adapter records for `f` and the three applications, using the declared identity algorithms. With the ordinary unqualified group the adapter raises the exception above. With a role-qualified group it loads the declaration and preserves all three applications. With an invalid group it raises `CertificateError: ...binding_group: identity mismatch`. These paired controls isolate the conditional error; they do not claim that the local test bundle is an accepted shared C–F certificate. They use the explicit `allow_unverified=True` seam.

The ordinary group is not an invented expectation: `scripts/host_evidence/producer/syntax_index.ml:116` creates pattern groups from the unqualified owner path, and `scripts/host_evidence/identity.ml:6` hashes that path. A separate control reaches the same exception with the repository's retained `negative_patterns.bundle.json`; that is a negative-pattern syntax fixture, not a valid-program positive control. The compiler-accepted source above supplies the positive source control.

The old application-loss bug is repaired. A declaration-free local bundle with three distinct applications returns three equal application records; the role-qualified declaration control also retains all three. Preserve this repair, but add coverage for ordinary groups and mixed declaration order. The current four R7a6 witnesses pass while missing the crash because their adapter witness supplies no declarations.

**2. Walker agreement still hides omitted declarations; one valid include also breaks agreement.**

Both walkers were freshly compiled outside the candidate. Fourteen tiny source fixtures were then compiled with `ocamlc -c` and passed through each walker. All compiler and walker invocations exited 0. The table reports emitted records, not inferred corpus completeness.

| Compiler-accepted source control | Producer | Independent walker | Required missing fact |
|---|---|---|---|
| `module M : sig val f : int -> int end = struct let f x = x end` | 0 signature rows | 0 signature rows | The signature's `f` declaration |
| `module F (X : sig val f : int end) = struct let y = X.f end` | Only module `F`; 0 signature rows | Same | Parameter module `X` and signature value `f` |
| Interface `open List` followed by `val f : int` | `opens = 0` | `opens = 0` | The signature open; paired structure open is counted |
| `external plus : int -> int -> int = "%addint"` | No declaration rows | No declaration rows | Primitive value declaration `plus` |
| `let id (type a) (x : a) = x` | Only value binders `id`, `x` | Same | Local type declaration `a` |
| `include (sig type t val f : t end with type t = int)` in an interface | 1 signature row | 2 signature rows | Producer drops nested `f`; both omit type `t` |

For the constrained include, the producer records only `<include>` at bytes `[0,52)`. The checker additionally records `f` at `[20,29)`. The direct positive pair `include sig type t val f : t end` yields the include and value rows in both walkers. `analyzer.ml:42` recurses only for a direct `Pmty_signature`; `independent_inventory.ml:29` calls its module-type traversal, which handles `Pmty_with`.

The constrained-module and functor cases show a separate traversal gap: these signature traversals are not wired into the relevant structure module expressions. Both walkers also discard signature opens, primitive declarations and newtype parameters. Their common omissions cannot be validated by comparing their totals. The or-pattern control `Some x | Some x` still emits two `x` occurrence rows without a logical declaration that joins them. Source ownership, exhaustive syntax and logical declarations remain requirements of the shared foundation.

Several previous failures are repaired and should stay repaired. The ordinary `let f x = x` / `let y = f 0` pair emits three equal namespace-bearing binder rows and equal application rows. Nested `Outer.Inner` and recursive `A`/`B` structures each emit exactly two module records. A module-type interface containing `val f` emits both records in both walkers. The first-class-module parameter control emits equal `use` and module-namespace `M` rows.

**3. Dune ownership is not independently reconstructed.**

The commented-module and simple ordered-set subtraction controls now pass: a commented `(modules fake)` does not replace `(modules good)`, and `(modules :standard \ main)` excludes `main`. These are verified local repairs.

However, `dune_ownership.py` and `validate_foundation.py:4` both import `owns_module` from `dune_parse.py`. The checker also aliases its parsing routines to `dune_parse.top_level` and `dune_parse.stanza` at lines 40–42; producer field parsing uses the same comment removal and matching approach. The design authority expressly forbids shared producer/checker Dune ownership logic.

A small local control demonstrates why this matters:

```lisp
(rule (target generated.ml) (action (write-file generated.ml "let x = 1")))
```

The parsed rule has no `modules` or `names`, so `owns_module` returns true for `good`, `main` and `unrelated`. Both producer and checker iterate same-directory stanzas without filtering them to compilation owners. A generation rule must supply a derivation edge for its target, not ownership of every unrelated module. This observation exercises the local function only; no Dune build or whole-candidate forged-evidence run was performed.

The frozen sidecar has two selected Dune files, 124 ownership entries and two explicit installed-client context gaps. It does not supply the required support closure, independent compilation-context reconstruction or accepted shared Milestone D evidence. Fix these in the shared owner and consume the accepted certificate; a second matching local ownership view is insufficient.

**4. The current sealed bytes are consistent; stale receipts cannot qualify this revision.**

The R7a5 frozen-schema and stale-binary findings are repaired. The current report schema is `cardalog-stage0-r7a6-foundation-v1`; the seal schema is `cardalog-stage0-r7a6-evidence-v1`. All 16 sealed file digests match the frozen bytes. Both tracked executables are byte-for-byte equal to fresh standalone builds of their corresponding current sources. The fresh producer still emits its existing unused-variable warning for `count`; this is not a new acceptance blocker.

The 171 scope paths equal an independently selected path list from the pinned Git tree. Every scope mode/object pair matches that tree. Every retained source payload matches its Git blob identity, SHA-256 and byte count. The report scope matches those rows. The embedded 124-host inventory equals the supplied inventory enriched with source hashes and sizes. All 124 retained producer/checker inventory rows agree on the compared form, count, binder, declaration, open/include and application-row fields. This is a frozen-evidence consistency result; this review did not regenerate those inventories.

The candidate's recorded counts are:

| Record | Count |
|---|---:|
| Physical source rows | 171 |
| OCaml hosts | 124 |
| Applications | 36,198 |
| Forms | 15,648 |
| Patterns | 42,402 |
| Binder rows | 22,925 |
| Module rows | 315 |
| Signature rows | 414 |

All 36,198 applications now say `needs_context`. The report retains 36,198 lexical gaps, two Dune context gaps and the two R7b/R7c follow-ups. It no longer freezes the old false resolved identities.

`out/determinism-r7a4.json` still records two hashes of the old report, `13c9d82c11da977d4fbe55c5db9d532b4cae06a82d7c468cf2643e8e13466aa2`, while the current report hashes to `4ca56244c47acd5eec416607929aae6b2677fafb0ac9b7bea409dd87b1c22493`. `out/r7a4-attack-results.json` still contains five old refusals. `out/r7a5-receipt.json` still lists the earlier commits and the now-replaced generation-before-verification flow. Preserve these as historical evidence; none is an R7a6 mutation or clean-reproduction receipt. The current seal does not turn them into current evidence.

The existing `reproduce_foundation.py` generates two archives and inventories but reads the existing report to record its hash. It does not independently regenerate the whole report/seal twice. No clean full-package reproduction is claimed by this review. The smallest later full gate needs a passing frozen baseline, current bounded refusals, two fresh complete generations and current sealing evidence, under controller scheduling.

**5. Read-only target and shared acceptance boundary.**

`make -n verify` now prints only:

```sh
timeout 120 python3 validate_foundation.py --repo /Users/angerman/Projects/zw3rk/cabol
```

`verify` has no generation prerequisite. The checker reads its supplied report, inventory, scope and seal; source review finds no write-back to those artifacts. The old Make regeneration defect is therefore repaired. The full validator was deliberately not run because it invokes the complete 124-host reconstruction. No end-to-end runtime read-only or acceptance result is inferred from the dry run. Review Python commands disabled bytecode writes, and the complete candidate file snapshot remained unchanged.

The current report explicitly says `blocked-on-shared-milestones-C-F` and `syntax-only shared records are not lexical or Dune acceptance`. Production adapter loading still requires the authoritative checker and a receipt covering C, D, E and F. The controller Makefile's scope, Dune, mutation, verification, generation, reproduction and sealing targets remain explicit unavailable placeholders with exit 2; the candidate's shared targets also refuse. No accepted C–F certificate is present or claimed. Keep these statements. An honest partial report is useful evidence, but it does not pass the required foundation checkpoint or permit R7b to begin.

**Executed checks and limits.**

The aggregate command was `timeout --kill-after=5s 120 env PYTHONDONTWRITEBYTECODE=1 python3 -B review_controls.py`, from the evidence directory; it exited 0. The additional adapter command was `timeout --kill-after=5s 30 env PYTHONDONTWRITEBYTECODE=1 python3 -B adapter_positive_control.py`; it exited 0. Those exits mean that the observations were captured, not that the candidate passed acceptance.

| Exact inner command or control | Bound | Exit / result |
|---|---:|---|
| `ocamlfind ocamlc -package compiler-libs.common -linkpkg -o build/analyzer analyzer.ml` in scratch | 30 s subprocess | 0; matches candidate binary |
| `ocamlfind ocamlc -package compiler-libs.common -linkpkg -o build/independent_inventory independent_inventory.ml` in scratch | 30 s subprocess | 0; matches candidate binary |
| `ocamlc -c <fixture>` for the 14 named fixtures in `tiny-walkers.json` | 10 s each | All 0 |
| `<scratch>/walkers/build/{analyzer,independent_inventory} <scratch>/fixtures <fixture>` | 10 s each | All 28 exit 0; omissions/discrepancy above |
| `python3 -B r7a6_red_tests.py` | 30 s subprocess | 0; four supplied witnesses pass |
| `python3 -B -m unittest -q test_r7a5_adapter.py test_source_order.py` | 30 s subprocess | 0; 13 tests pass within their seams |
| `make -n verify` | 10 s subprocess | 0; one validator command only |
| `ocamlc -c probe.ml` plus the three adapter binding-group cases | Compiler 10 s; driver 30 s | Source compiles; unqualified group crashes, qualified group loads, invalid group refuses |
| Frozen Git/source/hash/inventory audit and three local Dune examples | Aggregate 120 s | Consistency results and ownership defect above |

No full report verifier, broad generation, mutation suite, clean reproduction, Dune build, corpus, frontend, integration, Lean or Blaster gate ran. They were excluded by the bounded review order. The proven local blockers make broad execution unnecessary for this rejection.

Selected SHA-256 identities:

| File | SHA-256 |
|---|---|
| `Makefile` | `9e23d065411fc1446f6297647b2d382e307eecbc313f180653fb6feb01a70e44` |
| `analyzer.ml` | `e3d24b69550ff2c16cf2e6e77926fd50a651037f8de83348fb782e80dba2f64e` |
| `independent_inventory.ml` | `0e3bfd0c9fb04d469e8e00fdd6d1a02db60aa2359c72a191f51cba1c3947a92f` |
| `shared_adapter.py` | `a3a9a970e620e23dcdeebf62aea5f2ea74481f7b233adbbd70a8328281160809` |
| `validate_foundation.py` | `9331775178bf6e08ad0096ba2fda4af33de1c4d409fedee276dd5ea9c6274beb` |
| `dune_parse.py` | `8f36149395884d13f626be3461bea8568b7e2759767d06b078774d6881e2f207` |
| `scope.json` | `e210f8480b9a4a1c676a3dd3f9403aff2782dd5a830636feb207854550a7dd45` |
| `build/analyzer` | `751a875030f59e374f65e00a63848132fb0e1bf3a300728ba006376aaaa556a9` |
| `build/independent_inventory` | `cf7a881c1b1060f3b0f013c139e1a4cdeef574277ab7187452577d2d5ba6964b` |
| `out/foundation.json` | `4ca56244c47acd5eec416607929aae6b2677fafb0ac9b7bea409dd87b1c22493` |
| `out/inventory.lines` | `967076292a3b084c2fb59fec8fee6c51f1f8ea427ee753357aa200ba47ddda03` |
| `out/independent.lines` | `dd1945175e5f4c025923b87b0f98fcdf4263e7088bfdf2562f04868a4c9e7b23` |
| `out/dune-ownership.json` | `1443865ee4237282fec4abc71206b767b8bfc70155da45deb4b58dab0cd0f16e` |
| `out/hashes-counts-opens.json` | `3e2c0edcca0622ae636a833d54008e57c683f3f99adf8d1489d3e8802509dd1b` |

All 223 candidate files outside `.git` have identical before/after hashes; candidate Git status is clean. The protected migration ledger remains at SHA-256 `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`. Its pre-existing modification and the unrelated Karda review directory were preserved. Only this report belongs in the review commit.

Next correction: fix the adapter's ordinary-group branch with declaration-bearing positive/negative controls; provide complete shared declaration records and independent Dune/context evidence, retaining exact obligations until C–F are accepted; then consume the accepted versioned certificate and obtain fresh immutable CardaLog review. Preserve the now-consistent source/hash evidence and the explicit R7b/R7c boundary. This rejection changes no migration disposition and authorizes no push or deployment.
