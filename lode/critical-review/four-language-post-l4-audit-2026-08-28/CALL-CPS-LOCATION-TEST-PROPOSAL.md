The test-only proposal passes all 115 CALL CPS tests against the existing frozen c9 final libraries. The unchanged baseline reproduces exactly 9 failures out of 115. The proposal is unaccepted, uncommitted, and unapplied to the frozen final composition. Acceptance is required before integration.

The only worktree edit is `test/test_call_cps.ml` in `/Users/angerman/Projects/zw3rk/cabol-call-cps-location-test-proposal-20260908`. HEAD remains `c9a9da1cdaf55e198bf9e34a60218c0bc60eeb89`. The final composition at `/Users/angerman/Projects/zw3rk/cabol-final-qualified-composition-20260908` remains clean at the same HEAD; its test file is byte-identical to the baseline. No production, frontend, API, golden, fixture, Makefile, or environment files changed. No commit, integration, or push occurred. Source0664 remains untouched. No model-provider jobs other than gpt-6-astra were dispatched.

**Exact proposal**

Patch: [call-cps-location-test-proposal.patch](/private/tmp/cabol-completion-20260908/call-cps-location-proposal/call-cps-location-test-proposal.patch)

Patch SHA-256: `6e08c4c6dd1d49b913bd6ce220f597e1f362b6849bbd4fecf79a6a5097c117ee`

Proposed source SHA-256: `41db1edb8fa961ee77e48d385bbf7aa88a03594937efdba357e6191441d486db`

Baseline source SHA-256: `c8a44833c5d30c25729cbf0d26fba9b6d520ff37ad31566ed4470ece504ee096`

The patch has 150 inserted lines and 2 removed lines. Eight insertions add the missing `TLocated (_, term)` recursive case to the existing local searches. The literal helper replaces its bare operand pattern with a guarded unary operand pattern. The guard follows only `TLocated` wrappers to `TValue (VByteString _)`. All other inserted lines are inline controls and production root-location assertions. There is no new shared CPS walker or production location stripping.

All original assertions and source fixtures remain. Static comparison confirms that all eight original local search branch sets are unchanged after removing the single added location case. This includes their previous `TIf` traversal policy, exact primitive/field/reason checks, and the unknown-function substring predicate. The suite registration remains byte-identical, so the suite still has 115 cases. Only the two lines forming the original bare literal operand pattern were removed.

The literal helper still requires a matching `PBData` node with exactly one operand. That operand must be a byte literal after following only source-location wrappers. The continuation wildcard and byte-content wildcard remain unchanged. A guard failure falls through to the original recursive search, so a qualifying descendant can still satisfy this existential helper, as before. It does not accept an arbitrary computation merely because that computation contains a byte literal.

**Verified failure mechanism and actual terms**

The native diagnostic parses the exact nine retained source fixtures and runs `Transform.transform_program` from the final installed libraries. It prints the complete terms with locations and the full traversal path to relevant nodes. The ordinary CPS pretty-printer omits `TLocated`, so the diagnostic uses its own scratch-only structural printer. It also asserts the actual production root location and filename for every fixture.

For tests 0–7, the real CPS root is `TLocated`. The old local searches immediately fall into `_ -> false`. The expected nodes exist deeper in the untouched compiled terms:

