**REJECT — R16 repairs the R15 examples, but effective Dune ownership and complete obligation coverage still fail.**

All 24 focused tests pass. All nineteen finite product byte sequences, lengths,
and hashes match the frozen R13 bundle. Exact internal/public identity
deduplication works. The checker now rejects omitted, extra, duplicated,
cross-host, and forged obligations for the OCaml calls its predicate recognizes.
These are useful corrections. They do not establish Stage 0 closure. Keep the
candidate outside full checker, mutation, determinism, refreeze and integration
gates until the small failures below are fixed and reviewed.

Reviewed on 2026-09-17 against the locked five-language migration goal, Phase 8
design authority, `STAGE0-WORK-ORDERS.md`, the Stage 0 baseline census contract
in `IMPLEMENTATION-WORK-ORDERS.md`, and the R15 Astra report. Global and project
agent instructions were read. No applicable `CONTEXT.md` was present along the
candidate or report paths. No source, test, artifact or checkout in the candidate
was changed.

**Identity and scope**

| Item | Identity |
| --- | --- |
| Candidate worktree / branch | `/tmp/pascard-baseline-r4-work` / `master` |
| R16 candidate | `c2dc11563bae305deacb37316b6838b06c1beca9` |
| Candidate tree | `ebfe42ecb2fb0df786b3116fa077a5cb6805fd84` |
| R16 red | `67b294dabd9e892345844580511d27e2821d9495` |
| Fixture correction | `9e8ba6620491695404ddec423e7612404dbb7056` |
| R15 base | `e59108e4df455fd5cb11d1cd2e761c241f85a8ea` |
| Pinned CABOL source | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Controller observed before report | `bba8bb507900ea90240caffd3e333170d6b33a03` |
| `src/census.py` SHA-256 | `60b4f45eda730a2162d3841d91d9ab92bfd1a9a3341953514fe18a1652a58b76` |
| `src/check.py` SHA-256 | `77d898c09604aa168ad76b10bc113aaf58ec6e9ea855073e6473595b1366e792` |
| `src/ocaml_inventory.ml` SHA-256 | `25f1f0d691b37242352f62a94466a79762ea4f5b66e0b9e5ab43d20a76cadb3a` |
| Existing inspector binary SHA-256 | `e9014d9535e5b24b16106b6d9a9e5272afd6eb478a831e862ed3d899fac4a9e4` |
| Frozen R13 bundle | `/tmp/pascard-r13-candidate-final.json` |
| Frozen bundle SHA-256 | `dccbcb2d6260e4ec36455872619e27cc35df6e00f14f24639e4d883815d8cc8a` |
| Protected ledger SHA-256 | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

The R15-to-R16 diff changes only `src/census.py`, `src/check.py`, and
`tests/test_r16_corrections.py`. `git diff --check e59108e c2dc115` passes.
The source inspector and both product evaluators are unchanged. This report
binds the implementation commit/tree and preserved products. It does not
certify a new full census, receipt, or public-checker result.

**P1 — Nested conditions are authenticated as unconditional; host build conditions are ignored.**

At `src/census.py:346–350`, `_dune_condition` discards all nested lists and
accepts an empty remaining atom list as true. Therefore each of these library
conditions grants a wrapper root and a measured row with no dependency:

```lisp
(enabled_if (and true false))
(enabled_if (or false false))
(enabled_if (not true))
(enabled_if (= x y))
(enabled_if (= %{os_type} Win32))
```

