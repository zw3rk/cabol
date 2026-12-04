**REJECT — R15 fixes the two R14 examples, but still grants false Dune ownership and permits missing ownership obligations.**

The exact dependency/public-name distinction now works. Missing libraries no
longer manufacture roots, and directly qualified unowned calls receive located
open dependencies. All twenty retained/new focused tests pass. All nineteen
finite product outputs remain byte-for-byte equal to the frozen R13 products.
These are accepted corrections, not Stage 0 closure. Do not advance this
candidate to full checker, mutation, determinism, refreeze or integration gates.

Reviewed on 2026-09-17 against the locked five-language migration goal,
`locked-surface-migration-2026-09-14/STAGE0-WORK-ORDERS.md`, the baseline census
contract in `IMPLEMENTATION-WORK-ORDERS.md`, the Phase 8 design authority, and
`lode/critical-review/pascard-stage0-census-r14-astra-2026-09-17/REVIEW.md`.
Global/project instructions were read. No applicable `CONTEXT.md` was present
along the candidate or report paths.

**Immutable identity and scope**

| Item | Identity |
| --- | --- |
| Candidate worktree / branch | `/tmp/pascard-baseline-r4-work` / `master` |
| R15 candidate | `e59108e4df455fd5cb11d1cd2e761c241f85a8ea` |
| Candidate tree | `daf023cac59adbd2dbc837f00d4dec20784b7aac` |
| R15 red | `98de15daf0736755ac6df26e169b1b199673ffa9` |
| Implementation commits | `ba6135de9600a3bae6ace3143e2285bc6953a894`, `1a2167a2c8d818425c2c1c431714cefde967354e`, `e59108e4df455fd5cb11d1cd2e761c241f85a8ea` |
| R14 base | `67f7dcd7cdb256134d4a9555c612fd105a81c5b6` |
| Pinned CABOL source | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Controller observed during review | `ee5165930a6b8fbc2fd4518918ced42302be1ee3` |
| `src/census.py` SHA-256 | `89dfca3e053a87cf4634ad7303f1e60a5748ea251367e75d7730e8f45305c58d` |
| `src/check.py` SHA-256 | `c119ff16febb489ffa2284187af6d8fec6d9959f0470848ba663986c22d795ff` |
| Frozen R13 product bundle | `/tmp/pascard-r13-candidate-final.json` |
| Frozen R13 bundle SHA-256 | `dccbcb2d6260e4ec36455872619e27cc35df6e00f14f24639e4d883815d8cc8a` |
| Protected ledger SHA-256 | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

The complete R14-to-R15 diff changes only `src/census.py`, `src/check.py`,
`tests/test_r15_corrections.py`, `tests/test_r9_corrections.py`, and
`tests/test_lexical_scope.py`. `git diff --check 67f7dcd..e59108e` passes.
The existing OCaml inspector and both product evaluators retain their R13
hashes. No candidate source, test, artifact or checkout was modified.

This review binds the implementation commit/tree and the preserved nineteen
products. It does not certify a newly generated full R15 census or receipt.
No full checker, full census generation, mutation gate, determinism, refreeze,
Dune build, corpus gate or integration ran. The checker experiment below
executes only two small source-extracted validation fragments in memory; it is
not a full candidate-forgery or public-checker result.

**P1 — Declaration parsing still converts excluded or disabled exports into ownership.**

`src/census.py:368–370` takes every atom in an unwrapped library's `modules`
field except `:standard` as an exported root. It does not evaluate or reject
ordered-set subtraction. The independent fixture contains:

```lisp
(library
 (name excluded_unwrapped)
 (wrapped false)
 (modules :standard \ Hidden))
```

Both `public.ml` and `hidden.ml` are present. A separate host depends exactly on
`excluded_unwrapped` and calls `Hidden.compile_source "x"`. R15 emits roots
`["Hidden", "\\"]` and marks `call:unwrapped_excluded/host.ml:8:33` as
`qualified-module-reference`. Its row is `measured`, `supported-positive`,
with no open dependency. An expressly excluded module has acquired ownership.
The paired `(modules Public)` fixture correctly owns `Public.compile_source`.

