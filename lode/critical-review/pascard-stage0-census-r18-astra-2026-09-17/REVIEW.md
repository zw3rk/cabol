**REJECT — R18 still loses required call obligations, invents external origins,
and authenticates inaccessible Dune exports. Its new checker cannot reconstruct
ordinary declared-library calls.**

All 33 focused tests pass. All nineteen finite product byte sequences, lengths,
and hashes match R13. The independent seven-row coverage control passes and
all eighteen malformed or misplaced dependency controls reject. These useful
results do not close the structural evidence defects below.

Keep R18 outside full inventory/checker, mutation, determinism, refreeze,
corpus, integration, and heavyweight build gates. The previously reported
30-second R9 checker timeout remains inconclusive; this review neither reran
that checker nor treated the timeout as evidence of correctness.

Reviewed against the locked five-language migration goal, Phase 8 design
authority, `STAGE0-WORK-ORDERS.md`, the baseline census contract in
`IMPLEMENTATION-WORK-ORDERS.md`, and the R17 Astra report. Global and project
agent instructions were read. No applicable `CONTEXT.md` was found along the
candidate or report paths. The candidate was not changed.

**Identity and scope**

| Item | Identity |
| --- | --- |
| Candidate / branch | `/tmp/pascard-baseline-r4-work` / `master` |
| R18 candidate | `28b392985fd2d7c23eb04a0c925404fee6aa27e5` |
| R18 tree | `d749548e3d1db255d78d750431a3af96ab2e1a3b` |
| Red commit | `2817511` |
| R17 base | `5557231e9a1e8fde13441a85d9b27ad3c6e5d94c` |
| Pinned CABOL source | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Controller at initial identity check | `a7803fbae69427779a1bf48cf2698c1f50b27bab` |
| Controller before report | `8d1a8dfb82d0b326abf807cf0bb3d0c6e248e2f9` |
| `src/census.py` SHA-256 | `5acb54e07373275f0689bdef65e2bc6b2c86f6af3ba8ff120a6d776703b28e60` |
| `src/check.py` SHA-256 | `fc6ce9009d1387d0100ceab61cc44e44c75a3b151249061535166e35d35ee914` |
| `src/ocaml_inventory.ml` SHA-256 | `267c5888a082f7f2fbe0e230b961c190e191fb6c7a7a52171b9b1d02b140cf41` |
| `src/source_replay.py` SHA-256 | `1186fef0e17758bfc6febf1ca8697677b48e494a1a65ddcdef2d8f48966cadee` |
| Existing inspector SHA-256 | `629a2cb554f213184bbc381e9dc2f3b660a1b2c91fdf144bf212fa3fed154d95` |
| Frozen R13 bundle SHA-256 | `dccbcb2d6260e4ec36455872619e27cc35df6e00f14f24639e4d883815d8cc8a` |
| Protected ledger SHA-256 | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

There are exactly two commits after R17. The diff contains four source files
and `tests/test_r18_corrections.py`. `git diff --check 5557231 HEAD` passes.
The candidate remains clean at the same commit and tree. A scratch inspector
built from the exact candidate source with OCaml 5.3.0 produces byte-identical
wire output to the existing executable for 130 tiny OCaml files from the
retained and new fixtures. This is a bounded inspector check, not a full
inventory or a sealed reproduction gate.

**P1 — The checker reconstruction is broken and does not supply independent
ownership evidence.**

`src/check.py:140` captures a library stanza with
`r"\(library\s+([^)]*)\)"`. For an ordinary `(library (name lib) ...)`, it
stops at the closing parenthesis of `(name lib)`. It loses the remaining
fields, including public identity, wrapping, module sets, private modules,
and conditions. The checker also searches every `(libraries ...)` substring
in a host's Dune text, without establishing stanza ownership or excluding
comments and action strings.

There is a direct runtime failure before these decisions can be trusted:
line 161 overwrites the `modules` dictionary with a regular-expression match
(normally `None`). Line 173 then calls `modules.get`. In the new Dune batch,
fourteen of sixteen hosts raise:

```text
AttributeError: 'NoneType' object has no attribute 'get'
```

