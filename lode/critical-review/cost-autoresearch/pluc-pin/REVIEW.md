verdict: REVISE

# Independent review of the pluc evaluator pin

reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); authors: Claude Sonnet 5.5 (tests and consumers), Claude Opus 5.5 controller (flake.lock)

Review date: 2026-10-14.

The eight changes are substantively correct. Both contested Flat candidates are valid, the replacement M40 negative input is invalid, and the measured cost pins and new exit codes are correct. REVISE is required because a current qualification consumer still requires evaluator exit `1` for rejection and rejects the new evaluator's correct exit `6`. See finding F1 for the required change. No evaluator regression was found in the checked paths.

## Scope and evidence

Reviewed exactly `git diff 8bdb6fbb3..HEAD` on `family/pluc-pin`, with HEAD `310d72b07a6773e36ced953853d85f25ed8e381f`: eight commits, ten files, 245 insertions and 35 deletions.

| Commit | Change |
| --- | --- |
| `17edbe126` | Karda M38 parse-error exit |
| `55982aa16` | Karda M40 genuine invalid Flat fixture and positive control; M39 comment |
| `a235236f3` | AdaBasic FC03 CPU pin |
| `646b22c19` | AdaBasic RB01 evaluation-error exit |
| `db3fc473a` | PasCard FC05 Flat availability, cost pins and rejection status |
| `4167d6063` | Data-kind evaluator regression suite and Dune declaration |
| `751e3c278` | Python cost test argument-parse exit |
| `310d72b07` | pluc lock node |

No build, Dune command, Lake command, commit, push or evaluator-clone modification was performed. Existing executable tests were run sequentially, with OUnit logs/cache disabled or directed into scratch. The corresponding `_build/default` test source copies matched the worktree sources. Initial capture-wrapper runs that failed because the wrapper treated a long Data literal as a filename were discarded; the corrected captures are the `route-final-*` directories.

The following names are used in commands below:

```sh
OLD=/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc
NEW=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/pluc-pin-probes
A=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/pluc-pin
SRC=/Users/angerman/Projects/zw3rk/pluc-claude-code
```

Exact evaluator argv, retained input bytes, return codes and output streams are in `$P/route-final-*/call-*/`, `$P/replay-results.json`, `$P/malformed-arg-results.json`, `$P/m40-public-results.json`, `$P/regression/cli-results.json` and `$P/flat_spec/*runs.json`. This review includes independent read-only checks delegated within the assigned Codex reviewer session; the principal reviewer also replayed the captured production requests with both binaries, ran the independent Flat decoder, and reproduced F1.