The same declaration index ignores `(enabled_if false)`. A host depending on
`(library (name disabled_lib) (enabled_if false))` receives root `Disabled_lib`
and resolves `call:disabled_declaration/host.ml:8:47`; its row is also measured
with no dependency. The source-only census must either establish the effective
compilation context or preserve an obligation; finding the text of a disabled
stanza does not establish an available wrapper.

These probes establish analyzer behavior from pinned source. They do not claim
that the synthetic repository was built with Dune. The failure is visible in
the parser itself: subtraction operands are collected as exports, and the
availability condition is never examined.

Correction: evaluate supported module sets and declaration availability against
the pinned context, or reject unsupported forms as located ownership
obligations. Never treat an exclusion operand or unevaluated conditional
stanza as a positive ownership certificate. Retain the exact public-name,
near-spelling and missing-library pairs added in R15.

**P1 — Unowned calls through `open` still produce measured rows without obligations.**

The predicate at `src/census.py:806–811` only enrolls an unresolved call when
its callee spelling contains a dot and starts with an uppercase letter.
Ownership is therefore lost again when the same unresolved external route is
used without qualification:

```ocaml
open Cabol_fake.Pascard
let x = compile_source "x"
```

The host's Dune stanza names the undeclared `cabol.fake` dependency. The
compiler-libs facts retain `call:unowned_open/host.ml:32:50`, callee
`compile_source`, resolution `unresolved`, and the source open. Nevertheless,
`source_inventory` emits `baseline_status: measured`,
`disposition: supported-positive`, `open_dependencies: []`.

The paired owned open through the explicitly declared `cabol.pascard` library
resolves as `scoped-module-alias`. Direct unowned qualification and an unowned
module alias now correctly emit one located open dependency each. Thus R15
closes those cases but not the equivalent unqualified call.

Correction: derive ownership obligations from unresolved declaration/call
context, including opened module views, rather than callee capitalization and
punctuation. Keep source span, exact call and row identities, owner, bounded
package, question and required pinned evidence. The row must remain open while
this context is unresolved. A migration disposition alone need not change;
it must not be treated as proof of measured support.

**P1 — The checker validates supplied dependencies, not the required obligation set.**

`src/check.py:64–93` accepts `baseline_status: measured` together with an empty
`open_dependencies` list. Its fresh-fact pass at lines 203–208 only iterates
over dependencies already present in the candidate. It never enumerates the
required unresolved ownership obligations and compares the expected and actual
sets. Removing a dependency and changing `open` to `measured` defeats both
checks without changing the retained unresolved call.

Further, the field-set check validates the existence of `owner`,
`work_package`, `question`, `required_evidence`, `blocking_fields`,
`reason_code`, and `id`, but not their contents. The evidence check validates
source reference/hash/length but not the span. The occurrence cross-check only
requires a fresh unresolved call; it does not require that call to belong to
the dependency's host or span.

A bounded probe extracts the exact AST statements at lines 64–93 and 203–208
from the immutable checker. It runs those statements against fresh tiny-host
facts and in-memory inputs. Results:

| Input to the ownership checks | Observed errors |
| --- | --- |
| Correct open row with exact dependency | none |
| Same unresolved call, `measured` row, no dependency | none — missed obligation |
| Empty required content and evidence span `-500..999999` | none — invalid obligation accepted |
| Dependency names another host's unresolved call | none — wrong occurrence accepted |
| Dependency names a resolved call | rejected, expected negative control |
| Open row with empty dependency list | rejected, expected negative control |

No full checker result is inferred from this fragment experiment. Static
inspection confirms these are the checker's only ownership-dependency checks.
The fresh ownership facts themselves are imported from the producer's
`census.ocaml_facts` at lines 177–178, so the false-positive ownership in the
first finding is not independently challenged by reconstruction.

