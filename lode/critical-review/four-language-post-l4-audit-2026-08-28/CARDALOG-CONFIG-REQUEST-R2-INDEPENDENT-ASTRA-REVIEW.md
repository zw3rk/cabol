APPROVE — the narrow config-request repair. No blocking findings remain in the reviewed ranges. R2 fixes the prior verified Fixture_residual scope regression while retaining the intended Residual diagnostic repair. This approval does not qualify the whole candidate or replace the controller's full gate.

Reviewed on 2026-09-08 in `/Users/angerman/Projects/zw3rk/cabol-cardalog-astra-completion-20260908`:

- Candidate: `ee3f54085858f0ad95faec7b2d816faba3499837`.
- Exact R2: `0a8b39e6533b1a1da828a837de15951a0609be6f..ee3f54085858f0ad95faec7b2d816faba3499837`.
- Combined config repair: `27eb489efc1b4ab1161e503e24325eb141403032..ee3f54085858f0ad95faec7b2d816faba3499837`.

HEAD and clean worktree state were checked at entry and before writing this report. Read root CLAUDE.md, CARDALOG-CONFIG-REQUEST-R2-ASTRA-REPAIR.md and the previous CARDALOG-CONFIG-REQUEST-INDEPENDENT-ASTRA-REVIEW.md. No CONTEXT.md exists at the root, src, src/cardalog, src/backend, test or test/cardalog. No repository edits, provider calls, nested agents, push, full install, full lane or whole-repository/security review occurred. Only this report and temporary copied/native controls and evidence were written outside the worktree.

The resolved-mode boundary is correct. At `src/cardalog/residual_sc_narrowing.ml:1791`, mapped output-context optimization remains the first match case. Only `None when residual_mode = Arts.Residual` reads the private unmapped request. Every other unmapped mode retains the historical O1 fallback. This is the resolved mode: `Residual_sc_surface.try_compile` scans the directive, calls `Dsl.resolve_mode`, then passes that value to narrowing (lines 2280–2312). It is not a check against raw source text or the optional Backend_config residual_mode field.

For Fixture_residual, the combined source diff therefore reconstructs the same backend configuration as the original base, including O1, with the same program, source-map inputs and remaining fields. The shared backend's O3 minimum remains limited to `Some Residual, false` (`src/backend/compile.ml:339`). Thus forwarding O0/O2/O3 no longer changes Fixture_residual code or metadata. The executable fixture matrix confirms effective O1, Fixture_residual stamp, None map and complete equality with the absent-config outcome for all four explicit no-map requests. Equality includes the UPLC AST, pretty and compact text, structural report, build fingerprint, residual mode, effective optimization, map and diagnostics; it filters no fields. Historical preservation is supported by that current baseline comparison plus the exact source/config equivalence to the original base. I did not rebuild and compare a historical executable.

For default and explicit Residual, the request reaches the unchanged backend diagnostic logic. O0/O1/O2 report the exact requested level; O3 has no spurious force diagnostic. All four remain effectively O3 with None maps and artifacts equal to absent configuration. The explicit-mode control appends `mode(residual).` and compares the entire outcome with the implicit-mode source. This preserves existing token coordinates. The recorded rejected draft prefixed a line and compared location-bearing ASTs across shifted tokens; the final additive control preserves the stronger full equality without changing any protected assertion. The prior raw-program control still connects absent Surface configuration to direct narrowing compilation.

Mapped requests retain their old branch and precedence. The fixture controls exercise mapped O0–O3, require the requested effective level, Fixture_residual stamp and a present map, and compare complete outcomes across interleaved fixture/residual/mapped calls. Existing mapped Residual tests cover exact occurrence ownership, UPLC/map consistency, repeated full artifacts and source-layout controls through O0–O3. These are bounded fixture checks and unchanged branch construction, not an exhaustive historical CLI/map corpus comparison.

Scope remains narrow. R2 changes only residual_sc_narrowing.ml (3 additions, 2 removals) and adds 47 test lines. Its first commit, ef98fe375, is test-only; ee3f54085 is source-only. The combined repair changes three implementation files and one test file: cardalog_public_private.ml, residual_sc_narrowing.ml, surface.ml and test_b05_origins.ml. No .mli, Dune, CLI, backend, other-lane source, example, golden, artifact record or protected interface expectation changes. Both exact-range `git diff --check` commands exited 0.

