**REJECT — R17 fixes the reported R16 examples, but Dune ownership and complete call-obligation coverage still fail.**

All 28 focused tests pass. The earlier 48 source controls and eight additional
Dune controls pass. All nineteen finite product byte sequences, lengths and
hashes match R13. The checker now rejects the R16 non-OCaml forgery. These
corrections do not establish Stage 0 closure: small additional source fixtures
still produce false measured rows, and the checker accepts them.

Keep this candidate outside full census/checker, mutation, determinism,
refreeze, corpus and integration gates. The next correction must address the
structural evidence model and independent reconstruction, rather than add
another list of accepted call spellings.

Reviewed on 2026-09-17 against the locked five-language migration goal,
Phase 8 design authority, `STAGE0-WORK-ORDERS.md`, the baseline census contract
in `IMPLEMENTATION-WORK-ORDERS.md`, and the R16 Astra report. Global and
project agent instructions were read. No applicable `CONTEXT.md` was found
along the candidate or report paths. The candidate was not changed.

**Identity and scope**

| Item | Identity |
| --- | --- |
| Candidate / branch | `/tmp/pascard-baseline-r4-work` / `master` |
| R17 candidate | `5557231e9a1e8fde13441a85d9b27ad3c6e5d94c` |
| R17 tree | `4e04eb220147cbe4991ed5dfc6d185f3f5453e01` |
| R17 red | `619e1d8f9bf89f2d02d339e797498cfe8ee536d3` |
| R16 base | `c2dc11563bae305deacb37316b6838b06c1beca9` |
| Pinned CABOL source | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Controller before report | `78f53de5215f9bf4181fa3c60dbbb2ac36c6abe3` |
| `src/census.py` SHA-256 | `b24f71e42ac5d4345eae1f68c700a6d1ecf06d43f3866272878facebd8cfb5cb` |
| `src/check.py` SHA-256 | `ce5311e4397d16ea15e983de2a65aae0b75a31b6d26e0a227f2cb7f25741a843` |
| `src/ocaml_inventory.ml` SHA-256 | `c1fd17394ef49f4dd4536ebb7f10b816bbbabb8add8eb4a15f3e4f295386e7ee` |
| Existing inspector SHA-256 | `dc100c147bb88034b5d6b9e9f1d469213816d101b765966514c0048f17a828dc` |
| Frozen R13 bundle SHA-256 | `dccbcb2d6260e4ec36455872619e27cc35df6e00f14f24639e4d883815d8cc8a` |
| Protected ledger SHA-256 | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

There are exactly two commits after R16: the red test commit and R17's fix.
No unreported intermediate commit exists. The diff changes only the three
source files above and `tests/test_r17_corrections.py`. The tests are unchanged
between red and green. `git diff --check c2dc115 HEAD` passes. Both product
evaluators are unchanged. The candidate is clean at the same commit/tree
before and after review. This report accepts neither a new full census nor a
receipt/public-checker result.

**P1 — External calls still disappear from the required obligation set.**

The new implementation does not derive complete value origins or applications.
`src/ocaml_inventory.ml:62–119` emits opaque nodes for match, try, record and
field forms; application trees omit the structural function child.
`emit_value_binding` at lines 247–258 ignores non-variable patterns.
`src/census.py:949–1003` recognizes only selected origins, does not follow
value-alias chains, and stops when a one-component module alias has no local
parent. Its initial resolution filter also excludes a local module that
forwards an external value.

The following independent fixtures all have a missing `cabol.fake` dependency.
Every listed call has zero obligations and a measured row. The first seven
remain `unresolved`; the last is labeled `local-module`.

