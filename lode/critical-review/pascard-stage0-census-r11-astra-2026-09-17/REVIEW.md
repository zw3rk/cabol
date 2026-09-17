**REJECT — advance PasCard Stage-0 R11 to candidate regeneration, mutation gates, determinism and refreeze.**

Reviewed implementation commit `165f1db572ef6f099fca628e361d5ed63ce43f50`
and characterization commit `d13d976` in `/tmp/pascard-baseline-r4-work`,
against `lode/critical-review/pascard-stage0-census-r10-astra-2026-09-17/REVIEW.md`.
This was a local, bounded correctness review on 2026-09-17, with no network
or implementation edits. Only this report is authorized for a controller
commit.

R11 fixes the named R10 structural examples. Eight focused controls pass
independently. However, the fresh candidate's retained v2 product now records
the wrong wrapper, and the public checker accepts it. Executing the exact
pinned OCaml wrapper and its source-located argument gives different bytes.
Adjacent Dune ownership and string-construction checks also still fail.
These are concrete blockers within the claimed source-consistency scope.

**Reviewed artifact**

| Item | Independently verified value |
| --- | --- |
| Source pin | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Fresh candidate | `/tmp/pascard-r11-generated.json` |
| Fresh candidate SHA-256 | `b9f44452233df63a217af7982322c8d2a28e577e5bd7ff1145f7794fe2b94744` |
| Rows / finite products / routes / refusals | 235 / 19 / 462 / 6 |
| Schema | `pascard.stage0.r8.provenance.v1` |
| Tracked stale R8 candidate SHA-256 | `952ff6fbc0de33469bb91d4deb0026459a4a9129021273ff5d17ca3da46ff305` |
| `src/check.py` SHA-256 | `38d93e78ce2451f4c0b0cd050745274526a277d4f5ec55f94c66ca7e48c7210b` |
| `src/census.py` SHA-256 | `99c305b677b079c23fa78ae39f6a7c8e9103fa95c3d30aa2c8d03689c663c640` |
| `src/source_replay.py` SHA-256 | `5386879af8887ee79d09f2523967d2caa6126d075bf0818751134a5190002d36` |
| `src/checker_eval.py` SHA-256 | `dfa0ab57e6e9fa9d0428a8be64c3948ce57862db2d94b71ebef6b8dc5cb5d3b0` |
| Protected ledger SHA-256 | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

The characterization commit changes only `tests/test_r9_corrections.py`.
The implementation commit changes only the four Python files above. I
inspected the complete cumulative diff. `git diff --check 12878d..165f1db`
passed; the worktree was clean. The tracked R8 candidate and receipt remain
stale and do not qualify R11.

**Verified corrections and test evidence**

The retained R11 red log shows all three new structural tests failing on the
old behavior: parenthesized concatenation, full-line Dune comments and
same-name aliasing. The same-name alias failed specifically because its
second use remained unresolved. These tests characterize real defects.

The first structural green attempt still failed the parenthesized case.
The later parenthesized log reports success. I independently reran eight
small controls together under a 30-second subprocess timeout; all passed in
1.144s:

- Parenthesized concatenation and the original unparenthesized `^` case.
- Nested `String.concat` separator preservation.
- Full-line comment, unrelated-directory and own-directory Dune controls.
- The build-owned `module P = P` alias.
- Unbound capitalized and underscore roots.
- Raw `^` compiler-libs expression-tree emission.

The v2 green log reports its body-consistency test passing in 59.771s. The
new test generates a fresh candidate and updates the result occurrence and
graph product consistently, so the old stale-graph defect is not repeated.
It still checks only a nonzero exit rather than the intended source-binding
diagnostic. The R11 red log contains the three structural tests, not a
separate v2 red run; the R10 review already records the equivalent v2 source
value being accepted. Do not claim an additional red receipt which is absent.

The v1 source-argument comparison remains in the checker. R11 adds a v2
comparison using its first located `wrap` call and changes the generator to
read both wrappers' actual arguments. These narrow comparisons should be
retained. They do not validate which wrapper is evaluated, as the fresh
candidate demonstrates below.

**Blocking findings**

