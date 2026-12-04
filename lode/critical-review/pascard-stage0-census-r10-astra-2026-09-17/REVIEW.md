**REJECT — advance PasCard Stage-0 R10 to regeneration, full validation and refreeze.**

Reviewed exact implementation commit
`12878d071a01287dc62d193174a03511158fc314`, with characterization commits
`f4079e2` and `60f6833`, in `/tmp/pascard-baseline-r4-work`. The review used
the R8 and R9 reports, including the R9 corrective work order at
`lode/critical-review/pascard-stage0-census-r9-astra-2026-09-17/REVIEW.md`.
This was a bounded, local, read-only correctness review on 2026-09-17.
No network, implementation edits, full suite or full validation gate was used.

R10's focused changes are real. The v1 wrapper body check now has meaningful
red-to-green evidence. The exact original unparenthesized string expression
now produces the right bytes, and unbound module names no longer obtain
ownership from a fixed global list. Ordinary adjacent data-consistency
controls still fail: parentheses change evaluated bytes, commented or
other-directory Dune declarations affect ownership, and `module P = P`
loses a valid prior alias. The equivalent v2 body/result consistency check
also remains open. These defects block advancing this candidate.

**Artifact and scope**

| Item | Verified value |
| --- | --- |
| Source pin | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Fresh candidate | `/tmp/pascard-r10-generated.json` |
| Fresh candidate SHA-256 | `2e3905ff231d0545ae2ae86ca97134907ed8857c92938c574fd8e4e650c3cc58` |
| Rows / finite products / routes / refusals | 235 / 19 / 464 / 6 |
| Candidate schema | `pascard.stage0.r8.provenance.v1` |
| Tracked R8 candidate SHA-256 | `952ff6fbc0de33469bb91d4deb0026459a4a9129021273ff5d17ca3da46ff305` |
| `src/check.py` SHA-256 | `e06dd71c071ee8f7d1029967775ad6b04bea378d55f477a4eba9da13345584d0` |
| `src/census.py` SHA-256 | `7a793a7399848c101b4b42c3c56c9fff6cd3a5c8d93c140e0bb8e96ea6e83098` |
| `src/source_replay.py` SHA-256 | `7b7edfdff1705f16e01331b677be53107f74808eb3bf69ed5e75e06d91434202` |
| `src/checker_eval.py` SHA-256 | `1f1164a69228270dcb30b7ac90ffd3c8e0520d874ff524aed1c34c5ee40d506d` |
| Protected ledger SHA-256 | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

The two characterization commits change only
`tests/test_r9_corrections.py`. The implementation commit changes only the
four Python files listed above. I inspected the complete cumulative diff.
The worktree was clean. The tracked R8 candidate and receipt are stale by
design and provide no R10 acceptance evidence.

The worker's final `/tmp/pascard-r10-check2.log` reports acceptance of the
fresh candidate. The earlier `check.log` records the v1 body diagnostic
before the final literal-handling correction. I read both; I did not count
the earlier failure as the final baseline. I did not independently rerun an
unchanged full baseline. The two bounded checker runs below use consistent
edits of the hash-verified fresh candidate.

**Verified focused corrections**

The corrected v1 characterization generates a fresh candidate, changes the
wrapper body, recomputes result bytes/hash/length and the result occurrence,
and updates the graph product node. The retained
`/tmp/pascard-r10-red.log` shows that this test failed against the old checker
because that checker returned zero. It took 71.111s. The retained green
record shows it passing in 76.636s. The combined focused green record shows
three tests passing in 56.530s. These are meaningful improvements over R9's
test which left an inconsistent graph node.

An independent v1 check changed terminal `accept` to `reject`, keeping all
dependent result and graph records consistent. R10 refused it with exactly:

```text
ox-e11:wrap:v1: body is not bound to pinned wrapper invocation
returncode=1; elapsed=31.519823249895126s; timeout=60s
```

The independently changed candidate SHA-256 is
`28dc611f4ac8bfc199e72e4c4985f123519886b23776656180db608d59d9ed0e`.
The new checker reads the first located `wrap_v1` invocation argument in the
pinned E11 host. That supplies a real source-byte comparison for this narrow
case. It is not yet a general declaration/formal/actual/consumer proof.
The test still asserts only a nonzero exit; it should require this intended
diagnostic and retain an unchanged same-input positive.