Correction: independently enumerate required obligations before examining
candidate dependencies. Enforce exact coverage and identities, owning host,
span, pinned bytes, nonempty meaningful owner/package/question/evidence, reason
and blocking fields. Add paired small checker tests for omitted, duplicated,
wrong-host and malformed obligations. Reusing emitted labels or the producer's
ownership decision is insufficient.

**P2 — One declaration can be counted twice and falsely classified as ambiguous.**

At `src/census.py:381–382`, a declaration is appended once for its internal
name and once for its public name without deduplicating the identities. For
`(library (name same_id) (public_name same_id))`, `same_id` has two entries
with the same declaration ID. The host's exact `same_id` dependency contributes
no root because `_dune_host_roots` requires exactly one entry. The independent
fixture's `Same_id.Pascard.compile_source` becomes unresolved and open.
Deduplicate by declaration identity before checking ambiguity. The paired
fixture with two distinct declarations of `duplicated.name` correctly stays
unresolved.

**Retained controls and product preservation**

The R14 thirteen-method list, all four `tests.test_lexical_scope` methods
(including its fifteen compiler-libs source fixtures), and the three R15 tests
pass: twenty tests in 13.842 seconds. The changed older tests supply explicit
ownership context and retain their semantic assertions. No assertion was
changed to accept a false resolution. Independent explicit-library fixtures
also preserve local structures, local aliases, same-name local aliases,
external aliases, and owned/unowned opens.

The independent nineteen-case declaration/scope probe has sixteen expected
resolution results and three mismatches: excluded module, disabled library,
and repeated internal/public identity. Its zero process exit records
observations, not an ownership PASS. The unowned-open resolution is correctly
unresolved; its separate baseline/dependency result is the second P1 above.

The three R15 regression tests were also run against the exact red revision's
`src/census.py`, loaded from `git show` in memory. All three fail for the
intended reasons: near-spelling ownership, undeclared dependency ownership,
and missing open dependency. No revision was checked out or edited.

A single bounded `finite_source_products` call compares decoded bytes, lengths
and SHA-256 for every product with the frozen R13 bundle. All nineteen match.
This preserves the source values independently checked with OCaml in R13; it
is not a new independent OCaml execution or general product-evaluator
acceptance. Existing R13 findings about binding identity, product-tree/source
binding, unsupported expressions and checker independence remain open.

