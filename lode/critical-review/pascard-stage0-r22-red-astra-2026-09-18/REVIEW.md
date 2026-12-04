**REJECT — P22 contains three authentic semantic failures, but it does not
meet the complete red-contract work order. Production ACLs remain closed.**

The three methods compile and execute valid OCaml before failing at the real
inventory producer. No missing API, import failure, invalid `let external`,
stale report or compiler setup failure explains these reds. This is useful
partial evidence. It is not acceptance of the required paired contract.

**Authority and immutable identity**

Reviewed the exact P22 section and common acceptance rules in
`lode/language-family/locked-surface-migration-2026-09-14/STAGE0-RED-CONTRACT-WORK-ORDERS-2026-09-18.md`,
SHA-256 `949b92fae02c18c6daabb157cc1c437f2507aa92f0f3a0c863c43f886159bcc5`.
Also read the R21 Astra report, applicable controller `AGENTS.md`, and current
project state documents. No applicable `CONTEXT.md` or further path-specific
agent file was found along the candidate, authority or report paths.

| Item | Identity |
| --- | --- |
| Candidate worktree | `/tmp/cabol-pascard-stage0-r22-luna` |
| Red commit | `a9fc712f92d174f3b2f4607d686f0cdcb4b5b364` |
| Exact parent/base | `a8ed8a5e8313ae2452e4574fbc7dab092a62ff4f` |
| Red tree | `061dd30a822a6e4bbbc83b8bd081b613439b47da` |
| Test SHA-256 | `77947506b22cebcaf55e0c74bcccbd0eb51316cbbe8c08159453ca2946608fd9` |

The diff changes only `Makefile` and adds `tests/test_r22_red_contract.py`:
276 added lines, no production change. `git diff --exit-code HEAD^ HEAD --
src` and `git diff --check HEAD^ HEAD` both exit 0. Candidate status is clean
before and after verification. The fresh inspector build used these exact
base sources; this is execution of the unchanged base implementation with the
red tests, not a run against a later green implementation.

| Production file | SHA-256, unchanged from the exact base |
| --- | --- |
| `src/census.py` | `2d13b6a023a319b723f9c9dcf1956ada26e1e406980cde584e6046826ba27323` |
| `src/check.py` | `7558731ff55bf7ee663e15f04332211fefed24b6241342611acfa0e6548ac67d` |
| `src/ocaml_inventory.ml` | `fc11d2e91635c598d7f9cc32eb93fd13b30922a377cf71023ebd7bbe6dbda90c` |
| `src/source_replay.py` | `5b3928012cf96de17dc4f500afd5f9e3463b12c8780a26484e0fab127f8dc5a5` |
| `src/checker_eval.py` | `a121967368f529beccd242575340ffe83bb9fd83c6f933c40e167ebee90e61b9` |

**P1 — Required pairs and retained R21 counterexamples are missing.**

The frozen registry has three aggregate entries. It does not enumerate the
required leaf cases and their two polarities. Against the entire P22 section:

| Required family | Authored evidence | Acceptance gap |
| --- | --- | --- |
| Tuple, option, record, case, guard, constructor-tuple and alias destructuring | One combined host with external bindings and tuple alias; separate external unit compiles and links | No corresponding local-function application for each form. `local1` is bound but never called. Plain unguarded case and direct/nested destructuring regressions from R21 are not independently exercised. |
| Unresolved arrays and function arguments without erased origins | External array alias call; uncalled `passthrough fn` definition | No local-array pair or external actual passed through an unresolved function application. The never-invoked `fn "argument"` exclusion cannot establish preservation of external argument origins. R21's local `fst` selecting the external second component is absent. |
| Literal framing, exact OCaml bytes, independent byte spans | External record projection with `note = "("`; native runner writes `ff` | No local-record framing pair. No product decoder comparison with native bytes. No non-ASCII host or independent numeric span oracle in the contract. |
| `.mli` lexical scope, nested signatures, explicit wrapper views, every module path component | Valid `include sig`, ordinary nested signature export, local nested module alias; `pkg.ml` reexports `Public` | No interface comment/attribute or module-type leakage cases; no nested signature restriction; no wrapper implementation/interface that hides a selected module; no same-named wrapper value or source-free wrapper control. Opposite outer/inner and intermediate-module identity cases are absent. |
| Dune package/interface ownership disagreements from R21 | Deliberate `cabol_fake`/`Helper` module-set mismatch; one `(wrapped true)` package | None of the four named disagreements: embedded `%{profile}`, `(wrapped "false")`, `(wrapped auto)`, `(enabled_if "true")`. Valid/refused context outcomes are not separated. The retained field-lambda producer/checker disagreement is also absent. |
| Supported non-OCaml and valid nonrecursive controls | One `README.txt` producer check and ordinary module alias | README check is unreachable on this base and never checked independently. The seven retained non-OCaml controls and valid nonrecursive binding-group polarities from R21 are not retained by this focused contract. A module alias alone does not replace those binding-group controls. |

