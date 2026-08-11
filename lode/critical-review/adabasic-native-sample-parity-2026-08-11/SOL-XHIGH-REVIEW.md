FAIL

1. Legacy CLI behavior regressed. [adabasic_main.ml:587](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/src/adabasic/adabasic_main.ml:587) emits no UPLC when `-o` is absent. A live run produced only the 57-byte summary, contradicting [README.md:85](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/examples/adabasic/README.md:85). Ordinary `-o` output is now `0600`, replaces destination inodes/symlinks, and changes legacy residual `--source-map` failure side effects. [test_native_examples.py:331](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/test/adabasic/test_native_examples.py:331) incorrectly treats the new no-artifact behavior as base behavior.

   Smallest repair: retain the legacy writer whenever new evidence flags are absent. Test exact no-`-o` output for both aliases, modes, symlinks, existing files, and source-map failure side effects.

2. Bundle publication is not fail-closed. [adabasic_main.ml:222](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/src/adabasic/adabasic_main.ml:222) performs sequential renames without rollback. `--compact-output ""` passes validation and can publish earlier files before the later rename fails. Concurrent bundles have no lock; the test at [test_native_examples.py:464](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/test/adabasic/test_native_examples.py:464) races identical bytes, so mixed-generation output is invisible.

   Smallest repair: reuse and extend the existing rollback-tested installer at [adabasic_contract_install.ml:72](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/src/adabasic/adabasic_contract_install.ml:72). Add collision locking, `lstat` symlink rejection, late-rename injection, and distinguishable concurrent producers. Do not claim multi-file atomicity.

3. The receipt is incomplete. [test_native_examples.py:413](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/test/adabasic/test_native_examples.py:413) records no exact source path, byte count, source SHA-256, or runtime input. It checks then discards language version and route. The structured artifact lacks full determinism, fingerprint binding, and its own Flat-validation state.

   Missing source facts include:

   - `map_sum.abas`: 653 bytes, SHA-256 `f338bf025fbb7c8d58d00c2f99394d6e602bf5baf9cd3e133b2a1393ffd268d3`
   - `structured_property_gate.abas`: 626 bytes, SHA-256 `9e538e26490d04c1a2a7eb293e8ffa6e924a277e84a71c66591d0c369800dc23`

   Smallest repair: emit and assert one complete structured-artifact receipt, then bind the runtime pair through exact source receipts and outcomes.

4. Runtime and diagnostic checks are not strict. [test_native_examples.py:363](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/test/adabasic/test_native_examples.py:363) uses substrings; `cost: cpu=? mem=?` can pass. The diagnostic test at [test_native_examples.py:579](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/test/adabasic/test_native_examples.py:579) accepts a prefix. Its mutation compares different filenames, so it observes a difference even if code, line, column, and message did not change.

   Smallest repair: require exact parsed outcomes, empty expected stderr, numeric `16100/200` cost, exact diagnostic bytes, and filename-normalized diagnostic mutation assertions.

5. Flat/tool identity is not trustworthy enough. [test_native_examples.py:378](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/test/adabasic/test_native_examples.py:378) permits a fake PluC based on version text, while [test_native_examples.py:77](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/test/adabasic/test_native_examples.py:77) accepts an arbitrary CLI executable. Candidate Flat is never independently compared with PluC’s encoding of the exact artifact. The exposed encoder uses an unbounded shell helper at [smoke.ml:80](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/src/adabasic/smoke.ml:80).

   Smallest repair: pin one real PluC executable for production and validation, use the bounded helper at [basic_pluc_measurement.ml:44](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/src/adabasic/basic_pluc_measurement.ml:44), and compare emitted Flat with an independent encoding. Keep validation explicitly unavailable.

6. Signal cleanup fails during threaded runs. Handlers are installed only for main-thread calls at [test_native_examples.py:157](/Users/angerman/Projects/zw3rk/cabol-adabasic-sample-native-parity-20260811/test/adabasic/test_native_examples.py:157), but concurrency runs in workers. HUP/TERM can terminate the driver and leave process groups alive.

   Smallest repair: install lifetime handlers in the main thread, maintain a synchronized registry of active process groups, and test signals during concurrent commands.

Core semantic files are restored, the product paths satisfy the ACL, `git diff --check` is clean, and no prohibited attribution was found. Do not include the untracked `.manager-adabasic-native/**` evidence in the product commit. No edits, commits, or pushes were made.