The production-route capture and isolated replay commands were:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 "$P/run_routes.py"
PYTHONDONTWRITEBYTECODE=1 python3 "$P/replay.py"
PYTHONDONTWRITEBYTECODE=1 python3 "$P/public_m40.py"
```

`run_routes.py` invokes existing test executables with `-runner sequential -no-output-file -no-cache-filename -no-output-html-dir -no-output-junit-file`, selecting the requested test where applicable. Its `pluc` capture wrapper delegates every call to the supplied NEW binary. `replay.py` invokes OLD and NEW directly with the identical captured program and Data arguments; it does not reconstruct a validator. All final selected language checks passed under NEW.

## flake.lock

ACCEPT. A structural JSON comparison against `git show 8bdb6fbb3:flake.lock` found exactly one changed node, `pluc`, and exactly these four changed fields:

| Field | OLD | NEW |
| --- | --- | --- |
| `locked.rev` | `aff38dcca1ed3c0ddd842e23bb149e1e4b741592` | `d35af1cca52894ca70a53b5a095fe9a1ded8cabd` |
| `locked.narHash` | `sha256-Xe+yPljs2FGs8j1tTqjLY4hJob8OiKFHQgpb+TEo6UY=` | `sha256-o55gMDfNrfXJFpbPCSTB420v349yqjbeg9aSMEBQgLs=` |
| `locked.lastModified` | `1761829732` | `1787362678` |
| `locked.revCount` | `740` | `1746` |

All other nodes and fields, including `pluc.inputs`, `original`, `ref`, type and URL, are unchanged. The clone's `git rev-parse`, `git show -s --format=%ct` and `git rev-list --count` at the full requested revision returned, respectively:

```text
d35af1cca52894ca70a53b5a095fe9a1ded8cabd
1787362678
1746
```

I extracted `git archive` of that exact revision into scratch and ran:

```sh
nix hash path "$P/pluc-source-nar"
```

Exact output, exit 0:

```text
sha256-o55gMDfNrfXJFpbPCSTB420v349yqjbeg9aSMEBQgLs=
```

Thus the revision and source NAR hash agree independently with the lock. No flake evaluation or build was used to establish this.

## The seven failing signatures

The two controller logs each contain 442 OUnit suite summaries and 8,445 tests. OLD has 13 failing signatures; NEW before repairs has 20. A parsed set difference yields exactly the seven signatures below. Each is addressed individually, even though three share the M40 fixture.

### 1. `karda M38 contained pluc cost runner:1`

Commit `17edbe126`; `test/karda/test_kar_m38.ml:54`.

Captured the normal `Array_core.pluc_cost_of_uplc` route for `not uplc` and the empty program, then ran both binaries directly:

```sh
"$OLD" --costs-stdout "$P/route-final-m38/call-bil5raki/input-1"
"$NEW" --costs-stdout "$P/route-final-m38/call-bil5raki/input-1"
```

OLD exits 1 and NEW exits 2; both have empty stdout and exactly the same stderr:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/pluc-pin-probes/route-final-m38/call-bil5raki/input-1:1:1: Parse error: Expected LPAREN but found NAME
```

The empty input likewise changes exit 1 to 2 and retains `Parse error: Expected LPAREN but found EOF`. NEW is right: d35af1cc defines parse/scope/format failure as 2. The repair changes only the expected status inside the contained runner's diagnostic. It retains failure, phase and empty-input checks. **Repair verdict: ACCEPT**, documented interface adaptation.

Final focused executable output:

```text
Ran: 3 tests in: 0.30 seconds.
OK: Cases: 3 Skip: 2
```

The two skips are unselected tests from `-only-test`, not missing pluc.

### 2. `karda M40 propagated serializer causes:0`

Commit `55982aa16`; `test/karda/test_kar_m40.ml:156`.

The old test fed the real serializer's Flat output to the real validator and expected `artifact.flat.status = unavailable` with a cause-bearing reason. The fresh public `karda plan` run under each PATH used the exact test source and arguments:

```sh
PATH="$(dirname "$NEW"):$PATH" \
  _build/default/src/karda/karda_main.exe plan "$P/m40.karda" \
  --flagship fc01 --guard-id x --maximum 8 --beneficiary b --minimum 5 --deadline 10
```

Replacing NEW with OLD reproduces the old case. Both `karda plan` processes exit 0. Their exact `artifact.flat` JSON objects are:

```json
OLD: {"status":"unavailable","reason":"pluc --output-format flat bytes failed pluc --input-format flat --parse-only validation: Parse error: Extra data after program"}
NEW: {"status":"available","bytes":1309}
```

The old input is valid, not newly tolerated invalid input. Independent decoding of all 1,309 bytes found version 1.1.0, 1,573 terms, 29 constants, bound variables and valid internal padding. The body ends at bit 10,464; the final full-byte filler is `00000001`; all 10,472 bits are consumed. Independent canonical re-encoding is byte-identical. Both binaries also emit identical bytes for this source.

The author's earlier 1,254-byte M40 candidates `flat-OLD.bin` and `flat-NEW.bin` are identical and independently valid: body end bit 10,028, filler `0001`, complete consumption and identical canonical re-encoding. I checked both the author's candidate and the fresh route rather than treating them as the same artifact.

The new negative fixture is **genuinely invalid**:

```text
01 01 00       three natural version components: 1.1.0
0110           error term tag, with no payload
0001           required filler to complete byte 0x61
ff             eight extra bits after the complete padded program
```

`01010061` is a valid complete Flat program; `01010061ff` is not. The independent decoder reports `extra input at byte 4: 1 bytes`. Commands:

