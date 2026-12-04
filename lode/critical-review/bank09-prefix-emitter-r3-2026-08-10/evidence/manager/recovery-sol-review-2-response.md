REVISE

- Recovery is permissible in principle: it preserves both consumed slots, uses only `s1-red` and `s1-matrix`, conservatively totals 350,000 ms under the original 360,000 ms S1 cap, and permanently records the red-first breach ([RECOVERY-WORK-ORDER.md:163](.glm-wo/bank09-t0-r3/RECOVERY-WORK-ORDER.md:163), [RECOVERY-WORK-ORDER.md:443](.glm-wo/bank09-t0-r3/RECOVERY-WORK-ORDER.md:443)).

- Immutable-state validation still misses staged changes. `git diff --name-only` checks only worktree-versus-index dirt, so an unrelated staged ACL violation can evade the claimed exact tracked-dirty-set gate ([RECOVERY-S1-RED.py:175](.glm-wo/bank09-t0-r3/RECOVERY-S1-RED.py:175), [RECOVERY-WORK-ORDER.md:222](.glm-wo/bank09-t0-r3/RECOVERY-WORK-ORDER.md:222)). Validate both cached and uncached diffs, or exact porcelain status.

- Preflight/argv attestation remains partly declarative. Both scripts write hard-coded `topLevelArgv` values without proving they were invoked through that timeout/interpreter; the red checks only its option arguments. A bare Python or copied-script invocation can still claim the canonical outer argv ([RECOVERY-PREFLIGHT.py:38](.glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT.py:38), [RECOVERY-PREFLIGHT.py:103](.glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT.py:103), [RECOVERY-S1-RED.py:74](.glm-wo/bank09-t0-r3/RECOVERY-S1-RED.py:74), [RECOVERY-S1-RED.py:380](.glm-wo/bank09-t0-r3/RECOVERY-S1-RED.py:380)). The red also does not pin the preflight script’s supplied SHA-256.

- The claimed independent validation of “every receipt field” omits `startUtc`, `endUtc`, and the exact key set; a fabricated receipt lacking timestamps can pass the current predicate ([RECOVERY-WORK-ORDER.md:137](.glm-wo/bank09-t0-r3/RECOVERY-WORK-ORDER.md:137), [RECOVERY-S1-RED.py:199](.glm-wo/bank09-t0-r3/RECOVERY-S1-RED.py:199)).

- The installed-body red calls the real publisher, but disables validation and supplies no schema-shaped installed graph: nodes are top-level and `installedRoot` has `id` instead of `exprRoot`/`typeRoot` ([RECOVERY-S1-RED.py:290](.glm-wo/bank09-t0-r3/RECOVERY-S1-RED.py:290), [RECOVERY-S1-RED.py:300](.glm-wo/bank09-t0-r3/RECOVERY-S1-RED.py:300)). Use two valid mapped-success fixtures so the “structurally different installed graphs” claim is non-theatrical.

If these bindings are repaired and every matrix, manager audit, and complete-diff review passes, the exact `RECOVERY-S1-PASS` statement is honest; original S1 remains process-deviated, and B-T0/S2–S5 remain unpassed.