The exact original expression also now gives the required result in both
evaluators:

```ocaml
let x = String.concat "|" ["program X;"; "begin" ^ " accept"; "end."]
```

```text
program X;|begin accept|end.
```

The structural red log records failures for this expression and unbound
`Pascard`/`P` roots before the correction. The fixed list of external roots
was removed. Without Dune dependency evidence, the independent source
fixture's `Cabol_pascard.Pascard.compile_source` remains unresolved. An
own-directory `(libraries cabol.pascard)` declaration enables the expected
qualified reference. Preserve these positive and negative controls.

**Remaining blockers**

1. **P1 — Equivalent parenthesized source yields different bytes.**

   The independently checked adjacent expression is:

   ```ocaml
   let x = String.concat "|" ["program X;"; ("begin" ^ " accept"); "end."]
   ```

   Both evaluators return `program X;|begin| accept|end.`. The required
   result is `program X;|begin accept|end.`, identical to the unparenthesized
   case. Neither evaluator reports an unsupported expression.

   R10's new operator dispatch recognizes only a top-level `^` within its
   text scan. Parentheses prevent that dispatch and restore the old
   literal-flattening path. The two new scanning helpers differ in code,
   but both evaluator entry points retain the same old body/name/header
   recipes. They do not evaluate the compiler-libs expression tree.
   Independent module files and different helper names do not establish
   independent source semantics when both retain the same incorrect result.

   This is within the same required string-construction operation, not a
   deferred unrelated language feature. Evaluate grouping correctly, or
   preserve a located unsupported obligation rather than emit wrong bytes.

2. **P1 — Dune dependency collection ignores comments and host scope.**

   `ocaml_facts` scans every pinned `dune` file with a regular expression for
   `libraries` and `re_export`, converts dependency spellings to root names,
   and passes one global set to every host. It does not establish which
   stanza owns the host or whether matched text is a comment.

   The same host expression was tested in four tiny pinned repositories:

   ```ocaml
   let value = Cabol_pascard.Pascard.compile_source "program X;"
   ```

   | Dune context | Observed resolution |
   | --- | --- |
   | No Dune file | `unresolved` — correct |
   | Root `dune` contains only `;; (libraries cabol.pascard)` | `qualified-module-reference` — incorrect |
   | Only `other/dune` declares an executable depending on `cabol.pascard`; reviewed `host.ml` is outside that directory | `qualified-module-reference` — incorrect |
   | Host's own `dune` declares its executable and dependency | `qualified-module-reference` — positive retained |

   A comment cannot establish module ownership. A dependency of an unrelated
   executable cannot establish ownership for this host. These failures
   concern the newly introduced ownership mechanism. Parse the applicable
   Dune structure and tie its evidence to the host, declaration and resolved
   compilation unit. Do not infer the wrapper module only by converting a
   public library name's punctuation and capitalization.

3. **P1 — Same-name aliasing loses a valid build-owned identity.**

   With the positive own-directory Dune dependency above, this source gives
   inconsistent resolution before and after a normal OCaml alias:

   ```ocaml
   module P = Cabol_pascard.Pascard
   let before = P.compile_source "before"
   module P = P
   let after = P.compile_source "after"
   ```

   The first call resolves to
   `Cabol_pascard.Pascard.compile_source`, `scoped-module-alias`; the second
   remains `P.compile_source`, `unresolved`. Both must refer to the original
   module identity. R10 passes `dune_roots` to call resolution but omits it
   when pre-resolving alias targets at their declaration positions. That
   leaves the same-name alias without the earlier resolved target. Preserve
   both the declaration-time lexical scope and the same build context.