```sh
"$OLD" --input-format flat --parse-only "$P/flat_spec/error-valid.flat"
"$NEW" --input-format flat --parse-only "$P/flat_spec/error-valid.flat"
"$OLD" --input-format flat --parse-only "$P/flat_spec/error-trailing.flat"
"$NEW" --input-format flat --parse-only "$P/flat_spec/error-trailing.flat"
```

| Input | OLD | NEW |
| --- | --- | --- |
| valid prefix | exit 1, empty stdout, `Parse error: Extra data after program\n` | exit 0, `Parsing successful.\n`, empty stderr |
| prefix plus `ff` | exit 1, empty stdout, `Parse error: Extra data after program\n` | exit 2, empty stdout, `Parse error: Extra data after program\n` |

The replacement serializer fabricates only the negative bytes; its validation calls delegate to real pluc. The public plan with `KARDA_TOOLING_SERIALIZER="$P/trailing-data-serializer.sh"` returns the exact OLD cause-bearing JSON object above under **both** evaluators. Thus the negative input still exercises real validation and diagnostic propagation.

NEW is right. **Repair verdict: ACCEPT**, fixture correction preserving the unavailable/status/cause assertions. The added positive control also requires the real serializer output to validate.

### 3. `karda M40 propagated serializer causes:1`

Commit `55982aa16`; `test/karda/test_kar_m40.ml:171`.

OLD's real candidate produces the complete reason shown above, which differs from the bare check name. NEW's real candidate succeeds and has no `reason`; this explains the old assertion failing after the pin. The corrected trailing-byte candidate fails with the identical complete reason under OLD and NEW, through the public plan route run separately for this check.

NEW's success on the original candidate is correct for the byte-level reasons in signature 2. The repair retains the source check forbidding the bare `could not be started` form and the runtime check that the rejection reason is not the bare validation name. **Repair verdict: ACCEPT**, fixture correction, not a weakened diagnostic assertion.

### 4. `karda M40 propagated serializer causes:2`

Commit `55982aa16`; `test/karda/test_kar_m40.ml:184`.

OLD's original real input gives the pinned complete reason; NEW's original real input is available. The isolated replacement validation runs each give empty stdout and `Parse error: Extra data after program\n`, with OLD exit 1 and NEW exit 2. The public plan under each evaluator still produces exactly:

```text
pluc --output-format flat bytes failed pluc --input-format flat --parse-only validation: Parse error: Extra data after program
```

The repair retains equality with that complete reason; it does not loosen the expected diagnostic. **Repair verdict: ACCEPT**, fixture correction. All four current M40 tests, including the positive control, ran under NEW:

```text
....
Ran: 4 tests in: 1.01 seconds.
OK
```

The M39 comment edit in the same commit accurately stops presenting the old real decoder defect as the current interface behavior.

### 5. `a4g-fc03-live:13`

Commit `a235236f3`; `test/adabasic/test_a4g_fc03_live.ml:706`.

The existing selected test produced the real compiled artifact and its accepting 2-of-3 context through `F.measure_data`. The isolated replay uses `--timeout 15 --costs-stdout --arg CONTEXT INPUT`, with the full exact context and command retained in `$P/replay-results.json`, route `fc03`, call `call-82g03pki`.

OLD exits 0, empty stderr, exact stdout:

```text
(program 1.1.0 (con unit ()))
({cpu: 36613997 | mem: 151371})
```

NEW exits 0, empty stderr, exact stdout:

```text
(program 1.1.0 (con unit ()))
({cpu: 36609055 | mem: 151371})
```

NEW's measured value is the correct pin for the selected evaluator. Its default generated cost table (`src/lib/pluc_cost_tables.inc:204` at d35af1cc, selected by `pluc_default_cost_model`) matches model E for `equalsByteString`: intercept/slope 28,755/75, versus OLD's 29,498/38. Memory remains 151,371. This is evaluator execution cost, not compiler or host timing. The arithmetic in the comment is consistent with the totals and model parameters; I did not instrument its claimed seven-call decomposition, and do not treat that decomposition as profiling evidence.