For compiler-invalid host uses of otherwise valid restricted interfaces, retain
the real native rejection as a negative; do not relabel the host as a valid
positive. R21 already distinguishes those outcomes. This red package does not
yet encode them.

**P1 — The `ff` assertion does not reach either production byte decoder.**

At test lines 149–183, `"\\255"` exists in `cabol_fake.ml`. The additional
runner calls that unit and writes the result. Its output is genuinely byte
`ff`, and the assertion passes. However, both `ocaml_facts` and `_checker_facts`
are invoked with only `["host.ml"]`; the declared `cabol_fake` library selects
`helper`, not the byte-bearing unit. Neither production expression decoder is
asked to recover that `ff` payload, and no decoded product is compared with the
native result. Repairing only the framing exception would leave this known
R21 byte-decoder error undetected by the test.

All three host sources are ASCII. Helpers at lines 65–82 slice Python strings
with compiler byte offsets and reduce evidence to sets of source snippets.
The later byte-slice check uses the returned span, rather than independently
computing its expected start and end. There is no UTF-8 prefix or repeated
identical call to test byte-offset and occurrence-identity correctness. The
review independently computed the numeric spans below from fixture bytes;
that review observation does not add the missing contract assertion.

**P1 — First failures hide the remaining leaf outcomes and evidence.**

The destructuring method fails at line 134 before checker-set equality, the
`fn` exclusion and validation. The interface method fails at line 263 before
checker-set equality, validation and the README control. The literal method
fails at line 191 before either exact-set assertion, span assertion or
validation. Each method obtains fresh checker facts, but none reaches its
checker-set assertion on this base.

The ordinary focused command prints only three aggregate failures. The
registry is a tuple of descriptions; it does not retain compiler exits or
streams, fixture pins, producer/checker sets, or per-leaf outcomes. Native
compile streams are captured and discarded, and `finally` deletes each
fixture. This contradicts the common requirement to retain every leaf outcome
and P22's instruction to freeze native argv, exit, streams and both sets.
Separate cases or subtests must keep independent checks observable even when
another polarity fails. Review-side observations cannot substitute for that
frozen red contract.

**Independent reproduction and semantic decisions**

In the candidate worktree, with the existing Nix-provided OCaml 5.3.0 and
Python 3.12.10 environment:

```sh
timeout 55s make -j 1 test-r22-red
```

The Make target rebuilds the inspector with
`ocamlfind ocamlopt -package compiler-libs.common -linkpkg -o
_build/ocaml_inventory src/ocaml_inventory.ml`, then runs
`python3 -B -m unittest tests.test_r22_red_contract -v`.
Result: **three failures, zero errors, 11.699 seconds of unittest execution**;
unittest exits 1 and Make exits 2. The deadline does not fire. The failures are
the same as the controller's independently reported run.

A second serial observation run used `timeout 55s python3 -B -` and loaded the
unchanged three methods. Wrappers logged native subprocess results and the
actual producer/checker returns, then returned those original results without
changing assertions. Additional review calls evaluated
`_required_external_call` and `validate_ownership_obligations` directly so the
otherwise hidden checker results could be inspected. Each method still had
one failure and zero errors: 6.422 s, 6.450 s and 5.449 s, respectively. The
observation driver exits 0 to report observations; that is not a passing test
result. No candidate file was edited for this run.

All spans below are half-open byte intervals. The test source constants were
read independently with Python `ast`, encoded to bytes, and each unique
expected application was located with `bytes.index`; these computed spans
agree with the actual call spans.

| Destructuring application | Expected obligation | Producer | Fresh checker |
| --- | --- | --- | --- |
| `compile1 "tuple"` at `190:206` | Yes | Yes | Yes |
| `compile2 "option"` at `256:273` | Yes | Missing | Missing |
| `compile3 "record"` at `376:393` | Yes | Yes | Yes |
| `compile4 "guard"` at `457:473` | Yes | Missing | Missing |
| `compile4 "case"` at `483:498` | Yes | Missing | Missing |
| `compile5 "constructor"` at `590:612` | Yes | Missing | Missing |
| `N.compile "nested"` at `682:700` | Yes | Yes | Yes |
| `compile6 "array"` at `767:783` | Yes | Missing | Missing |
| `fn "argument"` at `805:818` | No external actual in this fixture | Absent | Absent |

The exact returned sets contain only the three Yes/Yes rows. The fresh
validator returns `[]` on that incorrect partial set. The five missing
obligations are authentic: a separately compiled external function supplies
each value; the host links and executes all five applications. Native success
does not make the incomplete obligation set correct.