Every one of the thirteen retained R17 Dune hosts also raises when checked
individually. The public checker catches reconstruction exceptions at lines
593–594 and records an error; this is not an accepted result. A correct public
module control fails along with disabled/private/excluded controls. Quoting
the library name avoids the matching-library branch but then the checker
rejects the producer's valid ownership because it does not decode the name.

There are independent failures without any declared library:

- For `module P = Cabol_fake.Pascard; P.compile_source "x"`, the producer
  correctly leaves an exact dependency open at `38:58`. The checker changes
  it to `Cabol_fake.Pascard.compile_source` with `scoped-module-alias`
  resolution, without proving external ownership. Its ownership validator
  rejects the correct row and accepts a forged measured row with no
  dependency. Lines 177 and 186 treat an alias spelling as a certificate.
- A later local `module P` does not shadow the first alias in the checker.
  The `module_shadow` control resolves `P.compile` at `78:91` to the earlier
  `Cabol_fake.Pascard.compile`. `target_for` selects the first visible row,
  rather than the binding in force at the use.
- The checker hard-codes `expression` for non-identifier callees at line 182;
  the producer emits `unresolved`. A match call at `8:93` therefore fails the
  public comparison at lines 491–492. Its required dependency also fails the
  later rule at lines 509–514, which permits only `unresolved` calls. That
  rule also rejects the dependencies now emitted for forwarded local-module
  values.
- The checker discards callback records at lines 120–125. In a pure local
  `map (fun x -> x) [1]`, the producer records the callback at `30:42` and the
  checker emits `[]`. The public comparison at line 495 rejects it.

These are actual tiny `_checker_facts` calls and comparisons with the fields
used by `main`; no full public-checker run is claimed. `wire.json` retains the
facts and `wire.log` the exact differences.

Removing the producer import does not establish independent semantics. The
checker still uses the same incomplete wire structure and repeats the
producer's origin heuristic (`src/check.py:194–268` versus
`src/census.py:987–1068`). The following source mistakes survive both
reconstructions and the exact ownership-set validator. A syntax wire format
can be shared; the required declaration, scope, export, and origin decisions
must be reconstructed correctly and independently.

**P1 — Call origins and lexical visibility are still incomplete.**

The two original R17 single-component alias failures are unchanged. Both
`module P = Cabol_fake; open P` and the corresponding `include P` produce
measured rows with zero dependencies for `compile_source "x"` at `37:55`
and `40:58`. Both are accepted by the ownership validator using genuinely
fresh checker facts. The alias traversal still stops at an undeclared
one-component external target.

New fixtures show further missing obligations:

| Source form | Application span | Producer result | Fresh ownership check |
| --- | --- | --- | --- |
| External `compile`, then nonrecursive `let compile = compile`, then call | `78:89` | measured, zero dependencies | accepts |
| `let Some compile = Some Cabol_fake.Pascard.compile_source`, then call | `66:77` | measured, zero dependencies | accepts |
| Record pattern extracts external `compile`, then call | `113:124` | measured, zero dependencies | accepts |
| Match binds an external function as `Some compile`, then calls it | `74:85` | measured, zero dependencies | accepts |
| `let f () = Cabol_fake.Pascard.compile_source`, then `(f ()) "x"` | outer `53:63`; inner `53:59` | measured, zero dependencies | accepts |