| Retained test | Actual target node | Nearest recorded source span |
| --- | --- | --- |
| 0 sha256 | `TPrimApp(PSha256, [TVar "INPUT-DATA"], "sha256_cont_k_1")` | `test_sha256.cabol:17:8-17:60` |
| 1 blake2b | `TPrimApp(PBlake2b_256, [TVar "INPUT-DATA"], "blake2b_cont_k_1")` | `test_blake2b.cabol:16:8-16:61` |
| 2 current time | `TSelect(TVar "SCRIPT-TRANSACTION", "SCR-CURRENT-TIME")` | `test_time.cabol:21:8-21:54` |
| 3 unknown call | `TError "Unknown function: unknown-function"` | `test_unknown.cabol:14:8-14:31` |
| 4 ASSERT BECAUSE | `TError "pool continuation missing"` (two occurrences) | `test_assert_because.cabol:27:8-28:46` |
| 5 SERIALISE-DATA | `TPrimApp(PSerialiseData, [TSelect(TVar "D", "AMOUNT")], "serialise_data_k_1")` | `test_serialise_data.cabol:26:8-26:58` |
| 6 INDEX-BYTESTRING | `TPrimApp(PIndexByteString, [TVar "WS-INPUT"; TVar "fnarg_1"], "index_bs_k_2")` | `test_index_bytestring.cabol:27:26-27:64` |
| 7 LESS-THAN-EQUALS-BYTESTRING | `TPrimApp(PLessThanEqualsByteString, [TVar "WS-LEFT"; TVar "WS-RIGHT"], "le_bs_k_1")` | `test_less_than_equals_bytestring.cabol:29:24-29:79` |

For test 94, the existing helper already traverses outer locations. The exact producer is:

```ocaml
TPrimApp (PBData,
  [ TLocated ({ filename = "test_output_datum_constr_literal_bytes_wrap.cabol";
                line_start = 24; col_start = 8; line_end = 25; col_end = 41 },
      TValue (VByteString (Bytes.of_string "owner"))) ],
  "v3_k_46")
```

The old special case requires the immediate operand to be `TValue`. Its fallback enters the located operand but then sees only `TValue`, not another `PBData`, and returns false. The proposal checks this exact operand through its wrappers.

Full raw terms: [diagnostic-run.stdout](/private/tmp/cabol-completion-20260908/call-cps-location-proposal/diagnostic-run.stdout). Extracted relevant paths and terms: [actual-matches.txt](/private/tmp/cabol-completion-20260908/call-cps-location-proposal/actual-matches.txt). Diagnostic source: [diagnostic.ml](/private/tmp/cabol-completion-20260908/call-cps-location-proposal/diagnostic.ml). Exact extracted fixtures: [fixtures.json](/private/tmp/cabol-completion-20260908/call-cps-location-proposal/fixtures.json).

**Paired controls and limits**

Each of the first eight helpers receives an expected node and a different primitive, field, or error payload, each bare, singly located, and doubly located. These add 24 positive and 24 negative checks. Each of the nine real production results must retain its root `TLocated` and source filename.

The literal helper receives the cross product of bare/single/nested wrappers on the `PBData` node and its operand: 9 positive checks. In each combination it rejects `PIData`, zero operands, two operands, an integer value, a string value, a variable, a field selection, and a SHA256 computation containing a byte literal: 72 negative checks. These controls test operand type and literal shape. They do not pin the byte content. The native evidence observes `"owner"`; the predicate intentionally continues to accept any `VByteString` value. No stronger byte-content proof is claimed.

The root wrapper assertions catch blanket stripping of production locations. The diagnostic separately proves the actual `PBData` operand wrapper in the current production term. The proposed suite does not add a second walker to enforce preservation of that specific nested wrapper against a future producer-only change. This is a deliberate limit of the smallest test-observer proposal, not a claim that every location is independently guarded.

**Native authorization, commands, and outcomes**

The native slot request was written before any compiler or test binary ran. Root granted the slot at `2026-09-08T08:23:24.492912+00:00`, for one sequential diagnostic/baseline/proposed run linked against the final installed libraries, with no Dune/library rebuild. All six commands finished by `2026-09-08T08:24:15.178123+00:00`. `SLOT-RELEASED.json` was written promptly afterward. No further native work ran after release.

The driver was invoked exactly as:

```sh
python3 /private/tmp/cabol-completion-20260908/call-cps-location-proposal/run_native.py
```