| Fixture / source form | Exact application span | Callee |
| --- | --- | --- |
| `single_alias_open`: `module P = Cabol_fake`, then `open P` and call | `37:55` | `compile_source` |
| `single_alias_include`: same alias, then `include P` and call | `40:58` | `compile_source` |
| `alias_chain`: external value → `compile` → `run`, then call | `74:81` | `run` |
| `tuple_alias`: `let compile, n = Cabol_fake.Pascard.compile_source, 0`, then call | `62:73` | `compile` |
| `match_callee`: match selects external function, then applies it | `8:93` | `<match>` |
| `try_callee`: try expression selects external function, then applies it | `8:72` | `<try>` |
| `record_field`: record stores external function, then `c.compile "x"` | `107:120` | `<field>` |
| `selected_local_module`: structure exports external value as `compile`, then `P.compile "x"` | `78:91` | `P.compile` |

For example, the match fixture is exactly:

```ocaml
let x = (match true with true -> Cabol_fake.Pascard.compile_source | false -> fun x -> x) "x"
```

Its callee evidence is only `span(8,89,node(match))`; its application evidence
is `span(8,93,application(<match>;=span(90,93,literal(string:x))))`.
Neither retains the external function. Source bytes, complete facts, rows,
and IDs such as `call:match_callee/host.ml:8:93` are retained in
`new-calls-observations.json`. Direct qualification and a single local value
alias correctly receive obligations. A local identity function and a local
structure remain valid controls.

Correction: retain the complete syntax and binder structure needed to locate
the callee, derive origins through declarations and patterns, and represent
unsupported/dynamic applications as precise obligations. A local module
classification does not prove the origin of each exported value.

**P1 — Quoted and unsupported Dune expressions still authenticate false ownership.**