| Interface/module application | Expected obligation | Producer | Fresh checker |
| --- | --- | --- | --- |
| `Alias.Inner.compile_source "local"` at `118:152` | No; local identity function | False obligation | False obligation |
| `Pkg.Public.compile_source "package"` at `173:208` | No; actual exported interface member | False obligation | False obligation |
| `Pkg.Public.Nested.compile_source "nested"` at `228:269` | No; actual nested export | Absent | Absent |

The exact returned sets contain the first two rows, and the fresh validator
returns `[]`. Native compilation of `public.mli`, `public.ml`, the explicit
`pkg.ml` alias, and the host succeeds. These are authentic false obligations,
with a valid nested-export control; they do not prove the missing restrictive
wrapper or intermediate-path polarities.

The literal host's expected set is
`{record.compile "projection"@154:181}`. Producer parsing reports `OK`, then
`source_inventory` raises `ValueError: located expression has trailing bytes`
through `census.py:1339` and `source_replay.py:194`. The test converts that real
production exception into an assertion failure. The fresh checker requires
the empty set. No producer row exists to validate. This is authentic framing
red evidence on a compiler-valid host, but not byte-decoder red evidence.

**Retained native command outcomes**

For the second observation run, the exact fixture directories were:

```text
D=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/pascard-p22-destructure-hzi3vx6j
I=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/pascard-p22-interface-l4br58w6
L=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/pascard-p22-literal-34kesyz9
```

In this table, substitution of the directory above gives the exact argv;
each command uses the indicated directory as cwd, in the listed order. Every
command exits 0, every stdout is empty, and every stderr is empty except the
destructuring link command detailed below. All native calls have a 20-second
limit. `ocamlopt` resolves to
`/nix/store/g33vax2gr1mai9vlrg2zigd17xzvz4h7-ocaml-5.3.0/bin/ocamlopt`.

| Cwd | Ordered argv |
| --- | --- |
| D | `ocamlopt -c cabol_fake.ml` |
| D | `ocamlopt -I D -o host.exe cabol_fake.cmx host.ml` |
| D | `D/host.exe` |
| I | `ocamlopt -c public.mli` |
| I | `ocamlopt -c cabol_fake.ml` |
| I | `ocamlopt -c public.ml` |
| I | `ocamlopt -c pkg.ml` |
| I | `ocamlopt -I I -o host.exe cabol_fake.cmx public.cmx pkg.cmx host.ml` |
| I | `I/host.exe` |
| L | `ocamlopt -c cabol_fake.ml` |
| L | `ocamlopt -I L -o host.exe cabol_fake.cmx host.ml` |
| L | `L/host.exe` |
| L | `ocamlopt -I L -o runner.exe cabol_fake.cmx runner.ml` |
| L | `L/runner.exe L/payload.bin` |

The destructuring link stderr is exactly:

```text
File "host.ml", line 6, characters 4-17:
6 | let Some compile2 = Some ext
        ^^^^^^^^^^^^^
Warning 8 [partial-match]: this pattern-matching is not exhaustive.
Here is an example of a case that is not matched:
None

File "host.ml", lines 12-14, characters 2-14:
12 | ..match Some ext with
13 |   | Some compile4 when compile4 "guard" <> "" -> compile4 "case"
14 |   | None -> ""
Warning 8 [partial-match]: this pattern-matching is not exhaustive.
Here is an example of a case that is not matched:
Some _
(However, some guarded clause may match this value.)

File "host.ml", line 15, characters 4-22:
15 | let Some (compile5, _) = Some (ext, "constructor")
         ^^^^^^^^^^^^^^^^^^
Warning 8 [partial-match]: this pattern-matching is not exhaustive.
Here is an example of a case that is not matched:
None

File "host.ml", line 20, characters 4-16:
20 | let [|compile6|] = array
         ^^^^^^^^^^^^
Warning 8 [partial-match]: this pattern-matching is not exhaustive.
Here is an example of a case that is not matched:
[|  |]
```

These warnings are not compilation failures, and the concrete initialized
values run successfully. The literal runner produces the asserted one-byte
file `ff`. All fixture source bytes remain reconstructible from the immutable
test file; its cleanup removed the temporary native artifacts.

**Required next step and limits**

Return this package to a test-only author. Preserve the valid cases, add every
missing paired family from the exact P22 work order, make native byte results
load-bearing at both production decoders, assert independent byte/occurrence
identities, and retain all native and producer/checker leaf outcomes. Freeze a
new red commit and obtain fresh independent Astra review before opening any
production ACL. Do not correct expectations only after green.

Only the focused Make target, small native compiler controls, observation calls
and identity checks ran. No full inventory, full checker gate, mutation suite,
determinism, refreeze, corpus, Dune build, integration or heavyweight gate ran.
The review does not qualify those gates. The candidate, unrelated controller
changes and protected ledger were not edited. Only this controller review
document is added; nothing is pushed.