It restored the recorded baseline `environment` from the retained `result.json`. In particular, `OCAMLPATH` starts with `/Users/angerman/Projects/zw3rk/cabol-final-qualified-composition-20260908/_build/install/default/lib`. All outputs were written in the task scratch directory. It executed these commands sequentially, with that scratch directory as cwd:

```sh
timeout --kill-after=5s 120 ocamlfind ocamlopt -package cabol.parser,cabol.common,cabol.cps,ounit2,str -linkpkg baseline.ml -o baseline.exe
timeout --kill-after=5s 120 ./baseline.exe -runner sequential
timeout --kill-after=5s 120 ocamlfind ocamlopt -package cabol.parser,cabol.common,cabol.cps,ounit2,str -linkpkg diagnostic.ml -o diagnostic.exe
timeout --kill-after=5s 120 ./diagnostic.exe
timeout --kill-after=5s 120 ocamlfind ocamlopt -package cabol.parser,cabol.common,cabol.cps,ounit2,str -linkpkg proposed.ml -o proposed.exe
timeout --kill-after=5s 120 ./proposed.exe -runner sequential
```

| Command | Exit | Elapsed seconds |
| --- | --- | --- |
| baseline compile | 0 | 1.161 |
| baseline run | 1 | 0.630 |
| diagnostic compile | 0 | 0.596 |
| diagnostic run | 0 | 0.456 |
| proposal compile | 0 | 0.857 |
| proposal run | 0 | 0.520 |

Baseline output: `FAILED: Cases: 115 Tried: 115 Errors: 0 Failures: 9 Skip: 0 Todo: 0 Timeouts: 0.` The failure identities match the retained 0–7 and 94 failures. Proposal output: `Ran: 115 tests in: 0.09 seconds. OK`. The proposal run used the exact source SHA above. The diagnostic exited 0. Native compiles emitted a findlib duplicate `digestif.cmi` interface warning; no compiler or runtime error occurred.

These are direct native links of test sources to existing installed libraries, not a Dune gate claim. No broad build, Dune invocation, library rebuild, parallel OUnit runner, or production change was needed. The smallest next integration gate, after explicit acceptance and a root-supplied slot, is the existing root command `timeout --kill-after=30s 300 dune exec -j1 test/test_call_cps.exe -- -runner sequential`. It was intentionally not rerun in the frozen root for this proposal.

[Native command records](/private/tmp/cabol-completion-20260908/call-cps-location-proposal/native-results.json) contain exact argv, cwd, UTC completion, elapsed time, exit status, and source hashes. Each command has its own retained `*-compile.stdout`, `*-compile.stderr`, `*-run.stdout`, and `*-run.stderr`. [Static checks](/private/tmp/cabol-completion-20260908/call-cps-location-proposal/static-checks.json) record fixture/suite/branch preservation, tested-source identity, final-root state, and hashes/real paths of the linked CABOL `.a`/`.cmxa` archives. `git diff --check` exited 0. `git diff --name-only` returns only `test/test_call_cps.ml`.

**Retained initial evidence**

Original files remain at `/private/tmp/cabol-completion-20260908/final-c9a9da1cd-compiler-gates/call_cps/`. The original stdout still reports 9 failures among 115 tests. Its SHA-256 is `5a84f175415f83628fe8218c5ad1af749eacf2e9c32d82c8036594875c031900`. Original stderr SHA-256 is `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`. Original result.json SHA-256 is `b9e53a3d898ed0c389a0531873f7bb00dfbe228f1b86e779e8ae8ae2bdb5d2c2`. The proposal results do not replace those failures or change frozen final qualification status.

Independent read-only gpt-6-astra review (xhigh, fresh context) found no changes required. It confirmed the exact tested source, unchanged semantic branches, paired controls, and the stated nested-wrapper coverage limit. The review ran no builds or test executables and made no edits. Its full response is retained verbatim in [independent-review.md](/private/tmp/cabol-completion-20260908/call-cps-location-proposal/independent-review.md). Acceptance and integration remain with the controller/supervisor.
