verdict: ACCEPT
# Independent third review of the language-family optimization flags
reviewer: gpt-6.1-sol (codex CLI; third round, narrow); author: Claude Sonnet 5.5

## scope

Reviewed exactly `git diff 65263d4dc..HEAD` on `family/cost-optflag`, HEAD
`c761dec116b5b7e19c140c28c80f09406e57c7c4`: 15 files, 449 insertions,
26 deletions, comprising `6aea1c0d3`, `f0fd78da6` and `c761dec11`.
This round checks F4, F5, their regressions, the new forwarding audit and
preservation of default output and the two AdaBasic interface goldens.
Accepted round-2 points are not reopened.

The primary reviewer ran the built-artifact probes and assessed the verdict.
One read-only delegated reviewer inherited the same gpt-6.1-sol session,
without a model override, and performed the bounded search for forwarding
gaps in the four languages' surface/residual modules. No builds, Dune, Lake,
source edits, commits or pushes. This dossier is the only worktree change;
probe drivers and evidence are outside the worktree.

Reproduction variables:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-cost-optflag
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P=$T/codex/optflag-r3-probes
B=$T/bin3
A=$T/optflag/r3
```

Current compilers are `$R/_build/install/default/bin/{cabol,pascard,adabasic,karda,cardalog}`.
All five match the author's `$A` binary copies by SHA-256. All six changed
implementation files match their `_build/default/src` copies.
`$P/reviewed.diff` preserves the reviewed diff; `preserved-summary.json`
records binary paths/hashes and the preservation checks. Interpreter probes
load the existing installed `.cma` files through `ocamlfind query` and
`ocaml`, with the installed stub path. They compile no OCaml client.

## F4

**Closed.** The canonical narrowing route calls
`Residual_sc_surface.try_compile_with`, which forwards the request to
narrowing, record, leg, count and mint compilers. Surface's narrowing and
legacy routes also use that facade. Its Cardano-policy and BasicIR fallbacks
forward explicitly. Both residual leg backend calls forward. Old values
remain absent-request wrappers.

```sh
python3 "$P/narrowing.py"
python3 "$P/api-modules.py"
python3 "$P/api-extra.py"
```

Replayed the unchanged round-2 `narrowing.abas` on legacy `compile`,
`compile --source-map`, `program compile`, and public
`compile --family-diagnostic --source ...`, each at default, O0/O1/O2/O3 and
`--no-optimize`. All **24 current invocations** exit 0, emit fresh UPLC and
have no "was not applied" warning. Four matching base invocations also exit
0. Every route has these full SHA-256 hashes:

| Selection | UPLC SHA-256 |
|---|---|
| Base default, current default, O0, O1, no-optimize | `4fd5608197a408f7a58dd0f2f2aeb9ad1a04e8644839ad3b968589720e8a265a` |
| O2 | `98b04b44ceb62b83af5f598a1c377f514003075c812bc62ea5790990fb771c67` |
| O3 | `29b8dea1c9092caa65e4055464b9d962674d5f4256c9403cee690dc9431979b0` |

The author's O0=O1 and distinct O2/O3 claim is confirmed. Equal O0/O1 text
does not establish forwarding by itself: the installed library artifacts
separately report the requested **effective O0/O1/O2/O3**.

Replayed round-2 `api-modules.py` and `api-seams.ml` unchanged, adapting only
their probe location. Every AdaBasic entry in that probe returns the requested
effective level. Additional direct checks cover canonical compile with and
without an output path, the new facade, Surface narrowing, legacy always
accept and signer sources, BasicIR fallback, residual accept/scalar legs,
and all four new Cardano-policy branches. The author's built six-case
AdaBasic forwarding suite also passes, including legacy facade entries.
Full outcomes from the old values equal their absent-request siblings on
the additional checked seams. Evidence: `narrowing.json`, `api-seams.log`,
`api-extra.log`, `adabasic-test.log` and their command records.

## F5

**Closed.** CardaLog Surface's minting, redeemer and scalar branches now call
the corresponding request-bearing backend siblings. Residual scalar legs
and the accept-all fallback also pass `?requested_optimization`.

The installed-module probes and the built four-case CardaLog forwarding
suite pass. Effective level equals the request at O0/O1/O2/O3 for:

- `Surface.compile_with` on signer and message-plus-signer line sources;
- `Surface.compile_cardano_policy_with` on minting, redeemer, signer,
  signer-plus-validity, signer-plus-validity-plus-paid, and always-accept legs;
- `Residual_sc_surface.compile_legs_with` on signer, combined scalar,
  redeemer and always-accept legs.

For each of these additional seams, the old value equals its sibling without
a request as a complete `compile_outcome`, not merely as text. The combined
additional probe exits 0 with **130 assertions**: 104 requested-level checks
and 26 old/sibling equalities across AdaBasic, CardaLog and the fallback builder.

The accept-all fallback at `src/cardalog/residual_sc_surface.ml:1988` is
checked distinctly. Its builder returns each requested level and preserves
the absent-request outcome. The actual `[Always_accept]` call eagerly
evaluates that `Option.value ~default` argument, but returns the public
compiler's `Some` outcome. That public compiler recognizes the fixed
single always-accept predicate, so this probe does **not** force selection
of a `None` fallback. Static inspection confirms that the fallback call
passes the same request. Evidence: `api-extra.log`, `cardalog-test.log`.

The inherited `MODE RESIDUAL` scanner sample in `api-seams.ml` still produces
no artifact. It is not counted as a successful compile or forwarding check.

## regressions

Ran the existing built tests from scratch directories with
`OUNIT_RUNNER=sequential` and
`CAML_LD_LIBRARY_PATH=$R/_build/install/default/lib/stublibs`:

```sh
"$R/_build/default/test/adabasic/test_request_forwarding.exe"
"$R/_build/default/test/cardalog/test_request_forwarding.exe"
```

Exit 0: **6/6 AdaBasic and 4/4 CardaLog cases pass**. These assertions inspect
the real returned artifact's `effective_optimization`; they discriminate
even when two levels emit equal text.

For AdaBasic CLI discrimination, set both `ADABASIC_OPTFLAG_SRC` and
`ADABASIC_OPTFLAG_PUBLIC_SRC` to
`$R/test/family/locked_fc01/family_vesting_claim.abas`, and run:

```sh
"$R/_build/default/test/adabasic/test_optflag_cli.exe" \
  -only-test 'adabasic optflag cli:8:narrowing entry points'