The private context stores only `Optimization_level.t option`. Surface installs it only around an explicit no-map narrowing request. There is one consuming read, now guarded by resolved Residual. The module was already a Dune private_module. `Fun.protect` restores the exact previous domain-local value. The context creates no output context and forwards no additional config fields. Target, language identifiers, pretty setting, source files, locations, mode resolution and remaining backend defaults retain their prior construction. This does not approve general config compliance for other fields or modes.

Test preservation and RED/GREEN evidence passed independent checks:

- Removing only the new fixture helper/comment and its four registrations reproduces the entire 0a8b39e65 test file byte for byte: all prior 11 tests remain unchanged.
- Removing only the preceding request helper/comment and its registrations also reproduces the original 27eb489ef file byte for byte: the original seven tests remain unchanged.
- The committed ef98fe375 RED test file equals the candidate test file byte for byte.
- Preserved `cardalog-config-request-r2/red-final.stdout` records 15 tried, zero errors, exactly three failures: Fixture_residual O0/O2/O3 complete baseline equality. O1 and all previous 11 pass. The recorded command is `timeout 180 dune exec -j1 test/cardalog/test_b05_origins.exe -- -runner sequential`, exit 1, outer 12.816 seconds, OUnit 9.02 seconds. This RED is inspected author evidence, not an independent historical rerun. The earlier draft red.* evidence is distinct from frozen red-final.*.
- Preserved GREEN records the same command, exit 0, 15/15, outer 27.678 seconds, OUnit 19.75 seconds.

I independently verified all three attestation SHA256 entries: changed narrowing source, test source and existing native executable. Relevant current source/test bytes also match their _build/default copies. I copied the attested executable outside the repository and ran this exact command with Python subprocess timeout 120 seconds and the evidence directory as cwd:

```text
/private/tmp/cabol-completion-20260908/cardalog-config-r2-independent-5i6ojtwg/test_b05_origins.exe -runner sequential
```

Result: exit 0, 15/15, OUnit 2.89 seconds, outer 3.364 seconds. These timings record execution only; they are not performance comparisons. Full stdout/stderr, argv, hashes and byte-preservation results are in b05.stdout, b05.stderr and verification.json in the independent evidence directory.

I also copied the previous independent context_control.ml unchanged, relinked it against the current native archives, and ran it. Link exited 0 in 1.615 seconds under a 60-second bound; execution exited 0 in 0.634 seconds under a 30-second bound. It checks return-value preservation, nested success, nested and outer exception restoration, one child domain's isolation, mapped O2 precedence while unmapped O0 is active, and output-context separation/restoration. Exact link/run argv, outputs and timing are in context-control.json beside the copied source. This is a small native control, not a concurrency stress test or installed-client gate.

All three complete inferred source interfaces remain unchanged. I independently reran each preserved `ocamlc.opt -i` command with the existing candidate include paths and `-open Cabol_cardalog`, under a separate 30-second bound. Each exited 0. Every full output equals both the supplied inferred output and the unchanged H11 protected hash in test_ox_h11_installed_client.ml:

| Unit | Complete inferred-output MD5 |
|---|---|
| residual_sc_narrowing | b37d938cc41caf0ec241b9849ee12bdd |
| residual_sc_surface | 24f4fc9bd1f602a29cb837ab2cd25403 |
| surface | eac066ee214c0af817f2b765c47d0f82 |

The H11 expectation file is unchanged across the combined range. Exact inference command arrays, timings, independent complete .inferred.mli bytes and stderr are retained in the independent evidence directory. This proves unchanged inferred public source interfaces for these three units; it does not prove raw CMI identity, old compiled-client reuse or installed archive compatibility. The previous review's binary-interface caveat is not lifted.

Proof limits: no clean candidate/base rebuild, full lane, full install/archive/API gate, installed byte/native-client gate, frozen external CLI/map corpus comparison, production evaluation, performance qualification or PREP_CEK qualification. No new Dune or Nix session was needed. Host_fold preservation is a source-inspection result from the explicit O1 fallback; it is not covered by the new executable matrix. RED was inspected; candidate B05, current native context controls and the three complete source inferences were independently executed. Every added control command was bounded at 120 seconds or less and controls ran sequentially. No oracle or expected hash was refreshed. The controller must schedule the full gate separately; the whole candidate remains unqualified by this review.

Independent evidence: `/private/tmp/cabol-completion-20260908/cardalog-config-r2-independent-5i6ojtwg/`.
Author R2 evidence inspected: `/private/tmp/cabol-completion-20260908/cardalog-config-request-r2/`.
