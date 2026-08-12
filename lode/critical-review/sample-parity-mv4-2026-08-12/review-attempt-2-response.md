FAIL

Attempt 2 is not promotable. The manager’s rejection is correct. The current matrix remains honestly 0 `example` / 16 `test-only`, but the checker cannot accept or audit a future public 16/16 manifest through its normal product path.

## Conclusion-by-conclusion disposition

| # | Disposition | Evidence |
|---|---|---|
| 1 | Confirmed | `validate_example_sample` unconditionally rejects non-fixture examples at [checker:404](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:404). `validate_manifest` calls it without the bypass at [checker:472](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:472). The manager’s executable reproduction is at [manager_false_green.py:20](/tmp/cabol-sample-parity-mv4-a2-manager-20260812/manager_false_green.py:20). |
| 2 | Confirmed | Generic validation hard-codes 0 examples and 16 test-only cells at [checker:478](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:478), contrary to the required separation at [WORK-ORDER.md:87](/tmp/cabol-sample-parity-mv4-a2-manager-20260812/WORK-ORDER.md:87). |
| 3 | Confirmed | Route validation checks only prefix, language, selector occurrence, placeholders, and a small hidden-flag list at [checker:187](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:187). It has no frozen per-language token template. The manager inserts an arbitrary literal successfully at [manager_false_green.py:32](/tmp/cabol-sample-parity-mv4-a2-manager-20260812/manager_false_green.py:32). |
| 4 | Confirmed | Unit review checks only file facts, substring presence, and non-overlapping lines at [checker:329](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:329). It does not bind roles or the invoked executable. The manager’s unrelated-line proof is at [manager_false_green.py:42](/tmp/cabol-sample-parity-mv4-a2-manager-20260812/manager_false_green.py:42). |
| 5 | Confirmed | `run_sample` executes each declared vector unchanged at [checker:803](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:803). There is no original-authority/opposite-binding trial. |
| 6 | Confirmed | Twelve controls are bulk-marked without execution at [checker:1104](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:1104). Five argument/Unit controls are skipped and marked at [checker:1123](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:1123). `descendant-survives` is marked directly at [checker:1136](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:1136). |
| 7 | Confirmed | Test-only validation is reduced to a few list/path checks at [checker:408](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:408). The accepted base’s evidence, portfolio, omission, capability, runtime, inventory-determinism, and mutation functions were deleted. This repeats the prior regression documented at [review-attempt-2-response.md:60](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/lode/critical-review/sample-parity-mv3-2026-08-12/review-attempt-2-response.md:60). |
| 8 | Confirmed, with additional seams | Inventory build and probes bypass `LiveEngine` at [checker:503](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:503). Signal handlers are installed only inside the engine at [checker:665](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:665). The wake pipe is never registered or drained. Parallel worker threads, not the main thread, perform cleanup. |
| 9 | Partly refuted, but still blocking | Origin IDs and bindings are parsed from argv, and `CABOL_FIXTURE_FAULT` supplies faults only at [checker:899](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:899). However, the fixture labels input-length and artifact-length formulas as measured cost and labels pretty/compact/map bytes as Flat facts at [checker:916](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:916). The checker constructs the same invented expectations at [checker:984](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:984) and [checker:998](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:998). |
| 10 | Refuted as a product claim | The private self-test does execute its 16 synthetic samples at [checker:1013](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:1013). The normal audit/completeness path never invokes `LiveEngine`; it runs only inventory probes at [checker:1176](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:1176). Its equality check globally replaces root strings in serialized data at [checker:825](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:825), rather than comparing an exact structured projection. |

## Ranked blockers

1. Critical — public promotion is both rejected and unexecuted.

   Removing only `fixture=False` and the 0/16 assertion would still not fix the checker. `--audit` and `--completeness` have no example-execution call. The candidate therefore has a private demonstration engine, not a product engine.

   It also requires exactly one sample per cell at [checker:471](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:471). This contradicts the requirement to execute every validated sample rather than silently narrow the schema.

2. Critical — the control ledger is ceremonial.

   The reported `executed=81 mandatory=78` from Luna’s [raw response:11](/tmp/cabol-sample-parity-mv4-a2-manager-20260812/luna-attempt2-raw/response.md:11) is set membership, not execution evidence.

   Several receipt-field controls also reuse `wrong-group`, which mutates only `artifact_group_id`; route, artifacts, map, fingerprint, cost, Flat, and diagnostic are then each credited as separate controls at [checker:1106](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:1106). `per-stream-cap` and `combined-cap` use the same flood. Because the per-stream check runs first at [checker:621](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:621), that execution cannot prove the combined-cap branch.