| Product | Bytes | SHA-256 |
| --- | ---: | --- |
| `b05:redeemer-membership:first` | 239 | `c588a3529ee1a4cb8a028697c91558af5510e21392a15333e897113409fd8304` |
| `b05:redeemer-membership:second` | 240 | `b327baa1ea18f2b019893774a289523cdb0a800bd9f3bad0e83a443fcac04e57` |
| `ox-e10:arbitrary_precision` | 237 | `0ea0745649a3dd37b28296a26df52c9322f20d8fb66f0ae2a82fab323278edfa` |
| `ox-e10:arbitrary_precision_neg` | 247 | `e2f5b59c27c4485e3b564987d1444e572fac8bd5cc68537f3efd5d39777d5672` |
| `ox-e11:wrap:v2` | 68 | `01965bcfe12ad94961c2c4b674087f9c8b9f0aa46eb935563ca840fb2784aeb5` |
| `ox-e11:wrap:v1` | 172 | `58a930721cdad1eb5dfbd664cad713f418a51b4306dc94d2c619cbc2055ff55c` |
| `pascard:target:v1` | 162 | `a13ef67bfe024bcfd4b23b6371ac4bd5d42f87c021601800852368b1bcab2729` |
| `pascard:target:v2` | 162 | `fa0192943b550e2f66f0c75f911dc9de330367d83e96ef951680288faf6189ba` |
| `pascard:purpose:Spending` | 207 | `7aff079b93b5a5990bbb242feacc86232764f6006b5e6f1722751452e4ba0625` |
| `pascard:purpose:Minting` | 206 | `3bc2250ee4a826440ec1cc51285261fa7f3ba22722479d5f3bf8dc5e165bad82` |
| `pascard:purpose:Rewarding` | 208 | `df2b02b9ed4d88b0f7d5778479dfc046d0bb27fed266d34446406ace05589b83` |
| `pascard:purpose:Certifying` | 209 | `c3e9cf2effad61d6dc1acc5e33d259f399ef958f1402c46147255fc60ed6fe85` |
| `pascard:purpose:Voting` | 205 | `7e187f8436fc5669992e6751a9bd09bbf183e651dd537aadbdfb65f472f03624` |
| `pascard:purpose:Proposing` | 208 | `1c7bb0c7d90b2269614c6fbe2eb73f42dae761ed29bdd2ed215ee3cfd32c5b0c` |
| `pascard:pc-id05:scalar-expr` | 263 | `a014539140548566323ecf7d3873f4e714830162d20029d636277d99a8602cce` |
| `threshold-v2:huge:positive` | 124 | `4df114b30a3c7f0e8379ce00cb3d98bcde4bf54196241199babf9f49e42a1560` |
| `threshold-v2:huge:negative` | 127 | `c743b440ffa718b27162f2ed70f37cf7e1ef03d87da12a23fcde13b68164e2ed` |
| `p3:fc01:original` | 197 | `b681f518a00112c7810ce269425c4afb611521eebae4e30e88f5ceac6ba9f8c3` |
| `p3:fc01:changed` | 197 | `9b77a9cb18005d2f1c4c2633c366a537b9fafd37dea7b701e47a8a84af0be9db` |

The combined command for the three retained product tests reached its explicit
60-second timeout. It is inconclusive; its test output was buffered and lost
by the initial timeout wrapper. The traceback and command established the
limit, not a semantic failure. The smallest follow-up ran each unchanged test
separately, sequentially, with a 45-second bound. All three pass: E10 pair,
threshold pair, and exact E11 v2 positive. No timing or performance finding is
inferred from these runs.

**Commands and retained evidence**

All commands ran from `/tmp/pascard-baseline-r4-work`. Each Python test/probe
had an outer `subprocess.run(..., timeout=...)`; scratch Git commands used
10-second limits. The source inspector was already built. No Make target was
used because the available `test`, `check`, and `generate` targets rebuild or
run broader gates outside this review's lease.

| Command | Bound | Result |
| --- | --- | --- |
| `git diff --check 67f7dcd..e59108e` | small read-only Git command | exit 0 |
| `python3 -B -m unittest -v` with the exact focused arguments below | 45 s | exit 0; 20 tests; 13.842 s test time |
| `python3 -B -c <red_probe.py contents>` | 30 s | exit 1; all 3 expected red failures; 6.626 s elapsed |
| `python3 -B -u /tmp/pascard-r15-independent-review/adversarial_probe.py` | 45 s | exit 0; 19 recorded cases, 3 resolution mismatches, missing open obligation, and checker-fragment findings; 10.772 s |
| `python3 -B -m unittest -v tests.test_r13_corrections tests.test_r9_corrections.R9Corrections.test_fresh_v2_product_uses_resolved_wrapper_and_pinned_result` | 60 s | timeout; inconclusive |
| `python3 -B -m unittest -v tests.test_r13_corrections.R13Corrections.test_e10_pair_replays_each_compiler_libraries_tree` | 45 s | exit 0; 23.017 s elapsed |
| `python3 -B -m unittest -v tests.test_r13_corrections.R13Corrections.test_threshold_pair_replays_each_compiler_libraries_invocation` | 45 s | exit 0; 22.251 s elapsed |
| `python3 -B -m unittest -v tests.test_r9_corrections.R9Corrections.test_fresh_v2_product_uses_resolved_wrapper_and_pinned_result` | 45 s | exit 0; 22.492 s elapsed |
| `python3 -B -u /tmp/pascard-r14-independent-review/products_probe.py` | 60 s | exit 0; all 19 unchanged; 19.987 s |