`_dune_tokens` retains quotes in the token value (`src/census.py:301–308`).
The Boolean and ordered-set interpreters compare those raw tokens. Dune
strings represent their decoded contents, and quoted module names denote the
same names as corresponding atoms. [Dune lexical conventions](https://dune.readthedocs.io/en/stable/reference/lexical-conventions.html)
and [ordered-set language](https://dune.readthedocs.io/en/stable/reference/ordered-set-language.html).

The version-pinned scratch fixture contains `(lang dune 3.13)` and proves:

| Library field | Incorrect result |
| --- | --- |
| `(enabled_if (not (= "same" same)))` | False condition grants wrapper; `Quoted_boolean_lib.Public.compile_source` at `8:52` is measured without an obligation |
| `(wrapped false) (modules :standard \ "Hidden")` | Excluded `Hidden` remains exported; call at `8:33` is measured |
| `(wrapped false) (modules Public Hidden) (private_modules "Hidden")` | Private `Hidden` remains exported; call at `8:33` is measured |
| `(wrapped false) (modules :standard \ (:include ../excluded.sexp))` | `Hidden` remains exported although the pinned included file contains `("Hidden")`; call at `8:33` is measured |

The include failure does not require full support for Dune includes: an
unsupported set expression must withhold ownership and emit an obligation.
Instead, lines 410–427 interpret `:include` and its filename as ordinary set
members. Subtracting those invented members leaves the excluded module in the
export set. Dune documents module-set includes from version 3.13 in the
[library reference](https://dune.readthedocs.io/en/stable/reference/dune/library.html).

A second Boolean failure is `(not (= %{profile} false))`. Lines 372–375
compare the symbolic token directly to `false`, produce false, then negate it
to true. `Unknown_not_lib.Public.compile_source` at `8:49` is authenticated
without recording a profile. This is an unknown or unsupported compilation
context, not an unconditional source certificate. This observation does not
claim that every Dune version accepts this variable in a library condition.
Whether the context needs expansion or the configuration must be rejected,
it must not silently authenticate ownership. Dune comparisons operate on
templates, as specified by its [Boolean language](https://dune.readthedocs.io/en/stable/reference/boolean-language.html).

The original literal/nested Boolean controls, unknown OS condition, explicit
and nested subtraction, empty unwrapped module sets, build-disabled executable
and test, run-disabled test, excluded/included hosts, and exact internal/public
identities now pass. Those fixes remain accepted within these controls.

Correction: preserve token kind and decoded value, propagate unknown context
through operators, and reject unsupported set operations conservatively.

**P1 — A wrapper root still grants access to excluded and private members.**

`src/census.py:468–478` evaluates module/private sets only for unwrapped
libraries. Every available wrapped library receives its wrapper root, and
`resolve_scoped_longident` accepts any dotted identity beginning with that
root. The independent controls observe:

| Wrapped library field | Incorrectly authenticated call | Span |
| --- | --- | --- |
| `(modules Public Hidden) (private_modules Hidden)` | `Wrapped_private_lib.Hidden.compile_source "x"` | `8:53` |
| `(modules Public)` | `Wrapped_excluded_lib.Hidden.compile_source "x"` | `8:54` |
| `(modules)` | `Wrapped_empty_lib.Public.compile_source "x"` | `8:51` |

All are measured with no obligations. The paired public module resolves
correctly. Private modules must be inaccessible to a separate consumer, and
the module set determines membership. A wrapper name alone proves neither.
[Dune library reference](https://dune.readthedocs.io/en/stable/reference/dune/library.html).

There is also a conservative but incorrect default-set result. A directory
containing `host.ml` and `(library (name consumer) (libraries library_default_lib))`
owns `Host` by default. Lines 531–534 instead treat the library name as its
module set. `Library_default_lib.Public.compile_source` at `8:53` becomes an
unresolved open dependency. Adding explicit `(modules Host)` fixes this paired
control. The default unwrapped export control passes. A `rule` stanza whose
action string contains `(libraries ...)` correctly grants no host ownership.

Correction: authenticate the effective module/export path for wrapped and
unwrapped libraries, including private members, and apply the actual default
module set to the owning host stanza. Keep unsupported interfaces or generated
contexts as located obligations.

**P1 — Obligation origins ignore lexical shadows and even recognize text inside literals.**

The value-origin loop at `src/census.py:993–997` checks every earlier value with
the same name. It has no scope end, declaration visibility or shadow selection.
The open/include path also does not account for later local value declarations.
These controls each invent an external-call obligation:

| Fixture | Local call incorrectly assigned an external origin |
| --- | --- |
| External `compile`, then `let compile x = x` | `compile "x"` at `74:85` |
| External local `compile` in an earlier closed `let` scope; later local identity function | `compile "x"` at `87:98` |
| External open followed by local `compile_source` declaration | `compile_source "x"` at `70:88` |

An earlier external reference may need its own declaration/context obligation.
It is not evidence that the later shadowing local call targets that reference.
The original fifteen compiler-libs lexical fixtures still pass; they do not
test this new value-origin policy.

A fixture with no external reference at all is stronger:

```ocaml
let echo x = x
let x = echo "variable(Cabol_fake.Pascard.compile_source)"
```

The call at `23:73` becomes open with an ownership dependency. Its application
tree correctly labels the argument as `literal(string:...)`, but
`_tree_external_longidents` at lines 945–947 regex-searches the whole serialized
tree and reads `variable(...)` inside that literal as a reference. The checker
uses the same regex at `src/check.py:57–58` and requires the fabricated
obligation. All sixteen new call rows, including these false positives and the
false measured rows above, pass `validate_ownership_obligations` with `[]`.

Correction: derive declaration visibility and shadowing explicitly, and inspect
typed structural nodes. Literal contents must never create declaration or
call-origin facts.

**P1 — The checker still shares the producer's decisive semantic mistakes.**

`src/check.py:300–305` imports `census.ocaml_facts`, including its Dune and
lexical decisions. `_required_external_call` at lines 51–89 repeats the same
incomplete origin predicate. Both first discard any call whose shared
resolution label is not `unresolved`. Thus false wrapped ownership disappears
from the required set before exact comparison begins; opaque or unrecognized
calls also disappear; literal-text false positives become mandatory.

The new thirteen-host Dune batch and sixteen-host call batch each return no
ownership-check errors. These are actual source-derived function-level checks,
not a full public-checker run. Static inspection confirms the public checker
uses that same import and validator. Re-parsing pinned source with the same
resolver and predicate does not independently derive the required set.

The R16 row-coverage defect is fixed. A seven-row fixture covers a recognized
OCaml call, documentation, Dune, grammar, lexer, Pascal, and an empty `.mli`.
All original rows pass. All eighteen negatives are rejected: relocated
cross-host/empty-content dependencies, false open status on an expected empty
set, and malformed dependency items for each of the six other rows. The
separate prior 22 controls reject omitted, extra, duplicate, cross-host,
measured-status and every identity/content/source/span forgery for recognized
OCaml calls. The full checker also checks the pinned row denominator. These
coverage/content protections are useful but cannot repair a wrong expected set.

Correction: reconstruct source ownership, declaration visibility and required
obligations independently across the pinned denominator, including exact empty
sets. Share a strict syntax wire format if needed; do not share the semantic
decisions that this checker is supposed to verify.

**Accepted nine-call regression and product controls**

All nine previously missing external-call forms now produce one exact open
dependency. A separate assertion probe locates each complete application in
the original source bytes, checks its callee and application span, checks the
callee-expression span, and matches the dependency occurrence and evidence
span:

| Form | Application span | Callee |
| --- | --- | --- |
| Single-component open | `24:42` | `compile_source` |
| Multi-component module alias then open | `45:63` | `compile_source` |
| Single-component `let open` | `31:49` | `compile_source` |
| One value alias | `56:67` | `compile` |
| Typed callee | `8:66` | `<expression>` |
| Apply operator | `8:48` | `@@` |
| Pipe operator | `8:48` | `\|>` |
| Include | `35:53` | `compile_source` |
| Conditional callee | `8:76` | `<conditional>` |

The conditional/typed function context is retained in `callee_expression`;
apply/pipe external values are retained in the application arguments.
`spans.log` records the exact source slices. This success is limited to these
forms and does not cover the additional failures above.

All four R17 regression methods fail against the exact red Python sources and
a scratch-built red inspector. No candidate checkout was changed. An initial
mixed-version attempt used the R17 inspector with red Python: three methods
failed, and the fourth errored on the new INCLUDE record. That attempt is
preserved and excluded as proof for the fourth test. Rebuilding only the tiny
red inspector from `619e1d8` resolves the mismatch and yields four assertion
failures. The final R17 versions pass.

The condition regression combines every library with a build-disabled host,
so it does not independently test nested library conditions. The ordered-set
regression tests only explicit modules plus a private module. The independent
source probes provide the missing separate controls; the new failing forms
must become paired regressions before correction.

A bounded `finite_source_products` call checked all nineteen decoded byte
sequences, lengths and SHA-256 values against
`/tmp/pascard-r13-candidate-final.json`. Every product matches. Their exact
values are recorded below. This preserves the previously accepted product
bytes; it is not a new independent runtime/evaluator qualification. Earlier
source/value, interface, consumer, assertion, publication, installed-client,
mutation and sealed-reproduction obligations remain open.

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

**Commands and retained evidence**

Unless stated otherwise, commands ran from `/tmp/pascard-baseline-r4-work`.
Each Python probe used this exact prefix, with the bound and log in the table:

```text
python3 -B /tmp/pascard-r17-independent-review/bounded.py SECONDS LOG COMMAND...
```

The wrapper imposes a wall-clock bound and kills only its own child process
group on timeout. Scratch Git subprocesses have ten-second bounds. No timeout
occurred. Available Make test/check targets rebuild or run broader gates, so
the authorized focused methods and direct function probes were used instead.

| Command after prefix | Bound | Result / elapsed |
| --- | ---: | --- |
| `python3 -B -m unittest -v` with `focused_command.json` arguments | 45 s | 28 tests pass; exit 0, 37.020 s |
| `python3 -B -u /tmp/pascard-r17-independent-review/adversarial_probe.py` | 60 s | 48 source cases pass; 22 negatives reject; exit 0, 54.623 s |
| `python3 -B -u /tmp/pascard-r17-independent-review/dune_context_probe.py` | 30 s | eight corrected controls; exit 0, 3.863 s |
| `python3 -B -u /tmp/pascard-r17-independent-review/new_calls_probe.py` | 60 s | sixteen observations; validator accepts the failures above; exit 0, 5.069 s |
| `python3 -B -u /tmp/pascard-r17-independent-review/new_dune_probe.py` | 60 s | initial thirteen observations; exit 0, 4.629 s |
| `python3 -B -u /tmp/pascard-r17-independent-review/new_dune_valid_probe.py` | 30 s | adds explicit Dune 3.13 pin and quoted included set; same results; exit 0, 5.782 s |
| `python3 -B -u /tmp/pascard-r17-independent-review/non_ocaml_checker_probe.py` | 30 s | valid seven rows pass; all eighteen negatives reject; exit 0, 3.696 s |
| `python3 -B /tmp/pascard-r17-independent-review/span_probe.py` | 10 s | all nine exact span/context checks pass; exit 0, 0.660 s |
| `python3 -B -u /tmp/pascard-r14-independent-review/products_probe.py` | 90 s | all nineteen products unchanged; exit 0, 32.474 s |
| `python3 -B -u /tmp/pascard-r17-independent-review/red_probe.py` | 30 s | mixed-version attempt: three failures, one error; exit 1, 5.472 s |
| `ocamlfind ocamlopt -package compiler-libs.common -linkpkg -o _build/ocaml_inventory ocaml_inventory.ml` in scratch `red-inspector/` | 30 s | builds exact red inspector; exit 0, 2.188 s |
| `python3 -B -u /tmp/pascard-r17-independent-review/red_exact_probe.py` | 30 s | four expected red assertion failures; exit 1, 6.266 s |
| `git diff --check c2dc115 HEAD` | read-only Git check | exit 0 |

The focused arguments are the same thirteen R9 methods used in R16, followed
by `tests.test_lexical_scope`, `tests.test_r15_corrections`,
`tests.test_r16_corrections`, and `tests.test_r17_corrections`. Both
`focused_command.json` and `focused.log` preserve the exact argument array.
Adversarial probe exit 0 means that observations were retained, not that the
candidate passed those source expectations. Dune expectations were checked
against the linked official documentation; no Dune build ran.

Evidence is retained in `/tmp/pascard-r17-independent-review/`. The new source
fixtures also remain in the scratch Git repositories `new-calls-fixture/`,
`new-dune-valid-fixture/`, and `row-fixture/`. The observations retain complete
fixture sources where indicated, their pins, facts and emitted rows.

| File | SHA-256 |
| --- | --- |
| `adversarial.log` | `582b4d513faf0e56f3294150de5805f1d981604a8854b51e163dfeb7bbebf617` |
| `adversarial_probe.py` | `5634dc7adb7dc71494ea3bcb5e47ce89e5624dc49fb02f8be2ce4eebad5551f3` |
| `bounded.py` | `cee6ae0321f145aaf4fe1bc993f70a41b0c84c326c65297f6bb1a15b03d3bf4b` |
| `dune-context.log` | `fa68c36d56d956f4db06650994043ceb679fb0e7c7a6704bb8f45e989776b704` |
| `dune_context_probe.py` | `9afe7135f96403d2db902f5eb5ba82564ef2fd7b20ff972f9c081d6360aaca25` |
| `final_identity.json` | `87bc650dfbf1f8fa60b56b303f60f75cab5a0a34d35e6d3c3172db0efe42807a` |
| `focused.log` | `6b35cd2a4567bf2fc827369a35a4068f9f61bab342e854646a77e970824789a9` |
| `focused_command.json` | `e08044698267cddfc4ca409a70493e6d8b28bbddf1f31f37ab2b4a351453a5e7` |
| `initial_hashes.json` | `7565ac7a08b30bd9818130d70eb6b11e39e1b7c1e7dcf2169e2d9e230f81ad23` |
| `new-calls-observations.json` | `122c8b2b8518d2fb8f82b957554718cf93088a2b3a35fec54533558f9410c82e` |
| `new-calls.log` | `99b4358027bcc69301dfb0493dedfe10154feaf583990ee58b41bf5ea176380c` |
| `new-dune-observations.json` | `d844c1e14a862e6b3b5016a72a18bea695324203f0bb87a113366ac176dc12df` |
| `new-dune-valid-observations.json` | `66f18e6ffa47a7bc953f74f7e7f212c950cad4c90e794b25c55122149e64e72c` |
| `new-dune-valid.log` | `576f8a29f3e2cbe8134a9c3ec61265bfe547a136e00222f31e6bb96bd2844987` |
| `new-dune.log` | `da6eefb989455ec3be377c1d39c2aa6567947dd30d1ea46a80e0c37e68228fe6` |
| `new_calls_probe.py` | `178b4f78d428e3909ce44da737fdf7b05131d6e56536382e00431cd6ca1bd40b` |
| `new_dune_probe.py` | `72e1afeec6e037e7a796e1e2ba7760974d21af1cf071eae6630817230216a3ed` |
| `new_dune_valid_probe.py` | `b195203c19e5eb8c798332f4f65e2294d238a8d4b7cdfaa16ff7d3e36e03fd64` |
| `non-ocaml-checker.log` | `74b6aa03cd6fd2dc5a4f91ce6c39365305ed3bfbd94eaa8e22c1fa7d825a2efa` |
| `non_ocaml_checker_probe.py` | `f5727559b94bda6f9cc69ceefaf6ddc019b6bd6c762eb3749b0b32eb10191a7f` |
| `observations.json` | `3f3b0fa8aee75283e1f78f5be3d8b01ab60d61732913dc3643c771de9265aec0` |
| `products-unchanged.log` | `87f3701860fd30e7379e32393e405e96b86ecdbb4c7221696f0abd03bd63143e` |
| `red-exact.log` | `5ebe9caf92c2ea8f2fcda53d1b15eef78a62a30a4678ffde6c5273e1c3a8dc08` |
| `red-inspector-build.log` | `3abdbc53cfd4748063bb585bf4e952ab5d71952802703206f696c26e4ea56a2b` |
| `red.log` | `f7b0fcfa2c0a5f4955224d1194b2e1aff4620cfdc660dd33eaed8d5870e4c12b` |
| `red_exact_probe.py` | `d9914fb5826e93600f8eb8b690243162cda27ee69f9837396f6edecf7f6efe0a` |
| `red_probe.py` | `902c28a903bac2020ccde7d40e4ee7705b97334168dfa9a7f65dc6ad04b8e26a` |
| `span_probe.py` | `bee1ebc26c7904fa248053e98b20bc1cf1665c32612305160cde34204e62a3a9` |
| `spans.log` | `68a06b051e239704e9b5f5e21af4fd85240196441feba536d64b0d67b0cd58f3` |
| `red-inspector/ocaml_inventory.ml` | `25f1f0d691b37242352f62a94466a79762ea4f5b66e0b9e5ab43d20a76cadb3a` |
| `red-inspector/_build/ocaml_inventory` | `c6e551a0a38fd03566c462bf65579c680d26aa3c921427747f17ca1c14327601` |
| `/tmp/pascard-r14-independent-review/products_probe.py` | `6d69307ca2b60f05ff898f44297ccde41c59e9b34a8b657ca81d5d3eb682c3e2` |

The smallest next package is a structural source/ownership correction with
independent required-set reconstruction. Add the failures above before fixes;
preserve the accepted exact identities, prior lexical controls, all nine
call spans, non-OCaml coverage and nineteen products; freeze a clean candidate
and request fresh review. Unsupported contexts must have exact obligations.
Do not substitute a broad checker pass for these failing small controls.

No full inventory/checker, mutation gate, determinism, refreeze, corpus,
integration or heavyweight build ran. Only the old tiny inspector was compiled
in scratch space. Only this report is committed in the controller repository.
The pre-existing migration-ledger change is preserved at its recorded hash and
is not staged. The candidate and frozen bundle are unchanged. Nothing was
pushed.
