**REJECT — PasCard Stage-0 R13 is not ready for mutation gates, determinism or refreeze.**

The nineteen retained product values now match independent OCaml execution
of their pinned source expressions. This includes both E11 wrappers and the
negative E10 and threshold products. However, R13 reintroduces an ownership
shortcut that fails five existing controls, including a retained R11 control.
The supplied full-checker PASS does not detect this regression.

Reviewed on 2026-09-17 against the R11 report at
`lode/critical-review/pascard-stage0-census-r11-astra-2026-09-17/REVIEW.md`.
The immutable worktree is `/tmp/pascard-baseline-r4-work`, at full commit
`29c20c0b6fb0d5034f7eab451adb7ef156852fc0` (the supplied abbreviated commit
resolves to this object). I inspected the complete `79b76d5..29c20c0` diff,
the R12 changes from `165f1db`, and the current evaluator/checker paths.
`git diff --check 79b76d5..29c20c0` passed. The reviewed worktree stayed clean.

**Artifact identity**

| Item | SHA-256 or value |
| --- | --- |
| Pinned source | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Fresh candidate | `/tmp/pascard-r13-candidate-final.json` |
| Candidate SHA-256 | `dccbcb2d6260e4ec36455872619e27cc35df6e00f14f24639e4d883815d8cc8a` |
| Generation log | `/tmp/pascard-r13-generate.log` |
| Generation log SHA-256 | `838c581482e19ce1b3e5363079fde8592cd085f603a49f9b76b8f124a9553e07` |
| Checker log | `/tmp/pascard-r13-final-check.log` |
| Checker log SHA-256 | `48c77999cc6d4636ef8e973d06746a7ed192b434f6ac8a502d05121504aeaac2` |
| `src/census.py` | `f16235b67c10aa0cfd600695740edec7a72878f6b17d7844b90a6e7885d166a2` |
| `src/ocaml_inventory.ml` | `25f1f0d691b37242352f62a94466a79762ea4f5b66e0b9e5ab43d20a76cadb3a` |
| `src/source_replay.py` | `b47d2775f8e74b906a15282f3b173d2bb39ae7f33c5e57315b0d4637fbbdd8ce` |
| `src/checker_eval.py` | `0fc69a678f962950d14f466e33b2073d553995db27dafce30f6f4fd59f9f63d1` |
| `src/check.py` | `f53942fe02e99f8b4d2ce98e6529e79d18778b1c1727d88247c7b5fb0f473dd9` |
| Protected ledger | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

Both supplied log hashes and the candidate hash were verified. The generation
log records 235 rows, 80 sources, 143 OCaml hosts, zero OCaml parse errors and
155 consumers. The checker log records:

```text
independent PasCard census check: PASS (235 rows, 80 sources, 143 OCaml hosts)
real 129.80
user 43.05
sys 38.97
```

The controller reports that this completed checker command lacked an
external wall-clock timeout. Its completed semantic result remains evidence;
it is not a compliant bounded-command receipt. The timing lines do not supply
a timeout or a full command transcript. Do not silently replace this log or
claim that a timed command was bounded. No full checker was rerun in this
review.

**Blocking finding: P1 — R13 bypasses host-specific Dune ownership.**

At `src/census.py:675–676`, `external_qualified` now accepts a root when either
the parsed host context owns it **or** its name begins with `Cabol_`:

```python
return len(parts) > 1 and (root in (external_roots or set())
                           or root.startswith("Cabol_"))
```

This disjunction was introduced by `79b76d5..29c20c0`. It defeats the R12
parsed Dune ownership checks for the very package under review. These five
existing test methods fail on the frozen implementation:

| Control | Required | R13 result |
| --- | --- | --- |
| `test_dune_ownership_is_local_and_comment_free`, `comment.ml` | unresolved | qualified-module-reference |
| `test_inline_comment_does_not_transfer_dune_ownership` | unresolved | qualified-module-reference |
| `test_root_dune_stanza_does_not_own_child_host` | unresolved | qualified-module-reference |
| `test_separate_dune_stanza_does_not_leak_same_directory_ownership` | unresolved | qualified-module-reference |
| `test_two_hosts_in_one_directory_keep_separate_dune_ownership`, `beta.ml` | unresolved | qualified-module-reference |

In the last case, `alpha.ml` owns `cabol.pascard` and its positive assertion
passes; `beta.ml` has its own stanza without that dependency and is still
incorrectly resolved. In the first case, the test stops at its first failed
subcase; it does not supply a passing result for the later subcases.

