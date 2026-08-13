# Karda whole-language audit

Audited HEAD `5f40788edb7e6ed84c21f1c2f4b8d67dd7d4ad18`.

Verdict: Karda is a well-tested exact FC01/FC03/FC05 specialization with useful legacy residual APIs. It is not the keyed-array relational language described in the dossier. It also has one shared security blocker, two high-impact correctness defects, and several public API/tooling defects.

The current programme is honest that generic K/q/SQL is a non-goal. Therefore, the narrow implementation can be accepted as “Gate 5 exact specialization,” but not as the complete Karda language.

## Findings

### Critical — canonical Karda validators ignore `ScriptInfo`

The shared decoder validates the outer `ScriptContext` and `TxInfo`, extracts `txinfo` and `redeemer`, but deliberately does not decode the third `script_info` field:

- [residual_sc_fragment.ml:1063](/Users/angerman/Projects/zw3rk/cabol/src/backend/residual_sc_fragment.ml:1063)
- [residual_sc_fragment.ml:1067](/Users/angerman/Projects/zw3rk/cabol/src/backend/residual_sc_fragment.ml:1067)

The live completion ledger confirms that tag `0` succeeds where canonical Spending requires tag `1`, and that two attempted fixes were rejected:

- [FULL-COMPLETION-STATUS.md:39](/Users/angerman/Projects/zw3rk/cabol/lode/FULL-COMPLETION-STATUS.md:39)
- Policy correction is approved at [FULL-COMPLETION-STATUS.md:119](/Users/angerman/Projects/zw3rk/cabol/lode/FULL-COMPLETION-STATUS.md:119).

Impact: the FC01/FC03/FC05 live paths do not enforce purpose integrity. This is a release blocker for deployment claims, even though the current artifacts are described as teaching fixtures.

Recommended repair: implement the approved fail-closed canonical Spending tag/arity check in the shared decoder. Keep the existing size ceilings, unique private binders, malformed-tag/arity matrix, and four-frontend regression gates.

### High — stdout compilation emits invalid UPLC

When no `-o` is supplied, `write_uplc` writes the program to stdout, then the CLI writes `stamp=... ok` to the same stream:

- [karda_main.ml:83](/Users/angerman/Projects/zw3rk/cabol/src/karda/karda_main.ml:83)
- [karda_main.ml:233](/Users/angerman/Projects/zw3rk/cabol/src/karda/karda_main.ml:233)

Reproduction:

```text
dune exec -- karda compile examples/karda/table_threshold.karda \
  > /tmp/karda-audit-stdout.uplc
pluc /tmp/karda-audit-stdout.uplc
```

Result:

```text
stamp=[HOST-FOLD] ok
Parse error: Expected EOF but found NAME
exit=1
```

Impact: the documented stdout compiler mode cannot be piped or redirected into a usable artifact.

Recommended repair: send status and diagnostics to stderr whenever UPLC goes to stdout. Add a test that redirects stdout and parses the exact result with PluC.

### High — accepted forward references fail in the public reference evaluator

The checker recursively resolves acyclic dependencies and retains statements in source order:

- [typed.ml:505](/Users/angerman/Projects/zw3rk/cabol/src/karda/typed.ml:505)
- [typed.ml:537](/Users/angerman/Projects/zw3rk/cabol/src/karda/typed.ml:537)
- [typed.ml:620](/Users/angerman/Projects/zw3rk/cabol/src/karda/typed.ml:620)

Semantic specialization explicitly accepts reordered/forward-referenced flagship source. Tests assert this at [test_k1b_semantic_specialization.ml:141](/Users/angerman/Projects/zw3rk/cabol/test/karda/test_k1b_semantic_specialization.ml:141).

The reference evaluator instead executes source order and resolves names only from bindings already added:

- [reference.ml:469](/Users/angerman/Projects/zw3rk/cabol/src/karda/reference.ml:469)
- [reference.ml:946](/Users/angerman/Projects/zw3rk/cabol/src/karda/reference.ml:946)

In-memory reproduction:

