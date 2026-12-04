FAIL

The current 0/16 report is RED and byte-current, but schema v3 cannot accept the planned future examples soundly.

## Ranked blockers

1. Critical — future promotion is impossible, and planned native shapes are rejected.

   `validate_manifest` requires exactly 0 examples and 16 test-only cells on every call. Even after I bypassed example-body validation in memory, an all-example manifest failed with `M-V3 repair boundary must preserve 0/16 examples`. See [check_language_sample_parity.py:554](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:554).

   Three other frozen future routes also fail:

   - PasCard/AdaBasic cannot use the same `--input-unit` token in distinct source groups because typed inputs alone must differ at [line 444](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:444). The work orders prescribe `--input-unit` for both routes at [work order:205](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:205) and [work order:273](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:273). Complete bindings differ through their group/source; typed inputs need not.
   - CardaLog’s required one-group/two-argument shape fails the distinct-group rule at [line 447](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:447). I reproduced this using one source group with `alice` and `mallory`. The frozen shape is at [work order:344](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:344).
   - The pinned PasCard diagnostic has column 0, but the checker requires a positive column at [line 395](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:395). See the exact contract at [work order:290](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:290).

2. Critical — the opposite-binding control does not prove binding consumption.

   `_opposite` returns the already-declared opposite vector at [line 918](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:918). The caller then passes that opposite vector, its route, its classification, and its own typed input to `_run_vector` at [line 945](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:945). This is a duplicate execution of the opposite case. It does not retain the original vector authority while substituting only its binding.

   The fixture weakens this further. `_run_vector` supplies typed input, group digest, source, and route through private environment variables at [line 846](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:846). The shim reads those variables instead of deriving the authority from the rendered public argv at [line 1173](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:1173). A route can ignore `{runtime_binding}` and still pass.

3. Critical — cost and Flat evidence are checker-invented formulas.

   The checker defines:

   - fingerprint as SHA-256 of pretty UPLC;
   - raw Flat as the pretty hash;
   - validated Flat as the compact hash;
   - double-CBOR as the map hash.

   See [line 793](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:793). These are not public tool observations or validated Flat relations.

   Measured CPU is `len(canonical(typed_input))`, and memory is pretty-file length at [line 872](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:872). A genuine lane receipt must copy these formulas instead of reporting measured execution facts.

   Receipts are also not required to be canonical bytes. The code parses any one-line JSON and compares the resulting object, but never checks the received bytes against `canonical(receipt)` at [line 856](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:856).

4. High — artifact-group/vector identity is incomplete.

   The receipt schema omits `vector_id` at [line 326](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:326). Vector objects’ internal `id` fields are never matched to their dictionary keys.

   The validator also never requires every group to be referenced. In memory, a future example with an unreferenced group and two deliberately wrong internal vector IDs passed `validate_example_sample`. The relevant group/vector traversal ends without reference-set equality at [line 418](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:418).

   Output alias checking rejects symlinks but not hardlinks or other same-file identities at [line 773](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:773).

5. High — cleanup is not sufficient for surviving descendants or parallel signals.

   If the direct child exits after TERM while a same-group descendant survives, `terminate_process_group` does not send KILL. It removes the registry entry and only reports that the group remains at [line 690](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:690). The survivor is left running.

   `run_checked` likewise removes the process from the registry before its final disappearance check at [line 665](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:665). `LiveEngine.__exit__` sends KILL but neither reaps direct children nor waits for group disappearance at [line 744](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:744).

   During parallel execution, the signal handler sends TERM and immediately raises while the thread pool can still wait on workers at [line 726](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:726) and [line 987](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:987). There is no bounded TERM→KILL→reap→group-disappearance sequence for the whole pool.

6. High — mandatory runtime mutation coverage is largely absent.

   Runtime mutations cover only receipt group ID, exit 1, output symlink, one parallel map change, output flood, and timeout. See [line 1284](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:1284).

   There are no runtime-produced controls for route/version/source/input substitution, cost or Flat facts, exits 3/137/signals, non-Unit Success, ignored file/argument/Unit bindings, stale digests, hardlink aliases, surviving descendants, cleanup failure, or signal during the parallel phase. The empty-registry assertion at [line 1330](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:1330) starts no process and proves no cleanup boundary.

7. High — accepted v2 truthfulness checks regressed, and the baseline is historically inconsistent.

   Current test-only validation now checks little beyond list shapes and source existence at [line 455](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:455). In memory, all of these mutations passed:

   - duplicate required portfolio entry;
   - missing AdaBasic omission;
   - empty retained evidence;
   - arbitrary test-only command;
   - missing baseline gates;
   - missing capabilities.

   Omission checking is again one-way at [line 524](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:524). The required portfolio is rendered from the manifest at [line 1087](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/scripts/test/family/check_language_sample_parity.py:1087) but is not validated.

   The manifest says the baseline was captured at `2026-08-11T14:45:34Z` from `e27a7ef…` at [language_sample_parity.json:12](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv3-r2-20260812/test/family/language_sample_parity.json:12). Git records that commit at `2026-08-12T00:31:28+07:00`, or `2026-08-11T17:31:28Z`—almost three hours after the claimed capture. The candidate changed the historical base without recapturing the associated facts.

## Smallest sound next architecture

Keep the v3 data split, but replace the acceptance core:

- Separate generic promotable validation from a current-phase assertion. Only the dedicated current-boundary test should require 0/16.
- Restore all accepted v2 inventory, portfolio, omission, baseline, capability, test-only evidence, and generated-report checks.
- Bind exact group and vector IDs into digests and receipts. Require reference-set equality and complete source membership.
- Make the fixture parse the actual rendered argv. Use environment variables only to inject failures, never to carry authoritative evidence.
- Run an opposite control under the original group/vector route, changing only the typed binding. Compare complete bindings, so identical Unit tokens remain valid across distinct source groups.
- Obtain measured cost, Flat, fingerprint, and route/version facts from the public receipt/tool or sidecars. Otherwise require typed `Uncosted`/`Unavailable`.
- Give every group four fresh output roots. Supervise all roots from the main thread with TERM, bounded grace, KILL regardless of direct-child exit, direct-child reap, and bounded process-group disappearance checks.
- Add the complete runtime mutation matrix before accepting another candidate.

## Checks performed

I read all requested instructions, goal/work orders, five prior matrix responses, native-binding-v3 review, attempt-1 review, attempt-2 repair order, full base/current checker, full diff, manifest, generated report, wrapper, and Make consumers.

Read-only checks passed:

- exact three-path working-tree diff; unchanged wrapper is correct;
- strict current JSON load;
- Python AST parse and shell `bash -n`;
- generated Markdown identity in memory;
- current state `0 example / 16 test-only / 0 absent`, RED;
- `git diff --check`;
- no untracked files, bytecode, or attribution trailers.

I did not run Make, builds, generators, self-tests, completeness commands, or public language CLIs. I made no edits.