The thirteen-control run completed in 2.550 seconds, with eight passes and
five failures, under a 30-second outer subprocess timeout. Of the eight R11
controls requested for retention, seven pass and the Dune control fails.
The added bracket-literal control passes. The same-name lexical alias
positive also still passes. Passing generic `Unknown_Root` and unbound
capitalized-root controls does not cover the newly privileged `Cabol_`
prefix.

`src/check.py:148` imports the producer's `ocaml_facts` to rebuild ownership
and compares candidate resolution against that same implementation. Thus
the baseline PASS repeats this wrong ownership expectation; it cannot
overrule these source-based negative controls. Remove the spelling shortcut
and establish the actual host/library/interface identity. Keep the
host-specific two-stanza test and all earlier controls unchanged.

**Independent product evidence**

I checked all nineteen candidate expression trees against freshly extracted
compiler-libs call trees, then sliced the corresponding expressions from
the pinned Git sources. A small OCaml program executes those source slices
using their source bindings and actual arguments. It does not use either
Python evaluator to compute expected bytes. The matrix words were checked
against the enclosing source `List.iter` actual; E10 uses the actual
`Z.pow`/`Z.neg` declarations; threshold uses its source `huge` binding; E11
and PC-ID-05 use the located invocation arguments. P3 runs the literal
concatenation and `Str.global_replace` source expressions directly.

All nineteen outputs match the frozen candidate. This independently closes
the R11 wrong-v2-bytes example for this exact candidate. Selected identities
and output hashes are:

| Product | Source expression / invocation evidence | Output SHA-256 |
| --- | --- | --- |
| E11 v2 | construction `[2623,2698)`; invocation `[13229,13271)`; actual `[13234,13271)` | `01965bcfe12ad94961c2c4b674087f9c8b9f0aa46eb935563ca840fb2784aeb5` |
| E11 v1 | construction `[2798,2884)`; invocation `[15299,15475)`; actual `[15313,15475)` | `58a930721cdad1eb5dfbd664cad713f418a51b4306dc94d2c619cbc2055ff55c` |
| E10 negative | `Z.neg big_hi`, with `big_hi = Z.pow (Z.of_int 2) 63` | `e2f5b59c27c4485e3b564987d1444e572fac8bd5cc68537f3efd5d39777d5672` |
| Threshold negative | source concatenation retains its literal minus sign | `c743b440ffa718b27162f2ed70f37cf7e1ef03d87da12a23fcde13b68164e2ed` |

The two R13 tests and the exact v2 positive also pass independently: three
tests in 14.152 seconds, under a 45-second outer timeout. These tests use
checker replay for expected E10/threshold bytes; the separate OCaml execution
above supplies the additional semantic evidence.

The source-tree changes do **not** yet establish general declaration and
invocation resolution or checker independence:

- `_first_wrapper` still selects the first or second `String.concat` by
  index (`src/census.py:280–284`), rather than resolving the selected
  wrapper declaration. Those indices happen to select the correct pinned
  definitions, as the byte comparison verifies.
- `_tree_arguments` collapses value bindings into a dictionary keyed only
  by name (`src/census.py:213–215`); lexical scope and declaration identity
  are not carried into that choice.
- Both tree evaluators substitute the first available nonseparator string
  argument for an unmatched variable. The checker does not independently
  evaluate the E10/threshold source value-binding graph. Its new tree
  evaluator lacks integer and `Z.pow`/`Z.neg` evaluation and instead receives
  the candidate's already-computed argument values.
- The checker verifies call-instance expression trees against fresh facts,
  but `_product_source` evaluates the product's own supplied tree. There is
  no corresponding product-tree-to-producer-tree equality check in the
  inspected checker path. P3's two product operations still take the text
  evaluator paths even though their candidate records now contain trees.

These are source-review findings, not claims that a new complete forged
candidate passed the public checker. No full forgery experiment was run.
The verified nineteen values are positive evidence for this candidate, not
proof of the checker rejecting every coherent forgery.

Parenthesized concatenation, nested separators and the R11 bracket-literal
example pass the retained small controls. General OCaml string delimiters,
embedded parentheses, escape semantics and unsupported-expression
obligations are not accepted by this result. The tree parsers still use
delimiter searches plus Python literal decoding, and unsupported branches
raise `ValueError`; this review does not establish complete, located
obligation emission for all such cases. Once the five retained controls
failed, the controller directed completion of the already-started all-19
comparison and report, without broader probes.