```karda
b: a >= 1
a: 1
require["ok"] b
```

`Typed.check_program` succeeds. `Reference.eval_checked_program` returns:

```text
KARD-E2101 line 1, column 4-line 1, column 5:
missing runtime binding `a`
```

The specialized compiler avoids this by lowering semantic roles in canonical dependency order, so this is an oracle/API disagreement rather than a proven on-chain miscompile. It still undermines differential testing.

Recommended repair: retain public/source order for artifacts, but evaluate an explicit topological order or recursively evaluate memoized checked bindings. Add ordinary and flagship forward-reference differential tests.

### Medium — public cost API permits shell injection

The public API accepts arbitrary `?apply:string`:

- [array_core.mli:978](/Users/angerman/Projects/zw3rk/cabol/src/karda/array_core.mli:978)

The implementation interpolates it inside single quotes and executes the result with `Sys.command`:

- [array_core.ml:3137](/Users/angerman/Projects/zw3rk/cabol/src/karda/array_core.ml:3137)
- [array_core.ml:3144](/Users/angerman/Projects/zw3rk/cabol/src/karda/array_core.ml:3144)
- [array_core.ml:3149](/Users/angerman/Projects/zw3rk/cabol/src/karda/array_core.ml:3149)

A quote in `apply` escapes the quoted argument. The current CLI passes a fixed constant, so the CLI path is not directly exploitable. External package users are exposed.

Recommended repair: use `Unix.create_process` with an argument vector, bounded wait, and cleanup. The newer tooling code already contains a safer process-management pattern.

### Medium — `table_of_string` silently deletes malformed rows

`row_of_string` reports malformed cells as `None`, while `table_of_string` uses `List.filter_map` and silently drops them:

- [array_core.ml:3061](/Users/angerman/Projects/zw3rk/cabol/src/karda/array_core.ml:3061)
- [array_core.ml:3072](/Users/angerman/Projects/zw3rk/cabol/src/karda/array_core.ml:3072)

Reproduction:

```ocaml
Array_core.table_of_string "alice:10; broken; bob:20"
```

Result:

```text
alice:10; bob:20
```

This conflicts with the freeze claim that malformed cells are rejected at [AUDIT-FREEZE.md:174](/Users/angerman/Projects/zw3rk/cabol/test/karda/AUDIT-FREEZE.md:174).

Impact: malformed obligations can disappear silently from a public host-side table API.

Recommended repair: add `table_of_string_result : string -> (t, error) result`. Preserve the old function only if compatibility requires it, and mark its lossy behavior explicitly.

### Medium — CLI I/O failures escape as exceptions

`read_file` calls `open_in` without converting `Sys_error` to a user diagnostic:

- [karda_main.ml:58](/Users/angerman/Projects/zw3rk/cabol/src/karda/karda_main.ml:58)

Reproduction:

```text
dune exec -- karda compile /tmp/definitely-no-such-karda-audit-file.karda
```

Result:

```text
Fatal error: exception Sys_error(... No such file or directory)
exit=2
```

Output creation and rename failures can escape similarly.

Recommended repair: catch I/O exceptions at the command boundary, report the operation and path, exit 1, and preserve existing output files.

### Medium — legacy residual artifact is publicly mislabeled

The legacy `TABLE` surface compiles a real residual fold, but the CLI prints `[HOST-FOLD]`. The project documentation already admits the stamp is false:

- [examples/karda/README.md:107](/Users/angerman/Projects/zw3rk/cabol/examples/karda/README.md:107)
- [examples/karda/README.md:109](/Users/angerman/Projects/zw3rk/cabol/examples/karda/README.md:109)

Every ordinary example gate reproduced `stamp=[HOST-FOLD] ok`.

The legacy route also lacks the source-map quality of the canonical routes. This conflicts with the dossier’s audit-artifact objective, although D-K makes public behavior approval-gated.

Recommended repair: prepare an additive/versioned metadata correction with old/new receipts. Do not silently change the default output under the current D-K compatibility decision.

### Low — release identity and status documentation are stale