3. Critical — route validation is both too permissive and incompatible with frozen routes.

   Besides accepting extra literals, the schema requires explicit compact and map path placeholders in every compile and runtime argv at [checker:288](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:288) and [checker:316](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:316).

   That does not match the frozen public commands:

   - AdaBasic owns `ARTIFACT` and the natural `ARTIFACT.map` sidecar at [work orders:212](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:212).
   - PasCard uses `--source-map` and a derived map path at [work orders:281](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:281).
   - CardaLog uses `--native bounded-auth`, with no compact argv output at [work orders:343](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/lode/language-family/SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:343).

   The temporary fixture’s uniform `--compact --map --runtime-binding` interface is therefore not a faithful proof that planned public routes are representable.

4. Critical — evidence digests and cross-language identity are incomplete.

   `binding_digest` includes only group digest, typed input, and route at [checker:277](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:277). It does not bind `vector_id`, expected outcome, diagnostic, or cost. This violates the required ID and evidence binding.

   No registry enforces exact FC `(cell, vector-id)` file identity across languages. Binding distinctness is checked only within one sample at [checker:396](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:396), while `fc-cross-language-binding-divergence` is merely bulk-marked.

5. High — accepted v2 truthfulness was replaced, not extended.

   The base object had substantive laws at:

   - `5bf7e950:checker:218–520` — evidence, vectors, runtime contracts, observations;
   - `5bf7e950:checker:614–863` — portfolio, exact omissions, test-only commands, capabilities;
   - `5bf7e950:checker:948–1154` — twice-run inventory and example execution;
   - `5bf7e950:checker:1287–1558` — accepted mutation and report controls.

   The candidate deletes these and validates neither `state_semantics`, `required_portfolio`, baseline gates, language gates, test-only commands, retained evidence, cell route identity, checks, nor capabilities. Omission validation is again one-way at [checker:460](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:460).

   The accepted report was also not kept intact. Its precise two-root/exact-byte inventory statement was weakened to “actual worktree and bounded public CLI” at [report:63](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/lode/language-family/SAMPLE-CONTRACT-PARITY.md:63).

6. High — source review and binding-consumption proof are not real.

   The implementation path is not bound to the executable selected by the route. The fixture actually selects its implementation by prepending a temporary directory to `PATH` at [checker:1016](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:1016). The reviewed Python file, shell launcher, claimed `dune` executable, and runtime route do not form a validated provenance chain.

   File and argument opposite-binding trials are absent. Unit missing, duplicate, renamed, and ignored-token trials are credited without process execution.

7. High — supervisor and output inventory remain unsafe or incomplete.

   - The inventory build uses raw `subprocess.run`, without process-group cleanup or output caps.
   - The signal wake FD created at [checker:534](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:534) is never registered with the selector.
   - Worker threads observe the signal flag and clean their own children at [checker:608](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:608); the required main-thread cleanup coordinator does not exist.
   - TERM grace waits only while the direct child is alive at [checker:553](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:553). If the root exits while a descendant remains, KILL is immediate rather than after a group-based grace.
   - Output inventory includes only entries for which `is_file()` or `is_dir()` succeeds at [checker:726](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/scripts/test/family/check_language_sample_parity.py:726). An unexpected broken symlink, FIFO, or socket is ignored.
   - Artifact and map bytes are checked after compile, but not after each runtime vector. A runtime can mutate outputs after the expected receipt is prepared.

The static current boundary itself remains correct: [the generated report](/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv4-a2-20260812/lode/language-family/SAMPLE-CONTRACT-PARITY.md:8) records 0/16 RED.

## Counterexample-first red suite

Create these as individually executable cases, for example through `--self-test-case NAME`. A case ID may enter the ledger only after a structured rejection or live child observation is returned.

Generic/product boundary:

- `generic-v3-example-no-fixture`
- `generic-v3-live-16-green`
- `default-current-boundary-0-16`
- `normal-audit-executes-every-example`
- `normal-audit-executes-second-sample`

Frozen routes:

- `route-accept-adabasic-native`
- `route-accept-pascard-native`
- `route-accept-cardalog-native`
- `route-accept-karda-native` after its exact argv is frozen
- `route-reject-extra-literal`
- `route-reject-wrong-order`
- `route-reject-wrong-executable`
- `route-reject-wrong-subcommand`
- `route-reject-hidden-outcome-token`

Binding and Unit:

- `opposite-file-binding-original-authority`
- `opposite-arguments-binding-original-authority`
- `ignored-file-binding-live`
- `ignored-arguments-binding-live`
- `unit-missing-live`
- `unit-duplicate-live`
- `unit-renamed-live`
- `unit-ignored-live`
- `unit-review-reject-unrelated-lines`
- `unit-review-binds-invoked-implementation`

Accepted v2 laws:

- `v2-required-portfolio-duplicate`
- `v2-omission-missing`
- `v2-retained-evidence-empty`
- `v2-test-only-command-arbitrary`
- `v2-baseline-gates-missing`
- `v2-capabilities-missing`
- `v2-inventory-second-run-diverges`
- `v2-generated-before-completeness`

Evidence and equality:

- A parameterized `receipt-field-FIELD-live` with one fresh process for each receipt field.
- `binding-digest-vector-id`
- `binding-digest-outcome`
- `binding-digest-cost`
- `fc-cross-language-file-divergence`
- `invalid-source-cross-language-borrow`
- `cost-measured-without-tool-provenance`
- `flat-observed-without-sidecar-provenance`
- `runtime-mutates-artifact-after-receipt`
- `parallel-map-divergence-consistent-receipt`
- `all-trials-structured-projection-equal`

Supervisor and outputs:

- `per-stream-cap-one-stream`
- `combined-cap-split-streams`
- `root-exit-descendant-survives`
- `cleanup-failure-retains-registry`
- `parallel-signal-cleans-all-pgids`
- `inventory-signal-cleans-child`
- `unexpected-broken-symlink`
- `unexpected-fifo`
- `preexisting-output`
- `hardlink-same-inode-alias`

## Smallest materially different architecture

1. Start a new worktree from exact `5bf7e950`. Copy no code from either rejected attempt.

2. Keep the accepted checker, wrapper, Make targets, current manifest facts, report renderer, report bytes, inventory runner, and v2 self-tests. Refactor only enough to expose:

   - `validate_manifest_v3_generic(...)`;
   - `assert_current_repository_boundary(..., examples=0, test_only=16)`;
   - `run_validated_examples(...)`.

   The generic function must accept both the real current 0/16 manifest and a public-path synthetic 16/16 manifest. The count assertion must never be inside generic validation.

3. Add checker-owned route profile IDs. Each profile freezes the complete executable, subcommand, token order, binding insertion point, output derivation, and approved origin-binding suffix. Manifest argv must equal the selected profile after placeholder rendering. Do not use a token whitelist.

   Freeze Karda’s complete route in the work order before implementation. It is not fully specified in the present remaining-work document.

4. Bind the full authority graph:

   - group digest: group ID, source identity, compile profile/version, output roles and bytes, map, fingerprint, Flat policy;
   - binding digest: vector ID, group ID/digest, typed input, runtime profile/version, expected outcome/diagnostic, and cost policy;
   - opposite trial: unchanged original authority digest plus a separate checker-derived executed-binding digest and trial ID.

5. Use one main-thread, selector-based supervisor for builds, inventory, invalid checks, serial runs, and parallel runs. Do not use worker-owned cleanup. Register the self-pipe. On every completion path: TERM all PGIDs, wait on PGID disappearance, KILL all remaining PGIDs, reap direct children, then verify disappearance.

6. Store a structured `TrialResult` containing source bytes, typed input bytes/tokens, output bytes by role, directory entries from `lstat`, raw receipt bytes, parsed receipt, exit classification, cost/Flat provenance, and cleanup facts. Normalize only declared path fields and route placeholder positions. Never perform global byte replacement.

7. Use typed `Uncosted` and `Unavailable` values in the synthetic fixture unless it invokes a real cost or Flat-producing tool. A measured or observed variant must bind the emitting tool/sidecar and its raw bytes.

8. Replace the free-form execution set with separate structured, live, and positive-coverage ledgers. The only API that records a control must require its rejection/trial object. Meta summaries such as “16-cell green” are not mandatory negative controls.

One live fault may support multiple assertions only when the assertions observe the same real event. For example, `parallel-signal-cleanup` may assert signal classification, TERM/KILL, reap, empty PGIDs, and empty registry from one signal execution. A hardlink can be one compound `hardlink-same-inode-alias` control. The 16-cell positive run may supply the invalid-source and serial/parallel coverage summaries if the ledger contains all 16 observation records.

Distinct processes are required for each receipt-field corruption; each exit class; signal versus timeout; per-stream versus combined cap; ignored file, arguments, and Unit bindings; missing, duplicate, and renamed Unit tokens; source versus input mutation; serial versus parallel divergence; descendant survival; forced cleanup failure; and parallel-pool signal. One early rejection must not be credited to later checks that never ran.

## Review scope

I made no changes. I did not import or execute the candidate checker, run its mutation harness, run builds, tests, generators, Make targets, public CLIs, or process/signal fixtures. I did not commit or push. I used only read-only file, Git-object, diff, status, hashing, and transcript-inspection commands.

## A3 architecture/work-order amendment

- Current condition: attempt 2 reproduces honest 0/16 RED but cannot promote or audit public examples.
- Root cause: it replaced the accepted trust boundary, coupled generic validation to the phase assertion, and treated control names as execution evidence.
- Target: unchanged accepted v2 truth plus an additive generic v3 layer that accepts live public 16/16 without a private bypass.
- Countermeasure: exact route profiles, complete origin digests, one main-thread supervisor, structured trial results, and evidence-backed control ledgers.
- First action: start fresh at `5bf7e950` and land the named red counterexamples before implementation.
- Acceptance: unchanged current report and 0/16 RED; generic public-path synthetic 16/16 GREEN; all accepted v2 controls; distinct mandatory live mutations; then fresh cleared-context Sol xhigh review.