**Commands and retained evidence**

The first focused command was `python3 -B -m unittest -v`, followed by
methods under `tests.test_r9_corrections.R9Corrections`:

```text
test_parenthesized_concat_has_the_same_structural_value
test_dune_ownership_is_local_and_comment_free
test_same_name_alias_keeps_owned_prior_identity
test_concat_binds_operator_expression_as_one_list_item
test_nested_concat_keeps_nested_separator
test_unbound_capitalized_roots_are_not_module_ownership
test_unknown_underscore_root_is_not_external_by_spelling
test_raw_caret_is_a_lossless_compiler_ast_expression
test_closing_bracket_in_string_preserves_concat_grouping
test_inline_comment_does_not_transfer_dune_ownership
test_root_dune_stanza_does_not_own_child_host
test_separate_dune_stanza_does_not_leak_same_directory_ownership
test_two_hosts_in_one_directory_keep_separate_dune_ownership
```

The second used the same command prefix with
`tests.test_r13_corrections.R13Corrections` and
`tests.test_r9_corrections.R9Corrections.test_fresh_v2_product_uses_resolved_wrapper_and_pinned_result`.
Both were launched from the immutable worktree through Python
`subprocess.run` with the outer timeouts recorded above.

The independent comparison command was:

```sh
python3 -B -u /tmp/pascard-r13-independent-review/probe.py
```

It ran under a 45-second outer subprocess timeout and completed in 4.496
seconds. Each explicit Git/OCaml subprocess in the script has a 15-second
timeout. The small compilation command was:

```sh
ocamlfind ocamlc -package zarith,str -linkpkg \
  -o /tmp/pascard-r13-independent-review/source_products \
  /tmp/pascard-r13-independent-review/source_products.ml
/tmp/pascard-r13-independent-review/source_products
```

The first comparison-harness attempt stopped before compilation because it
looked for `List.iter` in the resolved callee field. The pinned inventory
qualifies that field under a module open. The final harness uses the retained
surface callee for this source lookup. The initial failed log remains
preserved; it is a harness failure, not a product mismatch.

| Evidence under `/tmp/pascard-r13-independent-review/` | SHA-256 |
| --- | --- |
| `focused.log` | `1583ca548bdb3dcedb31bd8e1b46263a911b64a78d7001f81338f4ba658ab85b` |
| `products-focused.log` | `fd29d1b5d436bc46411311738fd00557aa8c4d422bc15aff7071690cc6c12111` |
| Final `probe.py` | `2761e98169eb24e28c8cc6f146bbbfce89e9a6ac84ec111d87afa4360ac2620e` |
| Initial `probe.log` | `d68edfea6d6501448d61a15283964dcd118c3998a5951bd795479a1c3c22400d` |
| `probe-final.log` | `fedd3fea1b8033202403371f6e11c19731e8442013a80fd6f56604894ad9428b` |
| Extracted `source_products.ml` | `5930cbeaec5cb02a058f380a4b6db27de5084b1d8934f2f4575abc1cf2e31f81` |

The nineteen output files remain as `product-0.bin` through `product-18.bin`;
the final log records every output hash. No full checker, mutation matrix,
determinism, full suite, Dune build, integration gate or refreeze ran here.

**Next correction and residual Stage-0 obligations**

Correct the ownership shortcut first and rerun the same thirteen controls,
the three product positives and the all-19 source comparison. Do not weaken
the ownership tests to accommodate the shortcut. Then finish exact lexical
binding and product-tree source validation, and retain located obligations
where source evaluation is unsupported. A fresh independent review must
accept that candidate before the controller schedules the remaining gates.

Keep the R11 residual obligations open: remaining finite builders and
formatter outputs; actual/formal and callback resolution; unresolved call
contexts; assertion contracts; purpose/ABI/runtime/publication evidence;
generated/effective hosts and installed clients; Dune/interface ownership;
enforced input boundaries; complete mutation controls; determinism;
reproducible candidate/receipt/command freeze; and consumer dispositions.
This review establishes no language-runtime acceptance or Stage-0 closure.

Only this report is committed in the controller. The existing ledger
modification is preserved byte-for-byte at the hash above. The candidate,
reviewed implementation and supplied command logs are unchanged.