1. **P1 — The fresh v2 product uses the v1 wrapper; the checker accepts these
   incorrect bytes.**

   The first pinned `wrap` invocation is
   `call:test/pascard/test_ox_e11_nongoal_negatives.ml:13229:13271`; its actual
   argument occupies byte span `[13234,13271)` and evaluates to
   `type P = ^Integer;\nbegin\naccept\n`.

   I extracted the exact wrapper definition from pinned source lines 70–71
   and the exact actual-argument literal from this compiler-libs span. I
   compiled and ran this small OCaml program, with 15-second compile and
   five-second execution timeouts:

   ```ocaml
   let wrap body =
     String.concat "\n" [ "program OxE11;"; "params Context"; body; "end."; "" ]

   let () = output_string stdout (wrap "type P = ^Integer;\nbegin\naccept\n")
   ```

   The expected source result and recorded product differ:

   | | Exact escaped bytes |
   | --- | --- |
   | Pinned OCaml execution | `program OxE11;\nparams Context\ntype P = ^Integer;\nbegin\naccept\n\nend.\n` |
   | R11 `ox-e11:wrap:v2` result | `program OxE11\nparams ctx\npurpose spending\ntype P = ^Integer;\nbegin\naccept\n\n` |

   The source result SHA-256 is
   `01965bcfe12ad94961c2c4b674087f9c8b9f0aa46eb935563ca840fb2784aeb5`.
   The recorded result SHA-256 is
   `d6ef9550676490d4ad94d6c26e195e0028fc9b8f42fb81b12eba30fdaa3f4706`.

   The fresh public checker independently ran to completion:

   ```text
   independent PasCard census check: PASS (235 rows, 80 sources, 143 OCaml hosts)
   returncode=0; elapsed=37.91012545814738s; timeout=60s
   ```

   Both evaluators select a wrapper list using `body.startswith("begin")`:
   a body beginning with `begin` selects `params Context`, otherwise it
   selects `params ctx`. The actual v2 body begins with a type declaration.
   Therefore the new source-derived argument is fed to the wrong wrapper
   recipe. Matching the actual body alone cannot establish the resulting
   source bytes. This is a defect in an existing required product, not an
   optional extension or only a possible future failure.

   Select and evaluate the actual resolved declaration and invocation.
   Wrapper identity must not depend on the contents of its string argument.
   The generator and checker retain the same wrong rule, so separate
   evaluator modules still do not provide independent source semantics.

2. **P1 — Dune ownership remains based on text and directory-wide guesses.**

   R11 drops lines starting with `;;`, groups dependency spellings by
   directory, and falls back to root-directory dependencies when a host's
   directory has no entry. It still does not parse Dune stanzas or establish
   which stanza owns each source module.

   Independent small pinned repositories all use the same reviewed host
   expression, `Cabol_pascard.Pascard.compile_source "program X;"`:

   | Context | Observed resolution |
   | --- | --- |
   | Only a full-line `;; (libraries cabol.pascard)` | `unresolved` — fixed |
   | `(executable (name host)) ;; (libraries cabol.pascard)` | `qualified-module-reference` — incorrect inline-comment ownership |
   | Root executable `other` depends on `cabol.pascard`; reviewed host is `sub/host.ml` with no owning Dune stanza | `qualified-module-reference` — incorrect root fallback |
   | Same directory has explicit `(modules host)` without the dependency and a different executable with `(modules other)` and the dependency | `qualified-module-reference` — incorrect cross-stanza ownership |
   | Host's own executable stanza declares the dependency | `qualified-module-reference` — positive retained |

   Comment text is not a declaration. A dependency of another executable is
   not ownership evidence for this host. Dependency spellings are still
   converted into assumed wrapper-module names without proving the library
   declaration or interface identity. Replace the regex and directory
   fallback with a parsed, host-specific build context. Carry that same
   context into declaration-time alias resolution, preserving R11's alias
   repair.

3. **P1 — A closing bracket inside a string still changes construction
   semantics in both evaluators.**

   This ordinary source expression is evaluated independently by both
   modules:

   ```ocaml
   let x = String.concat "|" ["a]"; ("b" ^ "c"); "d"]
   ```

   Both return `a]|b|c|d`; the required result is `a]|bc|d`. The dispatcher
   finds the first `]` character without respecting the string literal,
   misses the later operator, and falls back to collecting string literals
   as separate list items. This is the same supported operation and grouping
   corrected by R11; the inserted literal character must not change which
   semantics apply. Neither evaluator reports an unsupported expression.

   Use the compiler-libs expression structure, including literals and
   grouping, for evaluation. Until a construct is supported, retain a
   located obligation rather than emit guessed bytes. Further text-trigger
   branches will not establish the required independent semantics.

