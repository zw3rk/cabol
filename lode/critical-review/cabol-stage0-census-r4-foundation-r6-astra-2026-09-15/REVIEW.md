**REJECT — CABOL R4 foundation snapshot R6.** The R5 corrections pass, but valid OCaml can still produce false source provenance that the bundled oracle accepts.

1. **P1 — Logical filenames can bypass physical-source provenance checks.** [scope_driver.ml:72](/tmp/cabol-baseline-r4-foundation-r6-astra-hard-fix/scope_driver.ml:72) decides whether a declaration belongs to the input source by comparing `Location.pos_fname` with the physical input path. OCaml line directives change `pos_fname`.

   This valid source returns resolver **0** and compiler **0**:

   ```ocaml
   # 100 "invented.ml"
   type a = A of int
   type b = {v:int}
   module M = struct let x=1 end
   let value=(A 1:a)
   let result:b = {v=M.x}
   ```

   The resolver reports these local declarations as external:

   | Namespace | Use | Reported origin | Declaration host | Declaration span |
   |---|---|---|---|---|
   | Type | `a`, `b` | `compiler-environment` | `invented.ml` | `null` |
   | Constructor | `A` | `compiler-environment` | `invented.ml` | `null` |
   | Label | `v` | `compiler-environment` | `invented.ml` | `null` |
   | Module | `M` | `compiler-environment` | `invented.ml` | `null` |
   | Value | `M.x` | `compiler-environment` | `invented.ml` | `null` |

   Their compiler-selected UIDs are retained, but their physical source declarations and structural addresses are lost.

   **The oracle does not detect this.** [typed_oracle.ml:20](/tmp/cabol-baseline-r4-foundation-r6-astra-hard-fix/typed_oracle.ml:20) emits the same logical filename. [analyzer.py:83](/tmp/cabol-baseline-r4-foundation-r6-astra-hard-fix/analyzer.py:83) then skips declaration-span comparison because that filename differs from the physical input path. I added two independent line-directive sources to a scratch copy of the probe collection. The complete augmented analyzer returned **0** and printed `PASS`.

   Establish physical source ownership independently of logical filenames, using the compiler-selected local declaration inventory. Alternatively, this bounded foundation can reject line directives with a structured analysis blocker. Add paired controls that independently verify physical ownership and declaration links across all five namespaces.

The requested **R5 corrections are verified**:

- Duplicate constructors and labels select the correct declarations from the expected type.
- `type nonrec` links to the outer declaration.
- The independent oracle covers value, constructor, label, type and module uses without importing `compiler_selection.ml`.
- Parenthesized, spaced, commented and multiline qualifiers retain correct physical spans. Independent probes also covered qualified operators.
- Declaration constraints are traversed.
- Tested attribute positions produce structured blockers.
- `module S = String`, nested aliases and alias chains resolve successfully.

The accepted denominator and tooling guarantees also remain intact:

- Exact independent Git reconstruction: **4,896 tracked**, **3,096 outside `lode`**, **512 CABOL**, **14 copybooks**, **736 `.ml`**, **248 `.mli`**.
- Exact sets: **740 owned**, **714 shared**, **1,454 union**, **102 archives**.
- All **526 source/copybook obligations** remain present and open.
- All **38 original mutations** reject between passing positive controls.
- Independent checks confirmed that every mutation leaves the reconstructed reference unchanged. Reconstruction requested **3,104 permitted blobs**.
- Original and relocated tooling pass, including paths with spaces, absent/empty settings, explicit candidates, and invalid configuration rejection.
- All eight incomplete semantic targets return **2**.
- All **984/984** OCaml hosts parse with **OCaml 5.3.0**.

Executed sequentially under the controller’s lease:

```text
timeout --kill-after=5s 150 make -j1 foundation-test 'INPUT=REVIEW/original inventory.json'
timeout --kill-after=5s 150 python3 -B SNAPSHOT/test_tooling.py
timeout --kill-after=5s 150 python3 -B REVIEW/independent_denominators.py
timeout --kill-after=5s 150 python3 -B REVIEW/additional_scope.py
timeout --kill-after=5s 150 python3 -B REVIEW/followup_checks.py
```

All commands returned **0**; the last two retain the reproduced defect. Compiler builds had **20-second** limits and individual fixture probes **5-second** limits. Original `make check` took **6.183s**; relocated foundation testing took **35.823s**; independent reconstruction took **2.856s**.

Verified unchanged hashes:

```text
MANIFEST-r6.json
6ffc02927aa77747b38983ad040a1fb6c9edd5072e9611485feb0db3b07327b5

scope_driver.ml
c00020e8197c4011db4009c7db47d66f0b99a82c414575d79509d36d56d2e4e1

compiler_selection.ml
bb077bd9189cfd25d50a0c403ea6178a308e80d73beef718deed375891d7c5b7

inventory.json
aaf1fd2f20ec0d07c76c36a36e9f476afd5335ddd279fcda7e30d07c90d9556f
```

All **37 manifest-listed files** remain unchanged, with no generated additions. Evidence is retained in [the independent review directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-r4-r6-independent-review-3zh9urmz); tooling logs are in [the relocation directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-r4-r5-replays-tx67irll).

The build lease is released. No repository/snapshot edits, protected-ledger reads, candidate publication, push or deployment occurred. Full R4 semantic provenance and Stage 0 remain unqualified.
