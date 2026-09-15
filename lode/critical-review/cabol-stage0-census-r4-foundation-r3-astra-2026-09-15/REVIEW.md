**REJECT — CABOL R4 denominator/compiler-libs foundation.** The inventory is correct, but the required independent checking and scope corrections remain incomplete.

1. **P1 — The denominator checker still accepts false evidence.** [denominator_check.py:4](/tmp/cabol-baseline-r4-work/denominator_check.py:4) does not reconstruct the source inventory from Git. Its only Git operation fetches the accepted checker.

   Of **38 independent mutations, 23 were accepted**, including:

   - An invented Git path with a recomputed digest.
   - A coherent archive-path replacement in both indexes.
   - Deleted or invented archive paths.
   - An invented obligation with consistent-looking row, host and evidence identities.
   - One deleted obligation replaced by another row while preserving 526 unique IDs.
   - Invented host, evidence and occurrence identities.
   - Missing `owner`, `work_package`, `question`, `required_evidence` or `evidence_source`.
   - False reported counts and supplied owned/shared digests.

   Representative mutations also passed `test_denominators.py`. The coherent invented obligation passed **`make check CANDIDATE=…` with exit 0**.

   The new checks correctly reject empty obligation lists, duplicate obligation IDs and false split counts. They do not establish one-to-one coverage or valid evidence references. An explicitly wrong environment `PIN` is also silently ignored by this checker.

2. **P1 — The resolver still gives incorrect scope results and silently skips unsupported syntax.** [scope_driver.ml:13](/tmp/cabol-baseline-r4-work/scope_driver.ml:13) retains local bindings beyond their scope. Line 16 shares bindings between function cases and omits guards and outer parameters. Line 22 omits top-level binding introduction and `Pstr_eval`.

   Independent compilation against OCaml 5.3.0 reproduced every prior case:

   | Source | Resolver | OCaml typing |
   |---|---|---|
   | `let result = let x = x in x` | Rejects | Rejects |
   | `let result = let f x = x in f 1` | Accepts | Accepts |
   | `let result = (let y = 1 in y), y` | **Accepts** | Rejects |
   | `let x = 1` followed by `let result = x` | **Rejects** | Accepts |
   | `missing;;` | **Accepts** | Rejects |
   | `let f = function x -> x \| _ -> x` | **Accepts** | Rejects |
   | `let f x = function y -> x` | **Rejects** | Accepts |

   There were **23 disagreements across 32 probes**. Additional failures cover guards, optional defaults, local-module bodies, tuple and tuple-alias binders, top-level recursion and bindings escaping across declarations. Expressions such as `Some missing`, `if missing then 1 else 0` and an unknown extension return success rather than an unsupported-analysis blocker.

   The permanent analyzer fixtures still print `PASS`. They retain the misleading “nested escape” case without an escaping use and a parameter example parsed as ignored `Pstr_eval`.

3. **P2 — Exact binding evidence remains absent.** [scope_driver.ml:9](/tmp/cabol-baseline-r4-work/scope_driver.ml:9) still stores names mapped to `()`. Successful resolutions emit nothing. Unresolved identifiers report only a name and start offset. There are no declaration links, complete spans, host identities or structural addresses. The shadowing fixture cannot prove which `x` declaration supplies its final use.

4. **P2 — Default tool paths still cross the frozen-package boundary.** [Makefile:6](/tmp/cabol-baseline-r4-work/Makefile:6), [test_denominators.py:3](/tmp/cabol-baseline-r4-work/test_denominators.py:3) and [inventory.py:5](/tmp/cabol-baseline-r4-work/inventory.py:5) default to mutable `/tmp/cabol-baseline-r4-work/inventory.json`. A relocated snapshot therefore reads or overwrites the original work directory unless callers override those paths.

   Two earlier defects are repaired: `make check` now passes its candidate, and `test_denominators.py` dispatches its sibling checker. Explicit `REPO` and `PIN` are also now honored by `verify.py`.

5. **P2 — The reported empty-variable Make failure is a real package defect.** [Makefile:8](/tmp/cabol-baseline-r4-work/Makefile:8) forces:

   ```text
   REPO= PIN= python3 verify.py
   ```

   This occurs even when `REPO` and `PIN` are **absent** from the inherited environment. In an isolated copy, inventory and denominator checks completed, then `foundation-test` failed with exit **2** because Git received an empty revision. With explicitly empty inherited variables, it failed earlier during inventory. The driver needs consistent explicit parameters or validated defaults; the current failure is not evidence of a source-tree problem.

Independent verification confirmed:

- **4,896** tracked paths; **3,096** outside `lode`.
- **512** CABOL sources, **14** copybooks and **984** OCaml files.
- Exact **740 owned**, **714 shared**, **1,454 union** and **102 archive** path sets.
- All four path-list digests match the prior independent reconstruction.
- The unmutated inventory contains 526 distinct source/copybook obligation rows with matching host and evidence paths.
- The accepted checker blob matches SHA-256 `5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d`.

Commands and outcomes:

```text
python3 -B SCRATCH/review_inventory.py
```

Exit **0**; reconstructed pinned Git membership and ran the 38 mutations. Individual checker calls had 30-second limits.

```text
ocamlfind ocamlc -package compiler-libs.common -linkpkg scope_driver.ml -o scope
scope FIXTURE.ml
ocamlc -stop-after typing FIXTURE.ml
```

Compiler build: **exit 0**, 20-second limit. Each resolver/type-check probe: 5-second limit.

```text
REPO=/Users/angerman/Projects/zw3rk/cabol \
PIN=e6827f7ef3aca40b685f08f7de10c36af280540e \
python3 -B SCRATCH/verify.py
```

**Exit 0 in 23.34 seconds**, under a 120-second process-group limit: all **984/984** OCaml files parsed with compiler **5.3.0**.

Each incomplete Make target—`replay-builders`, `replay-copy`, `mutations`, `dry-integration`, `determinism`, `no-oracle`, `generate` and `freeze`—returned **2**.

The requested manifest hash remains:

```text
d7a9752bb05be8cb479773a5b01c3cd5043acf34c87eac6bacb2afcc0aa2199c
```

All nine listed files matched before and after review. Detailed probes and raw results are retained in [the independent review directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-r4-r3-review-2et9pfi4).

No repository or snapshot files were changed. No protected ledger/preflight was read, candidate published, or heavyweight build run. This review covers the bounded foundation; full R4 semantic provenance and Stage 0 acceptance remain unqualified.