4. **P1 — The other retained E11 wrapper still accepts an inconsistent source
   value when all candidate records agree.**

   Starting from the fresh R10 candidate, the independent check changed only
   the v2 body from `begin\nrequire-eq 1 1\naccept\n` to
   `begin\nrequire-eq 1 1\nreject\n` and updated every dependent result and
   graph field. Pinned source and AST facts were unchanged. The result was:

   ```text
   independent PasCard census check: PASS (235 rows, 80 sources, 143 OCaml hosts)
   returncode=0; elapsed=38.22753462474793s; timeout=60s
   ```

   The changed candidate SHA-256 is
   `70e048104e8dbfa29258339f6d153423b74bc376091bd6c3193a9f33ddfbf40f`.
   The new source comparison applies only to the named v1 product and first
   `wrap_v1` invocation. Other products still use candidate-supplied values
   and candidate products as expected graph records. This remains a blocker
   for advancing the nineteen-product candidate. The v1 correction may be
   retained as a narrow repair, but it does not close source consistency for
   the retained wrapper family or establish independent evaluation.

**Exact local evidence**

The independent checks were launched with:

```sh
cd /tmp/pascard-baseline-r4-work
python3 -u /tmp/pascard-r10-independent-review/probe.py > /tmp/pascard-r10-independent-review/probe.log 2>&1
```

The script creates four tiny Git-pinned Dune fixtures and checks both string
expressions. It then performs the v1 and v2 consistent-record checks
sequentially. Each checker invocation uses `subprocess.run(timeout=60)`;
fixture Git commands use ten-second timeouts. The checker commands are:

```sh
python3 src/check.py --repo /Users/angerman/Projects/zw3rk/cabol \
  --pin e6827f7ef3aca40b685f08f7de10c36af280540e \
  --candidate /tmp/pascard-r10-independent-review/coherent-e11-v1.json
python3 src/check.py --repo /Users/angerman/Projects/zw3rk/cabol \
  --pin e6827f7ef3aca40b685f08f7de10c36af280540e \
  --candidate /tmp/pascard-r10-independent-review/coherent-e11-v2.json
```

The probe source SHA-256 is
`f8014ba61776d9cd3048fb53ced8798e88dcd3c72c55a4647c3b4e1adc4fc0fa`;
the completed log SHA-256 is
`734a5c62e193e6aef6b9a78e317e14d224812054138d8b6dd53c1c8215c0abe2`.
Per-check output is retained as `check-v1.log` and `check-v2.log` beside it.

The same-name alias check used a separate small Python command: create a
temporary repository containing exactly the own-directory Dune declaration
and four-line OCaml source shown in finding 3; run `git init`, `git add`,
and `git commit` with ten-second subprocess timeouts; call
`census.ocaml_facts(repo, 'HEAD', ['host.ml'])`; print each call's `callee`
and `resolution`. Its exact output is:

```text
[('Cabol_pascard.Pascard.compile_source', 'scoped-module-alias'), ('P.compile_source', 'unresolved')]
```

That output is retained in `same-name-alias.log`, SHA-256
`96c887d4a2012a39187914282321fc97bf4aed6d1ef8a46c86dd5f20ef1a6969`.
No additional probes were started after the instruction to finalize.

**Smallest next work and residual gates**

Add paired controls for the parenthesized expression, commented and
unrelated-directory Dune contexts, same-name build-owned alias, and both E11
wrappers. Preserve the corrected v1 diagnostic and unchanged source
positives. Require the intended diagnostic rather than any nonzero exit.

Implement source-structural expression evaluation, including grouping, and
derive wrapper inputs through located declaration/invocation/consumer
identities. Replace the global Dune regex scan with applicable build-scope
evidence, and carry that evidence into declaration-time alias resolution.
Do not add further product/name/first-call recipes to close individual tests.

After these bounded controls pass, regenerate a scratch candidate and rerun
its inventory and baseline checks. Then schedule complete consistent-record
mutation matrices, enforced permitted-input checks, determinism and the full
scratch suite. Freeze the new candidate, receipt and exact command logs
together only after those gates and a fresh independent review.

Keep the remaining Stage-0 obligations open: other finite builders and
formatter products, actual/formal and callback resolution, unresolved call
contexts, assertion contracts, purpose/ABI/runtime/publication evidence,
generated/effective hosts, installed clients, Dune/interface ownership,
enforced input boundaries, reproducible full freeze and consumer dispositions.
This report establishes no migration-ledger or language-runtime acceptance.

Only this report is authorized for a controller commit. The protected ledger
remains at SHA-256
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