The repair retains the runtime result, artifact identity, rejecting reference context, memory pin and 40,000,000 CPU / 200,000 memory ceilings. **Repair verdict: ACCEPT**, measured number-pin move, not weakened acceptance.

Exact selected-test result:

```text
FC03 accepting fingerprint=8bec38a9d16cca7110942b7da8981a61 pretty=80565 compact=38217 map=22335 flat=894 double=900 runtime=Unit_success cost=cpu=36609055 mem=151371
Ran: 15 tests in: 0.40 seconds.
OK: Cases: 15 Skip: 14
```

### 6. `adabasic-rb01:0`

Commit `646b22c19`; `test/adabasic/test_rb01_enrolled_routes.ml:99`.

Ran the selected installed-route matrix under NEW, retaining the installed artifacts in scratch. Then replayed all 125 captured pluc calls, with identical inputs and Data arguments, directly under each binary. Results:

```text
36 calls: OLD exit 0, NEW exit 0; successful stdout identical
89 calls: OLD exit 1, NEW exit 6; rejecting stderr identical
RB01 verified identities=10 dynamic=52 wrong-purpose=50 source-purpose=10 Cancel9=1
Ran: 1 tests in: 21.49 seconds.
OK
```

For example, the FC00 wrong-purpose rejection captured in `route-final-rb01/call-1w_8qnu5` has empty stdout under both. Its exact stderr is:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/pluc-pin-probes/route-final-rb01/call-1w_8qnu5/input-2:86:77: Evaluation error: Encountered error term
```

NEW is right under its documented evaluation-error class. The test still requires the CEK error-term diagnostic, not an arbitrary nonzero exit, and still checks unit output on acceptance. **Repair verdict: ACCEPT**, documented interface adaptation. The complete matrix confirms no accept/reject reversal was hidden by changing the status pin.

### 7. `recovery-vault-v2:20`

Commit `db3fc473a`; `test/pascard/test_recovery_vault_v2.ml:259`.

Ran the selected retained-artifact test through its real emission, validation and cost consumers. Its freshly captured FC05 candidate is exactly the pinned artifact:

```text
bytes: 2107
sha256: eba5116b1e898d946d3ec1c4249f72c3d300b02f787171d26c225b3a3a7d8110
```

Commands with the same captured bytes:

```sh
"$OLD" --input-format flat --parse-only "$P/route-final-rv2/call-b40w3zig/stdout"
"$NEW" --input-format flat --parse-only "$P/route-final-rv2/call-b40w3zig/stdout"
PYTHONDONTWRITEBYTECODE=1 python3 "$P/flat_spec/decode_flat.py" \
  "$P/route-final-rv2/call-b40w3zig/stdout"