```

With `ADABASIC_OPTFLAG_CLI=$R/_build/install/default/bin/adabasic`, the
selected case passes, exit 0 (eight unrelated cases skipped). With
`ADABASIC_OPTFLAG_CLI=$T/optflag/r2/bin5/adabasic`, it fails, exit 1, on
the old `-O O0 was not applied: this route compiled at O1` warning.
That old executable's SHA-256 equals the round-2 recorded current binary
(`db7ce826ba75d62122b95044b4f522e4b9e3dfc94f9dfc797fae0378237ebf6a`).

The library regressions also discriminate by source reasoning against
`65263d4dc`: existing AdaBasic Surface/canonical narrowing and residual leg
entries return their defaults instead of O0; CardaLog's minting, redeemer
and scalar entries return O3 instead of O0. The new level assertions would
fail. Literally, the complete new AdaBasic test source cannot compile against
round 2 because `try_compile_with` and `compile_cardano_policy_with` did not
exist there; that API absence is separate from the discriminating assertions
on entries that already existed. Old `.cma` modules are not separately
supplied, so those library failures were not rerun against old modules.

Default-equality cases are preservation checks and need not fail round 2.
CardaLog's always-accept result check alone would not catch loss of the
request on the unused fallback argument; the other F5 cases do catch the
round-2 defect. Exact test argv/statuses and logs are in `regressions.json`
and `adabasic-cli-{new,round2}.log`.

## the audit

Read the full script and its Dune rule. Ran exactly its no-argument action:

```sh
python3 test/backend/audit_request_forwarding.py
```

Exit 0, **406 calls checked, 399 forwards, 0 NO, 7 exceptions**. The reported
447/440 counts are not reproduced by this committed script. Also ran
`--table` to inspect every exception (`audit.log`, `audit-table.txt`).

All seven current exceptions are justified:

- AdaBasic, CardaLog and Karda `Smoke.compile_smoke`: three hand-CPS fixtures
  take config rather than an explicit request. They are not a `_with`
  compile route or a dropped request. Their unchanged pinned types are
  outside this additive forwarding work.
- Backend `compile_recursive_fold_with = compile_sum_with`: a pure function
  alias retains the request parameter; there is no call to forward.
- Three uses of CardaLog's local `compile` closure: that closure shadows the
  old top-level value and calls `Residual_sc_surface.try_compile_with
  ?requested_optimization`. Passing it to the output/config wrappers or
  calling it directly preserves the captured request.

**Useful lint, not a complete forwarding proof.** A recognized `_with`
body calling an old value with a known sibling is flagged. In-memory
substitutions, without changing files, confirm that reverting the canonical
AdaBasic facade call or CardaLog's mint backend call makes the audit exit 1.
However, reverting either AdaBasic BasicIR fallback at
`src/adabasic/surface.ml:2541` / `:2542` to `compile_program`, or reverting
the included narrowing compiler at
`src/adabasic/residual_sc_surface.ml:51` to its old value, still exits 0.
The script does not resolve `open Basic_ir` or the facade's `include`s into
its unqualified sibling index. Thus it misses some instances of F4 even
when the actual callee has a sibling. It also uses bounded text windows to
recognize request arguments and file/callee-wide exception keys, rather
than parsing OCaml binding and argument structure. Current exception uses
are valid; those keys do not prove future uses valid.

These limitations are INFO, not an additional required rewrite: round 2's
systematic audit suggestion was INFO, and the affected runtime regressions
and explicit forwarding checks close F4/F5. In-memory substitutions and
their exit statuses are retained in `audit-in-memory-probes.json`.

The requested bounded search covered the four languages' **19** matching
surface/residual `.ml` modules. No additional real request loss through a
helper without a sibling was found. Karda's artifact-producing private
helpers and local fallback/owned closures forward or capture the request.
AdaBasic's remaining unsuffixed residual builders produce CPS, then their
request-bearing callers pass it to the backend. CardaLog's corresponding
closures forward; PasCard's surface modules perform syntax/resolution.
The now-forwarded AdaBasic count/mint facade calls were also inspected.

## results preserved

```sh
python3 "$P/probe.py" identity
```

Independently compared all **66 manifest sources**, exceeding the requested
20-source sample, using their manifest arguments, parameter sidecars and
public profiles. Removed old outputs before each compilation and hashed
fresh UPLC from the base and current compilers, without optimization flags.

| Language | Sources | Identical emitted UPLC pairs | Unchanged rejections | Differences |
|---|---:|---:|---:|---:|
| CABOL | 9 | 9 | 0 | 0 |
| PasCard | 13 | 13 | 0 | 0 |
| AdaBasic | 14 | 14 | 0 | 0 |
| Karda | 14 | 14 | 0 | 0 |
| CardaLog | 16 | 14 | 2 | 0 |
| Total | 66 | 64 | 2 | 0 |

The two exceptions remain CardaLog FC04/FC06 port rejections: both compilers
exit 1 with no UPLC. They are not byte-identity successes. All five locked
fixtures match; the additional narrowing source matches on all four routes
as recorded under F4. Full SHA-256 values, argv and statuses are in
`identity.json` and `narrowing.json`. All 66 current source files also equal
their harness snapshot source bytes.

The two re-pinned AdaBasic inferred-interface goldens gain **5** lines
(`residual_sc_surface.ocamlc-i.txt`) and **4** lines (`surface.ocamlc-i.txt`),
with **zero deletions**. Every old line remains in order. The only additions
declare `try_compile_with` and `compile_cardano_policy_with`, respectively.
No old declaration is weakened or removed.

## findings

None requiring revision. F4 and F5 are closed. The audit count correction
and its incomplete import/argument analysis are INFO as described above.
No remaining required changes.

## what you did not check

- No rebuild, Dune/Lake action, full campaign gate, new cost/fee sweep,
  evaluator semantic matrix, deployment or live-chain qualification.
- No reopening of accepted round-2 backend, public-API design, source-map,
  purpose-semantics, fee or runner observations.
- No execution of every exported value or source/lowering combination.
  The bounded helper search and interface-golden checks are static.
- No old-module library regression run or forced selection of CardaLog's
  `None` accept-all fallback. The actual current branch, direct fallback
  builder and request argument were checked as distinguished above.
- The forwarding audit is lexical and incomplete; its passing count is not
  a claim that all possible compile paths are covered.