Exact focused command:

```sh
python3 -B -m unittest -v \
  tests.test_r9_corrections.R9Corrections.test_parenthesized_concat_has_the_same_structural_value \
  tests.test_r9_corrections.R9Corrections.test_dune_ownership_is_local_and_comment_free \
  tests.test_r9_corrections.R9Corrections.test_same_name_alias_keeps_owned_prior_identity \
  tests.test_r9_corrections.R9Corrections.test_concat_binds_operator_expression_as_one_list_item \
  tests.test_r9_corrections.R9Corrections.test_nested_concat_keeps_nested_separator \
  tests.test_r9_corrections.R9Corrections.test_unbound_capitalized_roots_are_not_module_ownership \
  tests.test_r9_corrections.R9Corrections.test_unknown_underscore_root_is_not_external_by_spelling \
  tests.test_r9_corrections.R9Corrections.test_raw_caret_is_a_lossless_compiler_ast_expression \
  tests.test_r9_corrections.R9Corrections.test_closing_bracket_in_string_preserves_concat_grouping \
  tests.test_r9_corrections.R9Corrections.test_inline_comment_does_not_transfer_dune_ownership \
  tests.test_r9_corrections.R9Corrections.test_root_dune_stanza_does_not_own_child_host \
  tests.test_r9_corrections.R9Corrections.test_separate_dune_stanza_does_not_leak_same_directory_ownership \
  tests.test_r9_corrections.R9Corrections.test_two_hosts_in_one_directory_keep_separate_dune_ownership \
  tests.test_lexical_scope tests.test_r15_corrections
```

Evidence files are retained under `/tmp/pascard-r15-independent-review/`.
The product probe is the unchanged R14 script named in the command table.

| Evidence | SHA-256 |
| --- | --- |
| `focused.log` | `15318e33ce84a2d6b77858444881b7f5ce6165c35257dcb98b45534a8074ef59` |
| `adversarial_probe.py` | `611f6e45dd9f93cdcc141ac509049cd564be59e3174d467df32582ead8bb0121` |
| `adversarial.log` | `abed48e595dea3d054d0bbe8d672fe98487c34211a8bf46ebccf5aea3150f479` |
| `red_probe.py` | `e9b3ee48fce4c0b8b8be706aa5a2b9c986cef3e656ebbdfaff819754507e2c26` |
| `red.log` | `8f06c32555c527c108d3cbc1b424ae092bb97a772ae336ba92db9998649773be` |
| `products-focused-timeout.log` | `435074fc1424185a3ca22dd6f7a3d86a026f76d1cc2f2d114944979c0bc1646c` |
| `products-focused-split.log` | `b393a5e858f34129214cc85c6ec82e584909990760724939aaac7aedf7f72ba4` |
| `products-unchanged.log` | `5ebb813d099e389d6784e8872813dcac5864568d233c56ecadc657e06eff6173` |
| `/tmp/pascard-r14-independent-review/products_probe.py` | `6d69307ca2b60f05ff898f44297ccde41c59e9b34a8b657ca81d5d3eb682c3e2` |

The smallest next package is conservative effective Dune ownership plus
complete source-derived obligation emission and independent obligation-set
validation. Add the paired cases above before the fixes, preserve the current
positive controls and all nineteen product hashes, then request fresh review
of the next immutable commit. Do not use a passing full checker to bypass
these small failing controls.

Remaining Stage 0 source/value, consumer, assertion, runtime, publication,
installed-client, interface/export, mutation and sealed-reproduction
obligations remain open as recorded in R13/R14. This review establishes no
language-runtime acceptance or Stage 0 closure.

Only this report is committed in the controller repository. The existing
migration-ledger modification is preserved at the recorded hash and is not
staged. The candidate remains clean at the same commit/tree. The frozen R13
bundle is unchanged. Nothing was pushed.