```

OLD: exit 1, empty stdout, exactly `Parse error: Extra data after program\n`. NEW: exit 0, exactly `Parsing successful.\n`, empty stderr.

**The candidate is valid canonical Flat.** The independent decoder, derived from the specification rather than pluc's implementation, consumes the entire syntax tree: 2,430 terms; 59 constants comprising 46 integers, eight bytestrings and five units; all variables bound; maximum binder depth 145. Integers decode to 0, 1, 8, 40 and 1000. Every internal filler passes, at bit positions 4,429, 4,711, 5,230, 9,693, 9,975, 10,494, 13,304 and 14,642. The body ends at bit 16,851, then five filler bits `00001` end at bit 16,856, exactly the file length. No bytes remain. Independent canonical re-encoding is byte-identical. This checks the whole candidate, not only its last byte.

As a separate oracle, NEW's `--echo --debruijn` on the original retained UPLC and `--input-format flat --echo --debruijn` on the candidate both exit 0 and produce identical 19,898-byte text, SHA256 `d02466bf8ca51ffba1e19d625b5ce07ad6f5a375464aa1bfacaf2dbe94eaa318`.

Negative controls break the final filler, break an internal filler, append `ff`, or truncate the last byte. Both the independent parser and NEW reject every mutation; NEW exits 2. Raw diagnostics are in `$P/flat_spec/malformed-runs.json`.

The isolated accepting cost runs return unit, exit 0 and empty stderr under both evaluators:

| Route | OLD CPU | NEW CPU | Memory, both |
| --- | ---: | ---: | ---: |
| Claim | 34,389,865 | 34,387,115 | 137,546 |
| Cancel | 14,174,338 | 14,173,669 | 55,386 |

Exact cost stdout lines are `({cpu: 34389865 | mem: 137546})` / `({cpu: 34387115 | mem: 137546})` for Claim and `({cpu: 14174338 | mem: 55386})` / `({cpu: 14173669 | mem: 55386})` for Cancel. The three negative runtime contexts retain empty stdout and the same located `Evaluation error: Encountered error term`, changing only exit 1 to 6. NEW emits no cost line for those failures.

The old assertion calling this candidate invalid encoded an OLD decoder defect. The repair reverses that assertion correctly: it now requires successful validation, byte equality with the candidate, identical repeated validation, and measured Flat/double-CBOR sizes. The size/hash/source-map/artifact checks and rejection assertions remain. CPU pins match the measured NEW values and the Claim ceiling tightens accordingly. **Repair verdict: ACCEPT**, corrected Flat expectation plus measured pins and documented status adaptation; not acceptance of invalid Flat or weakened rejection.

Exact selected-test result:

```text
V2 FC05 retained evidence pretty_chars=256401 compact_chars=114225 map_chars=45709 unvalidated_flat_candidate_bytes=2107 validated_flat=measured(2107) double_cbor=measured(2113) PluC=0.2.0 Claim cpu=34387115 memory=137546 Cancel cpu=14173669 memory=55386
Ran: 22 tests in: 1.30 seconds.
OK: Cases: 22 Skip: 21
```

### Why NEW's Flat decoding is right

The [official Plutus Core specification](https://plutus.cardano.intersectmbo.org/resources/plutus-core-spec.pdf), dated 2026-09-14, Appendix C, defines continuation-bit naturals, zigzag integers, term/type tags, chunked bytestrings and omitted De Bruijn binders. Internal and final padding is zero bits followed by one, extending to the next byte boundary. Program decoding must consume all input after padding. The independent parser applies these rules to all bytes present in both candidates. The evaluator clone's older vendored specification has a stale natural-number formula; I used the current official specification for that rule.

The OLD source explains the false rejections directly:

```sh
git -C "$SRC" show aff38dcca1ed3c0ddd842e23bb149e1e4b741592:src/lib/serialization/flat/flat_decoder.c
git -C "$SRC" show aff38dcca1ed3c0ddd842e23bb149e1e4b741592:include/flat/flat_decoder.h
git -C "$SRC" show 353cc067 -- src/lib/serialization/flat/flat_decoder.c
```

OLD writes `BSR_BIT_POS(reader) + 1` into a three-bit field before testing `>= 8`. At the byte boundary, assigning 8 truncates to 0, so that test cannot succeed and `byte_pos` never advances. Commit `353cc0672e9b3748ca7989e29b6b8a1556bcd8bc` computes `next_bit_pos` in a separate `uint8_t`, checks it first, and advances the byte cursor. d35af1cc retains that fix. NEW's successful decoding follows the specification and the independent full-stream decode.

## Exit statuses and consumers

Read at the exact pinned revision:

```sh
git -C "$SRC" show d35af1cca52894ca70a53b5a095fe9a1ded8cabd:src/cli/pluc.c
git -C "$SRC" show d35af1cca52894ca70a53b5a095fe9a1ded8cabd:USAGE.md
git -C "$SRC" show 1335a080
```

`src/cli/pluc.c:83-127` maps the reported error classes; `USAGE.md:74-92` documents them. Commit `1335a080` introduces distinct classes instead of generic failure 1.

| Exit | d35af1cc meaning |
| ---: | --- |
| 0 | success |
| 1 | usage/argument error or unclassified failure |
| 2 | parse/scope/format error, including unbound variables |
| 3 | evaluation timeout |
| 4 | resource limit / out of memory |
| 5 | I/O error |
| 6 | evaluation error, including type/arity/bad-case failures |
| 7 | internal error or unimplemented feature |

The `--arg` syntax failure in `751e3c278` is a **term parse** error, not CLI option misuse. Own command:

```sh
"$NEW" --costs-stdout "$P/malformed-arg.uplc" --arg '(con data (Constr 0 [))'
```

NEW exits 2, OLD with the identical command exits 1; both have empty stdout and exact stderr:

```text
Error parsing argument 1: <term>:1:22: Parse error: Expected data constructor name
```

`cost.evaluate.classify` still returns `error/parse`, not validator rejection. **Repair verdict for `751e3c278`: ACCEPT.** The unchanged unit/cost output was also tested: both binaries return `(program 1.1.0 (con unit ()))` and `({cpu: 16100 | mem: 200})` for the unit program.

The consumer inventory used `git grep -l -i pluc -- src scripts Makefile bench benchmarks editors extension package.json`, then status/output searches across `src`, `scripts`, `test` and `Makefile`, including exact `WEXITED 1`, `Exited 1`, `exit:1`, numeric return-code comparisons and shell status tests. This also caught the qualification checker, which does not use lowercase `pluc` in its active result function.

| Consumer | Result |
| --- | --- |
| `src/backend/pluc_process.ml`, `pluc_process_contained_core.ml` | Preserves raw exit codes (`Wait_exited code` to `Exited code`); cost parser accepts the unchanged canonical line. Does not relabel 6 as parse, timeout or success. |
| AdaBasic `basic_pluc_measurement.ml:44-57,206-219` | Success is 0; other statuses retain diagnostics. Failure costs stay unavailable. |
| Karda `array_core.ml:3016`, `karda_tooling.ml:545,572` | Zero/nonzero checks and diagnostic propagation; real plan and negative validation verified above. |
| CardaLog `relcore.ml:2492-2513` | Preserves nonzero failure; no generic-status-1 requirement. |
| PasCard `measurement_tools.ml:49,123`, flagship process/envelope | Success requires 0; validation bytes and cost grammar remain readable. Verified through FC05. |
| CABOL `src/cabol.ml:674-680` | Forwards actual pluc process status. |
| `scripts/cost/*.py` | Text-based verdict/cost classification still handles checked NEW acceptance, error-term/type rejection and parse failure. JSON measurement fields retain their meaning. Requested tests pass. |
| Makefile pluc uses, including cost/benchmark targets at 817-872; `scripts/bench.sh`, `bench_opt_levels.sh` and related shell consumers | Zero/nonzero handling and unchanged unit/CPU/memory text; no stale evaluator exit-1 requirement found. Reviewed, not all executed. |
| LSP `src/lsp/compile_helper.ml:860-878` | Calls the OCaml compiler with `validate_semantics=false`; no pluc subprocess/output parser found in LSP/editor code. |
| `test/family/live_d123_composition_seam.ml:441,504` | Retains actual `exit:N` and treats nonzero evaluation as rejection; the new captured status reaches the qualification checker. |
| `scripts/test/family/qualification_envelope.py:469,841` | **Incompatible: F1.** Requires `exit:1` for an otherwise authentic rejecting evaluator result. |

## Data-kind regression test

Commit `4167d6063`: ACCEPT.

`test/backend/test_pluc_data_kinds.ml` uses the normal `Pluc_process.with_temp_files`, `try_write_text`, `data_constant` and `run_contained` seam, including real argv, inherited environment, cwd, null stdin, 20-second bound and output cap. It does not replace evaluator output with a dictionary or inspect source strings to establish semantics. The Dune declaration includes the required backend/UPLC/common/OUnit/Unix/Zarith libraries.

Coverage is exactly the requested tags `0, 1, 2, 6, 7, 10, 126, 127, 128, 1000`, each with no fields and fields `[I 5, B #6162]`, for both `chooseData` and `unConstrData`. Ten controls cover empty/nonempty Map, empty/nonempty List, I values 0/2/7/-1, and empty/nonempty B. The constructor projection program checks its returned tag; it does not separately assert the returned field list.

The [specification's §4.3.1.1 and Table 4.10](https://plutus.cardano.intersectmbo.org/resources/plutus-core-spec.pdf) require constructor Data to select the constructor branch and `unConstrData` to project its tag and fields. Appendix B.7 maps CBOR tags 1280-1400 to constructor numbers 7-127. NEW meets this oracle.

Executed the pre-existing suite under each PATH, with no build:

```text
NEW:
...
Ran: 3 tests in: 0.68 seconds.
OK

OLD:
Constr 2 (no fields): chooseData must select Constr
expected: (program 1.1.0 (con integer 0))
but got: (program 1.1.0 (con integer 2))

Constr 7 (no fields) unConstrData: pluc failed:
Type mismatch: Data is not a constructor (invalid tag 1280)

Ran: 3 tests in: 0.42 seconds.
FAILED: Cases: 3 Tried: 3 Errors: 0 Failures: 2 Skip: 0 Todo: 0 Timeouts: 0.
```

Also ran **all 50 program/Data combinations independently with both absolute binaries**, so early OUnit assertion failures could not conceal later cases. `$P/regression/cli-results.json` records exact argv and output:

```text
OLD: 50 cases, 34 pass, 16 fail
NEW: 50 cases, 50 pass, 0 fail
```

Under OLD, with both field sets:

| Case | Wrong OLD result |
| --- | --- |
| Constr 2, `chooseData` | exit 0, integer 2 (List branch) |
| Constr 7, 10, 126, `chooseData` | exit 0, integer 3 (I branch) |
| Constr 7, 10, 126, `unConstrData` | exit 1, `invalid tag 1280`, `1283`, `1399`, respectively |
| Constr 127, `unConstrData` | exit 0, integer 7 instead of 127 |

Every other constructor probe and all ten other-kind controls pass under both. Minimal replay commands, using the actual regression programs:

```sh
"$OLD" --arg '(con data (Constr 2 []))' "$P/regression/chooseData.uplc"
"$NEW" --arg '(con data (Constr 2 []))' "$P/regression/chooseData.uplc"
"$OLD" --arg '(con data (Constr 7 []))' "$P/regression/unConstrData.uplc"
"$NEW" --arg '(con data (Constr 7 []))' "$P/regression/unConstrData.uplc"
```

These return, respectively, integer 2 vs integer 0, and OLD's type error vs NEW's integer 7. The test would fail with OLD and detects the intended pin regression. See the nonblocking provenance note below about which upstream commits fixed each defect.

## Remaining dependencies and full-run log

Parsed the controller OLD log (`takeover/gate-r1/test.log`), controller prerepair NEW log (`takeover/gate-pluc/test.log`), and author's final NEW log (`$A/test-1.log`). The final NEW log has:

```text
OUnit suites: 450
OUnit tests: 8497
FAILED suite summaries: 7
Errors: 6
Failures: 7
Unique failing signatures: 13
Failures outside base record: []
Base signatures absent from final failures: [reg-c07-lexer-columns:15]
```

These counts are the OUnit `Ran:` summaries; the log also contains separate Python summaries. The final 13 signatures are identical to the controller OLD gate's failures and all occur in `lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`:

```text
threshold-v2:15
flagship-envelope:5
a4g-fc05-residual:12
constant provenance:6
constant provenance:7
CPS producer seams:0
CPS producer seams:1
CPS producer seams:10
CPS producer seams:11
CPS producer seams:12
CPS producer seams:13
test_blaster_theorem_keywords:2
lsp_compile_helper:5
```

Thus none of the seven pin-specific failing signatures remains in the supplied repaired NEW run. This does not mean the entire repository suite is green.

The requested fresh Python check was run from this worktree, with NEW first on PATH and bytecode writes disabled:

```sh
PATH="$(dirname "$NEW"):$PATH" PYTHONDONTWRITEBYTECODE=1 \
  python3 -m unittest discover -s scripts/test/cost
```

Exact summary, exit 0:

```text
Ran 64 tests in 3.705s
OK
```

One pre-existing classifier limitation was discriminated rather than attributed to the pin: `scripts/cost/evaluate.py` classifies `Case out of bounds: Case tag 1 out of bounds (have 1 branches)` as `error/unknown_exit` under **both** binaries. OLD exits 1 and NEW exits 6 for `(program 1.1.0 (case (constr 1) (con unit ())))`. This is unchanged classification, not a new evaluator regression or required expansion of this patch.

## Evaluator regressions

None found in the reviewed semantic, Flat, status, cost and output paths. NEW correctly repairs the demonstrated OLD Data and Flat bugs. This statement is limited to the listed probes and inspected interfaces; it is not whole-evaluator qualification.

## Findings

### F1 — required: qualification checker rejects correct NEW evaluator rejection

`scripts/test/family/qualification_envelope.py:469` requires `status == 'exit:1' and not stdout`. `validate_qualification_processes` calls this at line 841 on the actual retained evaluator observation. The documented current entry point is `make check-family-qualification-envelope` (`Makefile:302`, `USAGE.md:597`). This is a live consumer of newly generated candidates, not only a historical sealed fixture. It verifies the supplied evaluator binary hash; it does not mandate OLD.

Minimal authentic reproducer:

```text
(program 1.1.0 (lam ctx (error)))
```

Command, executed with both binaries:

```sh
"$NEW" --timeout 15 --arg '(con data (I 0))' "$P/consumers/qualified-reject.uplc"
PYTHONDONTWRITEBYTECODE=1 python3 "$P/consumers/qualification-repro.py"
```

The second command invokes the actual checker function on each binary's captured result. OLD exits 1, NEW exits 6; stdout is empty and stderr is byte-identical:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/pluc-pin-probes/consumers/qualified-reject.uplc:1:25: Evaluation error: Encountered error term
```

Exact checker outcomes:

```text
OLD: accepted
NEW: REJECTED: process outcome does not demonstrate validator rejection
```

NEW is right; the consumer is stale. It refuses an unchanged genuine validator rejection, so the pin is not fully integrated even though the listed suite repairs pass.

**Required change:** adapt `validate_evaluator_result` to accept documented evaluator exit 6 with the existing empty-stdout and evaluation-diagnostic checks. Update `scripts/test/family/test_qualification_envelope.py:175-198` to exercise real NEW error-term and type-error results and continue rejecting parse, usage, timeout, resource, I/O, internal, signal and malformed-output outcomes. Preserve historical evidence bytes; any legacy exit-1 compatibility must retain the diagnostic checks rather than treating arbitrary nonzero status as validator rejection. Run the bounded qualification-envelope tests and this two-binary reproducer after the change. No broader qualification campaign is required for this finding.

### Nonblocking comment corrections

The FC05 comment at `test/pascard/test_recovery_vault_v2.ml:443` names filler `0001`; the full actual filler is five bits `00001`. Its suffix is `0001`, but that suffix alone does not describe the actual decoding boundary. The byte stream is valid regardless.

The introductory regression-test comment attributes the described Data fixes collectively to `54557eb8`. That commit fixes the Constr-2 special case; constructor-range fixes are in `61d6fadd`. Both are included in d35af1cc. These provenance/bit-count clarifications do not change the semantic verdict on either test.

## What I did not check

No fresh full OCaml suite, compiler/evaluator build, Lean proof job, full qualification candidate bundle, deployment or release campaign was run. The 450-suite result is a verified supplied log, not a new run by this reviewer. Existing executable source copies were checked, but their complete linked compiler dependency closure was not rebuilt or requalified. The differing author's and fresh M40 sizes were both decoded independently; I did not establish why those two source-compilation captures differ. The FC05 candidate does match the exact retained hash pinned by its test.

I did not audit every builtin, cost-model parameter, hostile Flat input, CLI option, LSP workflow, shell benchmark or historical evidence file. I verified the relevant default cost-table parameters and actual selected measurements, not the uninstrumented call-count explanations. The regression test checks `unConstrData` tags with both field sets, not full returned-field equality. F1 was reproduced through the actual result-validation function and its live call path, not by generating a complete candidate archive. No source/test changes were made to address findings; only this dossier was added to the worktree.