Current public identity still says prototype version `0.0.0`:

- [smoke.ml:8](/Users/angerman/Projects/zw3rk/cabol/src/karda/smoke.ml:8)
- [dune:1](/Users/angerman/Projects/zw3rk/cabol/src/karda/dune:1)
- [AUDIT-FREEZE.md:16](/Users/angerman/Projects/zw3rk/cabol/test/karda/AUDIT-FREEZE.md:16)

The root Makefile still labels Karda “prototype smoke”:

- [Makefile:170](/Users/angerman/Projects/zw3rk/cabol/Makefile:170)

`LANGUAGE-READINESS.md` contains older artifact metrics and a 403-test snapshot:

- [LANGUAGE-READINESS.md:34](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/LANGUAGE-READINESS.md:34)
- [LANGUAGE-READINESS.md:43](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/LANGUAGE-READINESS.md:43)

The live authority gives the corrected FC05 tuple and active K1/K2 residuals:

- [FULL-COMPLETION-STATUS.md:35](/Users/angerman/Projects/zw3rk/cabol/lode/FULL-COMPLETION-STATUS.md:35)
- [FULL-COMPLETION-STATUS.md:36](/Users/angerman/Projects/zw3rk/cabol/lode/FULL-COMPLETION-STATUS.md:36)

This is documentation drift, not a compiler defect.

## Intended language versus implementation

The dossier defines Karda as a statically typed keyed-array relational language where transactions are tables, Values are keyed vectors, and validators are equations:

- [10-KARDA-LANGUAGE-PLAN.md:3](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/dossier/10-KARDA-LANGUAGE-PLAN.md:3)
- [10-KARDA-LANGUAGE-PLAN.md:67](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/dossier/10-KARDA-LANGUAGE-PLAN.md:67)

The planned model includes:

- named axes, higher-rank arrays, keyed tables, `Option`, explicit missing policies;
- map/reduce/scan/filter/group/join/lookup/alignment;
- Array Core nodes retaining cardinality, totality, cost, fusion, and materialization evidence;
- C05 batch payout as the normative showcase.

See:

- [10-KARDA-LANGUAGE-PLAN.md:117](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/dossier/10-KARDA-LANGUAGE-PLAN.md:117)
- [10-KARDA-LANGUAGE-PLAN.md:247](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/dossier/10-KARDA-LANGUAGE-PLAN.md:247)
- [10-KARDA-LANGUAGE-PLAN.md:687](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/dossier/10-KARDA-LANGUAGE-PLAN.md:687)
- [11-CROSS-LANGUAGE-EXAMPLE-CONTRACTS.md:487](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/dossier/11-CROSS-LANGUAGE-EXAMPLE-CONTRACTS.md:487)

Current implementation has three separate identities:

1. A legacy `TABLE`/`ROW`/threshold surface with one named-column sum.
2. An additive expression parser and type layer used by exact FC01/FC03/FC05 semantic specialization.
3. A large host/package `Array_core` library of prepared residual builders.

The syntax can represent generic each, scan, alignment, and lookup, but the type layer rejects each/scan/alignment:

- [typed.ml:288](/Users/angerman/Projects/zw3rk/cabol/src/karda/typed.ml:288)

Lookup can be checked and interpreted, but canonical Array IR lowering rejects it:

- [array_ir.ml:101](/Users/angerman/Projects/zw3rk/cabol/src/karda/array_ir.ml:101)

The audit plan hard-codes fusion as `Not_applied` and keyed lookup as not applicable:

- [audit_plan.mli:7](/Users/angerman/Projects/zw3rk/cabol/src/karda/audit_plan.mli:7)

The compatibility layer is intentionally metadata-only:

- [compatibility.mli:1](/Users/angerman/Projects/zw3rk/cabol/src/karda/compatibility.mli:1)

No top-level example implements the dossier’s C05 batch payout. The ten examples are table threshold, schema sum, and vault/vector fixtures.