The same-name value case identifies a concrete visibility error.
`emit_value_binding` uses the end of the pattern as `visible_start`
(`src/ocaml_inventory.ml:264`). Thus a nonrecursive binding is already visible
inside its own RHS. Origin lookup selects itself and the cycle guard returns
false. The earlier external declaration is lost. OCaml's nonrecursive `let`
evaluates the RHS before extending the environment; see the
[OCaml expression reference](https://ocaml.org/manual/5.3/expr.html).

The inverse errors create external-call obligations for local functions:

| Source form | Incorrect obligation span |
| --- | --- |
| Pure `module P = struct let compile x = x end; P.compile "x"` | `48:61` |
| Local outer `compile`, closed inner external `compile`, then outer call | `87:98` |
| Tuple `(external_compile, local)` stores external and identity functions; call `local` | `86:95` |
| Record has separate external and local fields; call `c.local` | `169:180` |
| Local module exports external `compile`, then shadows it with an identity function | `96:109` |

All five source-derived rows pass the ownership validator with fresh checker
facts. A function parameter named `compile` also inherits an outer external
origin; the parameter is not bound in the origin environment. A dynamic
parameter may need its own precise obligation, but the shadowed outer binding
does not prove that origin.

The evidence model explains these paired failures:

- `Pexp_let` does not establish the body's scope before emitting its local
  bindings (`ocaml_inventory.ml:309`). The closed inner binding above
  receives `scope_end = 4611686018427387903`, so it leaks into later code.
- Tuple binders receive the same full RHS tree and the same value ID. The
  two components are not projected. Record fields similarly use any external
  reference in the record rather than the selected field.
- The pattern emitter handles only variables, aliases, tuples, constraints,
  and lazy patterns. Constructor, record, function-parameter, and case
  bindings do not get the required value origins.
- Functions remain opaque `lambda`; match/try trees omit case patterns and
  guards; application trees omit the structural function child
  (`ocaml_inventory.ml:76–132`). Unsupported cases still disappear instead of
  becoming precise unresolved obligations.
- The expanded `local-module` path ultimately treats every capitalized dotted
  variable in a callee tree as external (`census.py:1063`). A local module's
  name cannot prove its selected value's origin.

The R17 alias-chain, tuple-external, direct match/try, record-external, and
direct local-forwarding examples now emit dependencies. Direct local value
shadowing, a local declaration after a closed scope, and an open followed by a
local value also pass. These successes are bounded: pure local modules now
regress, and projection/scope variants still fail.

**P1 — Literal text still fabricates a structural reference.**

This source has no external reference:

```ocaml
let echo x = x
let x = echo "span(0,1,variable(Cabol_fake.Pascard.compile_source))"
```

The application at `23:83` becomes an open external-call dependency. The fresh
checker requires the same fabricated dependency. Removing it is rejected.
The retained application tree labels the content as a string literal.

Both origin readers still regex-search serialized text, then compare the
position of the last `span(` and `literal(` substring. The literal's own
`span(` defeats that filter (`census.py:975–984`; `check.py:200–206`). The
original `"variable(...)"` control now passes, but adding ordinary literal
characters recreates the bug. Decode structural nodes and inspect node kinds;
do not search their string payloads for wire-format syntax.

**P1 — Dune export and context evidence remains unsound.**

The new sixteen-host source fixture pins `(lang dune 3.13)`. These producer
rows remain measured with no ownership dependency:

| Library configuration | Incorrectly authenticated call | Span |
| --- | --- | --- |
| Default modules, `(private_modules Hidden)` | `Default_private_lib.Hidden.compile_source` | `8:53` |
| Default modules; no `not_present.ml` | `Default_missing_lib.Not_present.compile_source` | `8:58` |
| `(enabled_if (not (= %{profile} false)))` | `Boolean_unknown_lib.Public.compile_source` | `8:53` |
| `(enabled_if (not (= prefix-%{profile} known)))` | `Boolean_prefix_lib.Public.compile_source` | `8:52` |
| Explicit wrapper exports only `Public` | `Explicit_wrapper_interface_lib.Hidden.compile_source` | `8:64` |

`census.py:482–489` computes the selected public modules, then lines 495–496
discard that result when the `modules` field is absent and grant the entire
wrapper root. The same prefix resolution also ignores explicit wrapper
interfaces. In the last fixture the wrapper source is exactly
`module Public = Public`; `Hidden` is not exported. Dune permits explicit
wrapper modules to choose exports, and its module/private fields determine
membership and visibility. These are documented in the
[Dune library reference](https://dune.readthedocs.io/en/stable/reference/dune/library.html).

The unknown condition from R17 is unchanged. `census.py:375–378` compares a
template as literal text when either operand is `true` or `false`. It also
checks only templates beginning with `%{`, missing embedded variables. The
negation then grants ownership without a pinned context. Dune comparisons
operate on templates, as specified by its
[Boolean language](https://dune.readthedocs.io/en/stable/reference/boolean-language.html).
These observations establish missing context evidence; no claim is made that
every variable is legal in every Dune version and stanza. Unsupported or
invalid contexts must also withhold ownership.

The original quoted Boolean, quoted subtraction/private fields, explicit
wrapped private/excluded/empty sets, unsupported ordered-set include, default
library host modules, and valid public/default-unwrapped controls now behave
conservatively in the producer. New host-excluded, host-disabled, comment, and
action-string controls also withhold ownership.

An actual `(include host.inc)` is not expanded by either implementation.
The included test stanza receives an exact open dependency instead of false
measured closure. That is conservative for this bounded review; it is not
proof of included-host ownership. The include file is part of the Dune source
context, per the [Dune include reference](https://dune.readthedocs.io/en/stable/reference/dune/include.html).

The independent checker could not validate the normal matched-library cases
because of its reconstruction exception. Do not label those cases accepted
by the checker. The source/call failures above do demonstrate producer/checker
agreement on wrong obligation sets.

**Test quality and retained protections**

The 20 lexical/R15–R18 tests and thirteen selected R9 source tests pass. The
lexical test includes fifteen compiler-libs fixtures. R15–R17 tests are
unchanged in this range. R18 tests are not unchanged from red to green:
the first assertion changes from `>= 8` dependencies to `== 5`, and a fifth
test is added. The first fixture has only five applications, so the original
count is not a valid completeness oracle. Its module-alias/open setup is never
exercised by an unqualified call. The test must assert exact obligations for
separate positive and negative constructs.

Against the exact red Python sources and a scratch-built red inspector,
three of the original four R18 methods fail; the alleged independent-checker
test already passes. All checker assertions in that file use producer
`ocaml_facts`. None calls `_checker_facts`. The shadowing test does not invoke
its shadowing parameter, and its later `compile` still denotes the external
outer binding. It does not test the scope-leak counterexample above. The test
named for default modules does not exercise a default module set.

The independent non-OCaml control uses `_checker_facts` for fresh OCaml facts.
Its seven rows cover OCaml, Markdown, Dune, grammar, lexer, Pascal, and an empty
interface. All original rows pass. All eighteen negatives reject: misplaced
cross-host dependencies with false content, false open status for an expected
empty set, and malformed dependency entries on each of the six other rows.
R16's recognized-call coverage/content protections also remain passing.

**Nineteen retained products**

`finite_source_products` was bounded and compared decoded bytes, lengths, and
SHA-256 values against `/tmp/pascard-r13-candidate-final.json`. All nineteen
match. This preserves the accepted finite outputs; it does not qualify a new
runtime, full census, receipt, assertion, or installed-client result.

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

**Commands and evidence**

Evidence is retained in `/tmp/pascard-r18-independent-review/`. Probes record
complete facts, rows, fixture sources or retained fixture pins, exact spans,
checker exceptions, and validator errors. Probe exit 0 means observations
were retained, not that the candidate satisfied their semantic expectations.

Commands used this prefix unless stated otherwise:

```text
python3 -B /tmp/pascard-r18-independent-review/bounded.py SECONDS LOG COMMAND...
```

The wrapper kills only its own child process group on timeout. No timeout
occurred in this review. Scratch Git operations have ten-second bounds.
The existing Make test/check targets rebuild or run broader gates, so the
authorized focused methods and tiny function-level controls were used.

| Command after prefix | Bound | Result / elapsed |
| --- | ---: | --- |
| `python3 -B -m unittest -v tests.test_lexical_scope tests.test_r15_corrections tests.test_r16_corrections tests.test_r17_corrections tests.test_r18_corrections` | 45 s | 20 pass; exit 0; 16.308 s |
| `python3 -B -m unittest -v` with arguments in `r9-focused-command.json` | 35 s | 13 pass; exit 0; 4.486 s |
| `python3 -B -u probe_initial.py retained` | 45 s | retained calls observed; checker exception on Dune; exit 1; 5.831 s |
| `python3 -B -u probe.py retained` | 45 s | 16 retained call hosts and 13 Dune hosts; per-host exceptions retained; exit 0; 12.292 s |
| `python3 -B -u probe.py calls` | 45 s | 20 source controls; exit 0; 3.478 s |
| `python3 -B -u probe.py dune` | 45 s | 16 Dune controls; exit 0; 14.308 s |
| `python3 -B -u wire_probe.py` | 20 s | five source/field comparisons; exit 0; 1.086 s |
| `python3 -B -u non_ocaml_checker_probe.py` | 30 s | seven original rows pass; 18 negatives reject; exit 0; 1.563 s |
| `python3 -B -u /tmp/pascard-r14-independent-review/products_probe.py` | 60 s | 19 unchanged products; exit 0; 38.997 s |
| `ocamlfind ocamlopt -package compiler-libs.common -linkpkg -o red/_build/ocaml_inventory red/src/ocaml_inventory.ml` | 20 s | exact red inspector builds; exit 0; 1.203 s |
| `python3 -B -m unittest -v tests.test_r18_corrections` in scratch `red/` | 25 s | three red failures, one pre-existing pass; exit 1; 2.785 s |
| Corresponding `ocamlfind ocamlopt` command for scratch `green/` | 20 s | exact candidate inspector builds; exit 0; 1.459 s |
| Both inspectors on the same 130 tiny fixture files, Python subprocess bounds | 10 s each | identical wire bytes; OCaml 5.3.0 |
| `git diff --check 5557231 HEAD` | read-only Git check | exit 0 |

Probe/script paths in this table are relative to the evidence directory;
the Python probes ran from the candidate directory. The inspector builds
used absolute scratch paths, preserved in their logs. `probe_initial.py`
preserves the script used before adding exception capture; `retained.log`
preserves its failure. The later probe changes only review code, never the
candidate.

| Evidence | SHA-256 |
| --- | --- |
| `probe.py` | `eb6c69decd542ee120ba3d5b8e53c44844a9afb9ef3dd3592320884f6526e7c6` |
| `calls.json` | `ae8f7ea3f29777b0a59264ff65a03086b3719786ffc5caf1c398372283d1ab9d` |
| `dune.json` | `a83c8ca2ed2b7b65cd0f6ded526eca621bc1a4187af4ebb2784e4248fbf16cf0` |
| `retained-new-calls.json` | `75141e8a87ccb2222e80977ff60c61c667ad6685bf4b59e62cbe2ba8b5aca1b8` |
| `retained-new-dune-valid.json` | `ca4e39da380d0470526257e8e25850e6d2ec9ec7b5d16839aae388c7f7f888b1` |
| `wire.json` | `b1c53120a984107f690aee1cb5aa1261620865da51461dfacf27f7f87f0f2d85` |
| `focused.log` | `584155c9d45ae67d0328fcd3725b6b930447891aa1b59b9ed5e0620f8d805370` |
| `r9-focused.log` | `a67093bba597c83cf08e341e20edfe1ac88dd0e863b420aa8b44d66b7d010f40` |
| `non-ocaml.log` | `efe1758475961d13ded6c1e98a0571c3358cc85e8ca47207f71f14464c98a95d` |
| `products.log` | `c1fa5c547a2abed95de5f50cf25caaa7fc2f98ba35a1bc90266160f29df3300b` |
| `red.log` | `a646d5992dcd5a319e30d84a4df90c957757e73d0fb2fbbacb2a52e10f5c7a46` |
| `inspector-comparison.json` | `d8031e06cd855cdffc1136114d6ce2db38909c5e694163e2ea0b4fe0aadf8f71` |
| `final_identity.json` | `95040331ffa00c34044e4b72b468b278ba99fc62b41da472b58fe4ce6a8a6d4d` |

`evidence_manifest.json` records hashes for every top-level evidence file,
the exact red/green inspector sources and binaries, and the product probe.

The next correction must first add these paired source controls to the real
checker reconstruction path. Preserve typed syntax, pattern projection,
declaration identity, source-order visibility, local scopes, and complete
callee children. Derive module exports and Dune contexts conservatively,
including default modules and explicit wrappers. Reconstruct the expected
obligation set independently before examining candidate rows. Align the wire
contract, callback records, and the public checker's resolution rules. Freeze
a clean candidate and request fresh review before broad gates.

No full inventory/checker, mutation gate, determinism, refreeze, corpus,
integration, or heavyweight Dune/Lean build ran. Only tiny inspectors were
compiled in scratch space. Only this report is committed. The pre-existing
migration-ledger change remains at the recorded hash and is not staged. The
candidate and frozen bundle are unchanged. Nothing was pushed.