The first four are false. The last requires an effective compilation context
that the census does not record. The paired literal `false` correctly stays
unresolved/open; literal `true`, `(and true true)`, and `(= x x)` resolve. The
nested true results do not prove evaluation: every nested expression takes the
same unconditional branch. These Boolean forms and the disabled-library rule
are documented by [Dune's Boolean language](https://dune.readthedocs.io/en/stable/reference/boolean-language.html)
and [library reference](https://dune.readthedocs.io/en/stable/reference/dune/library.html).

For example, `call:condition_and_false/host.ml:8:43` resolves as
`qualified-module-reference` through `And_false`, and
`call:unknown_os/host.ml:8:45` resolves through `Conditional`. Neither row has
an ownership obligation. The tiny ownership validator returns no errors.

Separately, `_dune_host_roots` at lines 474–491 never checks the owning host's
build condition. An `executable` with `(enabled_if false)` and a `test` with
`(build_if false)` each authenticates `Auth.Public.compile_source` at `8:38`.
Both rows are measured with no obligation. The paired test with
`(enabled_if false)` alone correctly remains buildable: test `enabled_if`
governs running, while `build_if` governs building. See the
[test reference](https://dune.readthedocs.io/en/stable/reference/dune/test.html)
and [executable reference](https://dune.readthedocs.io/en/stable/reference/dune/executable.html).

Correction: distinguish an absent field from a structured condition; evaluate
the supported Boolean tree or preserve a located context obligation. Apply
the appropriate availability field to the actual owning stanza, including the
different test run/build semantics. Unknown context must not imply availability.

**P1 — Module-set flattening still invents exports and host ownership.**

`_dune_ordered_modules` at `src/census.py:373–395` loses set structure,
ignores subtraction without `:standard`, and treats an explicitly empty field
as the default set. With `public.ml` and `hidden.ml` pinned in an unwrapped
library, the independent controls observe:

| `modules` expression | Required exports | Observed roots |
| --- | --- | --- |
| `Public` | `Public` | `Public` — correct |
| `:standard \ Hidden` | `Public` | `Public` — correct |
| `(:standard \ Hidden)` | `Public` | `Public` — correct |
| `Public Hidden \ Hidden` | `Public` | `Public`, `Hidden` |
| empty field / `()` | none | `Public`, `Hidden` |
| `:standard \ (:standard \ Hidden)` | `Hidden` | `Public` |

These expected sets follow the structural subtraction and concatenation rules
in [Dune's ordered-set language](https://dune.readthedocs.io/en/stable/reference/ordered-set-language.html).
The false-positive roots resolve their calls at `8:33` and produce measured
rows with no obligations. The nested subtraction also falsely withholds the
included `Hidden` module. The checker accepts all emitted rows.

Two further effective-ownership controls fail. An unwrapped library containing
`(modules Public Hidden) (private_modules Hidden)` exposes both roots to a
separate consumer. A library host named `host` with
`(modules :standard \ Host)` still supplies its dependencies to the expressly
excluded physical `host.ml`, because lines 477–483 erase the module set and
fall back to the stanza name. The paired included host and public module work.
Dune documents private modules as inaccessible outside their library in its
[library reference](https://dune.readthedocs.io/en/stable/reference/dune/library.html).

Correction: evaluate module sets structurally, distinguish absence from an
empty set, account for private exports, and use the same effective-set rule for
host membership. Unsupported constructs must remain obligations. Text in a
stanza is not an effective-export certificate.

**P1 — Obligations still depend on call spelling and miss equivalent external routes.**

The new predicate at `src/census.py:875–899` accepts an unresolved call only
when its callee has a capitalized dotted root, or a visible open has a
capitalized multi-component target. It never follows a single-component open
to its declaration or establishes the origin of an unqualified value call.
The checker repeats this predicate at `src/check.py:51–71`.

Each host below has a missing `cabol.fake` dependency. Every listed call remains
`unresolved`, but its row is measured with zero dependencies:

| Host form | Call span | Recorded callee |
| --- | --- | --- |
| `open Cabol_fake; ... compile_source "x"` | `24:42` | `compile_source` |
| `module P = Cabol_fake.Pascard; open P; ...` | `45:63` | `compile_source` |
| `let open Cabol_fake in compile_source "x"` | `31:49` | `compile_source` |
| bind `Cabol_fake.Pascard.compile_source` to `compile`, then call it | `56:67` | `compile` |
| `(Cabol_fake.Pascard.compile_source : string -> string) "x"` | `8:66` | `<expression>` |
| `Cabol_fake.Pascard.compile_source @@ "x"` | `8:48` | `@@` |
| `"x" |> Cabol_fake.Pascard.compile_source` | `8:48` | `\|>` |
| `include Cabol_fake.Pascard; ... compile_source "x"` | `35:53` | `compile_source` |
| conditional expression selecting the external callee, then applied | `8:76` | `<conditional>` |

Full fixture bytes, exact occurrence IDs, module/value facts, rows and spans
are retained in `observations.json`. In contrast, direct qualification, direct
module aliases, multi-component top-level opens, multi-component `let open`,
and multi-component `M.(...)` now receive exact obligations. Their recognized
unresolved calls block measured closure correctly.

The independent 48-host validator invocation returns `[]`, including all nine
missing-obligation rows. Fresh facts do not rescue coverage because
`check.py:280–283` imports `census.ocaml_facts`, including the producer's Dune
and lexical decisions, then applies the same incomplete spelling predicate.
False-positive ownership from the first two findings also disappears from the
required set before obligation comparison starts.

Correction: derive required obligations from the complete declaration, open,
value-origin and application context, with explicit located obligations for
unsupported call forms. Independently reconstruct the required set from pinned
evidence. Repeating the producer's resolution label and capitalization test
cannot establish complete coverage.

**P1 — Non-OCaml rows bypass the new exact-content and coverage checks.**

`validate_ownership_obligations` enumerates rows only through `fresh_facts`
(`src/check.py:105–115`). `ocaml_facts` includes only `.ml` and `.mli` hosts.
A candidate documentation, Dune, grammar or Pascal row therefore never reaches
the new exact obligation checks. The older row checks validate field presence,
row/host strings and source hash/length; the older occurrence check establishes
only that a referenced call is unresolved somewhere.

A separate two-row fixture proves this gap. The pinned OCaml row has
`call:host.ml:8:45`; the pinned `notes.md` has no OCaml call. The probe copies
the call's dependency onto the documentation row, changes its row/host and
source reference/hash/length to `notes.md`, uses span `0:1`, and empties
`owner`, `work_package`, and `question`. The dependency still names the other
host's occurrence. The new validator plus the exact source-extracted older
ownership checks accept it:

| Input | Ownership-check errors |
| --- | --- |
| Original two rows | none |
| Forged extra cross-host dependency on `notes.md` | none |
| Same empty-owner forgery on the OCaml row | rejected |

The extracted statements are exactly `check.py:168–197` and `308–313`. This
is a bounded function/fragment experiment, not a full public-checker forgery
result. Static inspection confirms the full checker calls the new validator
and retains these older checks. No full checker ran.

Correction: enumerate the expected obligation set for the complete pinned row
denominator, including an empty set where no call obligation is justified.
Reject every supplied dependency outside that set. Check host, occurrence,
span and all content for every row, not only hosts returned by the OCaml pass.

**Accepted controls, test limitations and products**

The R15 focused controls plus the four R16 methods pass: 24 methods, including
all fifteen compiler-libs lexical fixtures. Local structures, aliases, lexical
shadows and same-name aliases retain their assertions. Independent exact and
near public-library identities, missing libraries, distinct ambiguous
declarations, same internal/public identity, owned opens and local aliases
behave as expected.

For recognized OCaml obligations, 22 separate negative inputs are rejected:
omission, extra identity, duplicate, cross-host substitution, measured closure
with and without the dependency, each identity/content field, source kind,
reference, hash, length, in-bounds wrong span and out-of-bounds span. A valid
emitted open obligation passes. This is a real improvement over R15, limited
by the missing required set and skipped rows above.

Three final census regression methods were replayed against the exact red
revision's `src/census.py`, loaded from `git show` in memory. All three fail:
excluded-module ownership, duplicate internal/public identity, and missing
multi-component-open obligation. The final tests are unchanged from the
fixture-correction commit. The disabled-library half of the first test is
weak: it calls `Disabled.compile_source` although the declared wrapped library
is `disabled_lib`. That call is unresolved even in the red implementation.
The independent `Literal_false.Public` fixture tests the actual wrapper and
confirms the literal-false fix. Add a correctly named paired test in the next
package; do not rely on the existing mismatched-root assertion.

The first adversarial batch reached its 60-second bound while repeating the
field checks across all hosts. Preserve it as an incomplete run. The completed
follow-up keeps the same source probes but limits the separate field checks to
their two required OCaml hosts; it exits 0 in 41.538 seconds. Its exit 0 records
observations, not ownership acceptance. It prints 23 mismatches, one of which
is an incorrect review expectation: `test enabled_if false` does not disable
building. That expectation is explicitly retracted. The supplemental eight-case
probe includes the correct run-disabled positive control, separate executable
and test build-disabled negatives, an excluded/included library host pair,
the documented OS condition, and a private/public export pair. No Dune build
was run; these are pinned-source analyzer controls, checked against Dune's
documented semantics. No performance finding is inferred from timings.

A single bounded `finite_source_products` call compares decoded bytes, lengths
and SHA-256 with the frozen R13 bundle. All nineteen match:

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

This preserves R13's independently checked values; it is not new independent
OCaml execution or general evaluator acceptance. Earlier source/value,
interface/export, consumer, assertion, runtime, publication, installed-client,
mutation and sealed-reproduction obligations remain open.

**Commands and retained evidence**

Commands ran from `/tmp/pascard-baseline-r4-work`. Python commands use
`python3 -B /tmp/pascard-r16-independent-review/bounded.py SECONDS LOG COMMAND...`.
The wrapper imposes a wall-clock bound and terminates only its own child process
group. Scratch Git commands have ten-second bounds. The inspector already
existed; no build ran. Make targets were not used because their available
recipes rebuild or invoke broader gates outside this review's authorization.

| Command after the wrapper | Bound | Result |
| --- | ---: | --- |
| `python3 -B -m unittest -v` with the focused arguments below | 45 s | exit 0; 24 tests, 14.965 s test time; 15.365 s elapsed |
| `python3 -B -u /tmp/pascard-r16-independent-review/adversarial_probe.py` (initial preserved version) | 60 s | exit 124; incomplete, 60.098 s |
| `python3 -B -u /tmp/pascard-r16-independent-review/adversarial_probe.py` (completed version) | 60 s | exit 0; 48 source cases and 22 negative field controls; 41.538 s |
| `python3 -B -u /tmp/pascard-r16-independent-review/non_ocaml_checker_probe.py` | 30 s | exit 0; three recorded cases; 2.553 s |
| `python3 -B -u /tmp/pascard-r16-independent-review/dune_context_probe.py` | 30 s | exit 0; eight recorded cases; 9.322 s |
| `python3 -B -u /tmp/pascard-r16-independent-review/red_probe.py` | 30 s | exit 1; three expected red failures; 7.092 s |
| `python3 -B -u /tmp/pascard-r14-independent-review/products_probe.py` | 60 s | exit 0; nineteen unchanged products; 53.176 s |
| `git diff --check e59108e c2dc115` | read-only Git check | exit 0 |

The focused arguments are the exact thirteen R9 methods printed in the R15
report's focused command, followed by `tests.test_lexical_scope`,
`tests.test_r15_corrections`, and `tests.test_r16_corrections`.
`focused.log` retains the complete command as a JSON argument array and each
method's result.

Evidence is retained in `/tmp/pascard-r16-independent-review/`:

| File | SHA-256 |
| --- | --- |
| `bounded.py` | `cee6ae0321f145aaf4fe1bc993f70a41b0c84c326c65297f6bb1a15b03d3bf4b` |
| `focused.log` | `5a955f9843b0741970825b761d7b2b10ada36debb1a5e31f97eee729156705be` |
| `adversarial_probe_timeout.py` | `2579868a31e66bab97055284bce05cfce4f8b5916b400ed0a50a9f7c1ebee514` |
| `adversarial-timeout.log` | `7c7b9e92adbd05a6beac438c83f7728dfedfe772fcbaad47c8f39a4a6d0819f4` |
| `adversarial_probe.py` | `8c511a018961452599f75244ec8d67ea00c629b526c7e38c8e1bc3b7cc7b2219` |
| `adversarial.log` | `0d2fc5f5411d8cc1d221fdb1b703e9bb3762e94d9329eafa7ff98f931aa47875` |
| `observations.json` | `cd0e7001bb003958d2182013a8edeea01b4b9e3b157bd4abb1d61144d408dd97` |
| `non_ocaml_checker_probe.py` | `8d49f304ee8bbc9ab3ed043dbe924ccb632de4749ada8964dda108c9ab48b408` |
| `non-ocaml-checker.log` | `fc52850eded2c65c486a23d025fd53b489adcf48a11d9c991d0312d5225d45a4` |
| `dune_context_probe.py` | `9afe7135f96403d2db902f5eb5ba82564ef2fd7b20ff972f9c081d6360aaca25` |
| `dune-context.log` | `bc06b60dcb874a4129312cc3cc6fa81075f03d6e4e76fa9ab65ea765824e5ad0` |
| `red_probe.py` | `e60f62777fb21c4dc6f75d0fccd03dff2cd74f978bdb172f666b6a99d56232c7` |
| `red.log` | `19ae37175b892ff293372fb0dc3df7487c9b7928f233638764e2be46aa6ecc0f` |
| `products-unchanged.log` | `66013f942e94de8e4f330ca23b246556f591f4d1977cc845d4772249be5a4063` |
| `/tmp/pascard-r14-independent-review/products_probe.py` | `6d69307ca2b60f05ff898f44297ccde41c59e9b34a8b657ca81d5d3eb682c3e2` |

The smallest next package is structural, conservative effective Dune ownership
plus complete source-derived call obligations and validation over every pinned
row. Add the paired failures above before fixing them. Preserve the accepted
identity, lexical and product controls, freeze a new immutable commit, and
request fresh review. A passing broad checker must not replace these failing
small controls.

No full checker, full census generation, mutation gate, determinism, refreeze,
Dune build, corpus or integration gate ran. Only this report is committed in
the controller repository. The pre-existing migration-ledger change is
preserved at its recorded hash and is not staged. The candidate remains clean
at the same commit/tree. The frozen bundle is unchanged. Nothing was pushed.