This scope is disclosed in [karda.mli:15](/Users/angerman/Projects/zw3rk/cabol/src/karda/karda.mli:15) and [examples/karda/README.md:117](/Users/angerman/Projects/zw3rk/cabol/examples/karda/README.md:117). The live programme explicitly declares generic K/q/SQL a non-goal at [FULL-COMPLETION-STATUS.md:52](/Users/angerman/Projects/zw3rk/cabol/lode/FULL-COMPLETION-STATUS.md:52).

Therefore:

- “Gate 5 exact specialization” is supported.
- “Complete Karda keyed-array relational language” is not supported.
- If the dossier remains the product goal, KARD-0 through KARD-5 remain largely partial.
- If exact specialization is the final product, the dossier and package naming should be narrowed to remove ambiguity.

## Strengths

- Clear shared kernel/backend reuse; no duplicate UPLC backend.
- Located syntax, deterministic serializer, stable error codes, and good malformed-input coverage.
- Strong typed distinctions for `Value`, `Lovelace`, `PosixTime`, credentials, axes, and dynamic bounds.
- Canonical semantic dispatch is no longer positional. It recognizes renamed and reordered dependency graphs.
- FC01/FC03/FC05 artifacts retain real maps, bounds, residual metadata, deterministic fingerprints, and live accepting costs.
- Compilation-local naming removed earlier global-state risk.
- Compatibility metadata is immutable, deterministic, and candid about being metadata-only.
- Public docs are unusually honest about fixture specialization, host preparation, absent SQL/table algebra, and unavailable Flat validation.
- D-K correctly prevents accidental breaking changes to ten examples and direct package consumers.

## Test assessment

`test/karda/dune` registers 19 test executables:

- [test/karda/dune:4](/Users/angerman/Projects/zw3rk/cabol/test/karda/dune:4)

Current bounded results:

```text
timeout 240 make test-karda
PASS, 433 aggregate OUnit cases
```

This includes the 242-case legacy/core suite plus 18 focused suites. It exercised PluC 0.2.0 and reported current live FC01/FC03/FC05 costs.

```text
timeout 180 make test-karda-examples
PASS, 10/10 examples
```

Coverage is strong for:

- flagship classification, near misses, renamed/reordered source;
- reference/IR/residual agreement on canonical ordered plans;
- malformed Data, bounds, duplicate semantics, action dispatch;
- source maps, fingerprints, deterministic and parallel compilation;
- CLI option compatibility and no-write sentinels;
- legacy residual builders, scan/group/join seeds, and PluC measurements.

Material missing tests:

- checked forward reference evaluated through `Reference`;
- stdout compile artifact parsed as UPLC;
- missing/unreadable input and unwritable output diagnostics;
- mixed valid/malformed `table_of_string` input;
- shell metacharacters in public `pluc_cost_of_uplc ~apply`;
- live canonical CLI `eval` and `cost`;
- normative C05 batch payout;
- compiled lookup/alignment/group/join and fused/unfused differential;
- full ScriptInfo purpose/tag/arity matrix on accepted Karda artifacts.

The tests currently lock some debt in place, including `language_version = "0.0.0"` and ordered reference-evaluator programs.

## Prioritized remediation

1. Close shared S-02 ScriptInfo validation before deployment claims.
2. Fix stdout contamination and add an exact PluC parse test.
3. Make the reference evaluator agree with accepted forward-reference semantics.
4. Replace the shell-based public PluC helper with argv-based bounded execution.
5. Add fail-closed table parsing and robust CLI I/O diagnostics.
6. Complete K2: retained-artifact live-context CLI eval/cost, bounded input parsing, and an accepted FC05 optimization or measured no-win result.
7. Decide Karda’s product identity:

   - Keep exact specialization and rewrite the dossier/product claims to that narrower scope; or
   - Resume the keyed-array language with compiled lookup/alignment, real Array Core group/join/fusion, C05 batch payout, audit-normal expansion, and cost scaling.

8. Refresh version, Makefile labels, readiness counts, metrics, and example documentation after the identity decision.

No Karda product files were changed. The only filesystem change was the separately requested preservation of the preceding AdaBasic review.
