FAIL

The current boundary remains honest: the diff is limited to three authorized paths, the wrapper is unchanged, the manifest has 0 `example`, 16 `test-only`, 0 `absent`, and the report remains RED. However, M‑V4 is not promotable.

## Ranked blockers

1. **Critical — the schema cannot represent the authorized public CLI routes.**

   The route validator permits only a small literal whitelist and forces the compile selector to `compile` ([checker:658](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:658), [checker:748](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:748)). It rejects:

   - AdaBasic `program compile` and `native evidence` ([work order:212](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:212)).
   - PasCard `--source-map` ([work order:281](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:281)).
   - CardaLog `--native bounded-auth` and `--source-map` ([work order:343](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:343)).

   Conversely, the validator checks token membership, not the required prefix and order, so a wrongly ordered route made only from allowed tokens can pass schema validation. The synthetic generic route does not prove the planned public argv contracts.

2. **Critical — there is no live invalid-source diagnostic route.**

   V3 permits a `located` diagnostic inside an ordinary runtime vector ([checker:829](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:829)). The engine runs only group compilation and semantic runtime vectors ([checker:1861](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:1861)). It never invokes a distinct invalid-source command.

   The synthetic tool demonstrates the false green: it emits a location for a semantic `Failure` ([checker:2140](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:2140)), and the fixture attaches that location to its negative vector ([checker:2346](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:2346)). Thus the reported synthetic 16/16 contains no located invalid-source parse/check failure.

3. **Critical — the raw public receipt does not bind IDs or digests.**

   The exact receipt field set omits group ID, vector ID, group digest, and execution-binding digest ([checker:1730](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:1730)). After accepting the receipt, the checker adds those values in a private envelope ([checker:1837](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:1837)).

   This is precisely the disconnected-envelope design forbidden by M‑V4. Canonical JSON checking does not repair missing authority fields.

4. **Critical — Unit consumption and opposite-binding controls remain unsound.**

   Unit “source review” is four arbitrary regular expressions searched inside the contract source itself ([checker:792](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:792)). The fixture passes by inserting marker strings such as `PARSER_SEAM=TOKEN_PARSER` into its contracts ([checker:2287](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:2287)). It does not inspect or bind the actual public CLI parser and consumption code.

   Opposite execution also changes both `typed_input` and authoritative `expected` data ([checker:1874](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:1874)). The trial retains the original, now-stale execution digest, but that digest is absent from the receipt. It therefore does not hold the original vector authority fixed while changing only the binding.

5. **High — not all validated authorities are executed, and typed variants are not exact.**

   Manifest validation accepts every sample in a cell ([checker:1130](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:1130)), but live execution selects only `cell["samples"][0]` ([checker:1913](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:1913)). A second structurally valid sample whose public route fails live is never executed and cannot prevent GREEN.

   Typed bindings also do not reject extra keys ([checker:687](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:687)). For example, an arguments binding with an extra private field passes, while `v3_binding_identity` silently drops that field ([checker:715](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:715)).

6. **High — cost, fingerprint, and Flat receipt facts are insufficiently typed.**

   A receipt policy accepts any JSON `value`, including `null`, empty strings, or malformed cost objects ([checker:724](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:724)). Live validation only compares that value for equality ([checker:1747](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:1747)). A tool that consistently emits `"cost": null` and `"fingerprint": null` can pass all four determinism runs without providing the required typed facts.

7. **High — signal supervision is not signal-safe.**

   The Python signal handler directly calls `cleanup_all` ([checker:1558](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:1558)). That method acquires the same non-reentrant lock used by registration, unregistration, and restore ([checker:1532](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:1532), [checker:1603](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:1603)). A signal delivered while the main thread holds that lock can deadlock inside the handler, preventing bounded TERM/KILL/reap cleanup.

8. **High — mandatory mutation coverage is substantially absent.**

   The live fault list is limited to 16 cases and every fault runs only the first FC file-binding sample ([checker:2725](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:2725), [checker:2737](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:2737)). It does not execute mandatory controls for:

   - noncanonical, duplicate-key, malformed, or partial raw receipts;
   - receipt group/vector IDs or either digest;
   - every receipt field;
   - Unsupported or non-Unit Success;
   - ignored arguments and Unit bindings;
   - serial or parallel divergence;
   - surviving descendants or cleanup failure;
   - signal during the parallel pool;
   - pre-existing outputs, symlinks, hardlinks, same-inode aliases, unexpected entries, or repository inputs as outputs.

   The two output mutations are schema-only escape and alias edits ([checker:2704](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:2704)). The summary print at [checker:2754](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a1-20260812/scripts/test/family/check_language_sample_parity.py:2754) overstates what executed.

## Smallest materially different attempt-2 architecture

Use one exact `ExamplePlan`:

- Exact, closed schemas for groups, vectors, typed variants, and public routes. Reject unknown fields. Require source-set, group-reference, and vector-reference equality.
- Represent exact ordered public argv tokens, with exact prefix and placeholder counts, without the current restrictive literal whitelist.
- Add a distinct invalid-source authority and live route with exact exit, stderr, path, line, column, and code.
- Require the canonical raw receipt itself to include group/vector IDs and both checker-computed digests.
- Bind Unit review to exact facts from the real CLI implementation source and live missing-token behavior, not contract-source regex markers.
- Execute every sample, group, vector, diagnostic, and opposite-binding trial. Pass the substituted binding and opposite expectation separately without mutating the vector.
- Use a signal handler that only sets an event or writes a self-pipe. Let the main supervision loop perform TERM, grace, unconditional KILL, reap, and group-disappearance checks.
- Add a table-driven mandatory live mutation matrix covering every listed receipt, binding, output, process, cleanup, and parallel-signal case.

I ran no build, test, self-test, Make target, checker mode, generator, syntax check, mutation, or public CLI. I made no edits, generated no files, and did not commit or push.