**Exact bounded commands and evidence**

The main independent check was launched with:

```sh
cd /tmp/pascard-baseline-r4-work
python3 -u /tmp/pascard-r11-independent-review/probe.py > /tmp/pascard-r11-independent-review/probe.log 2>&1
```

The script creates five tiny Git-pinned Dune fixtures, checks the two string
expressions, extracts and executes the pinned wrapper, then runs the fresh
candidate checker once. Fixture Git commands have ten-second timeouts. Its
exact OCaml and checker commands are:

```sh
ocamlc -o /tmp/pascard-r11-independent-review/source_wrapper /tmp/pascard-r11-independent-review/source_wrapper.ml
/tmp/pascard-r11-independent-review/source_wrapper
python3 src/check.py --repo /Users/angerman/Projects/zw3rk/cabol \
  --pin e6827f7ef3aca40b685f08f7de10c36af280540e \
  --candidate /tmp/pascard-r11-generated.json
```

These run with Python subprocess timeouts of 15, 5 and 60 seconds,
respectively. The script SHA-256 is
`3f761adbea0b3d4289b94dd941700433cb674530de1b01d8a3657b39de757331`;
the completed log SHA-256 is
`26943e011d931ed15cae197bdf37b3c1166faeb39f6a653f77936be4be45bf8c`.
The extracted source SHA-256 is
`96d6972ef831b18e10b1ba68e908d1ecfb73354561d9cf31b229da46072691bb`.
The source and recorded result files are retained as `v2-source.bin` and
`v2-actual.bin`. The public checker output is retained in `baseline.log`.

The separate small regression command was `python3 -B -m unittest -v`
followed by these fully qualified methods under
`tests.test_r9_corrections.R9Corrections`, with a 30-second subprocess timeout:

```text
test_parenthesized_concat_has_the_same_structural_value
test_dune_ownership_is_local_and_comment_free
test_same_name_alias_keeps_owned_prior_identity
test_concat_binds_operator_expression_as_one_list_item
test_nested_concat_keeps_nested_separator
test_unbound_capitalized_roots_are_not_module_ownership
test_unknown_underscore_root_is_not_external_by_spelling
test_raw_caret_is_a_lossless_compiler_ast_expression
```

All eight passed. `focused.log` SHA-256 is
`85b22d6cd7a32d7628142f1888e6cf70994d5e5d944c4fc0fda0afef92ed7b7b`.
No full suite, mutation matrix, determinism run or refreeze was performed.

**Smallest next work and residual gates**

Preserve the eight passing controls. Add the exact fresh-candidate v2
result comparison against the extracted OCaml computation, the bracket
literal, inline comment, root-to-child and cross-stanza ownership cases.
Require the intended source-binding diagnostic for body-value negatives and
an unchanged positive using the same fresh candidate.

Implement declaration/invocation-based source evaluation and host-specific
parsed Dune ownership. Remove wrapper selection by body text and remaining
literal/name recipes. Keep primitive arguments, closure inputs, source
occurrences and consumer identities distinct. Unsupported cases must remain
explicit, located obligations. The checker must reconstruct semantic
expectations independently rather than repeat generator assumptions.

After those bounded controls pass, regenerate the scratch candidate, check
all nineteen required products against source-derived values, and run
inventory and baseline checks. Then schedule complete mutation controls,
enforced permitted-input checks, determinism and the full scratch suite.
Freeze candidate, receipt and exact command logs together only after those
gates and fresh independent acceptance.

Keep the previously declared Stage-0 obligations open: remaining finite
builders and formatter products, actual/formal and callback resolution,
unresolved call contexts, assertion contracts, purpose/ABI/runtime/publication
evidence, generated/effective hosts, installed clients, Dune/interface
ownership, enforced input boundaries, reproducible full freeze and consumer
dispositions. Passing this baseline establishes no source-semantic or
language-runtime acceptance.

Only this report is committed. The protected ledger remains at SHA-256
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
