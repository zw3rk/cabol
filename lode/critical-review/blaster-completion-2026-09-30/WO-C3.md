# WO-C3 — axiom policy v2 and the bounded live-check contract

Incorporates `WORK-ORDER-COMMON.md`. Frozen shapes: `interfaces-freeze.md`
v1.1 §4 (roles, policy file, live-check contract).

- **Task ID:** C3. **Objective:** implement the role-aware axiom policy v2
  (`cabol.blaster.axiom-policy/v2`) as a versioned policy file consumed by
  the structural allowlist checker, replace the directory-wide deep-pin
  heartbeat exemption with an exact allowlist, enforce required modules, and
  generalize `print_blaster_product_axioms.sh` into the frozen live-check
  contract (bounded, policy-driven, exit-code-honest).
- **Worktree / branch:** `blaster/c3-20260930` @
  `~/Projects/zw3rk/cabol-blaster-c3-20260930` (base: post-B-integration HEAD
  at dispatch).
- **Allowed writes:** `scripts/check_blaster_axiom_allowlist.py`, new
  `scripts/blaster_axiom_policy.json`,
  `scripts/print_blaster_product_axioms.sh`, plus new
  `scripts/test_blaster_axiom_policy_unit.sh` (no Lake).
- **Forbidden:** everything else — notably C1/C2 files, deep-pin Lean sources
  themselves, `Makefile`.
- **Required behavior:**
  1. Policy file: role table per §4 (`product-final`, `pattern-final`,
     `pin-companion`, `lift`, `universal-lift`) with per-role targets and
     transitive-axiom rules (sorryAx/undeclared forbidden everywhere;
     `blaster`-tactic deps recorded-and-permitted everywhere except
     `pattern-final`, which stays strictly constructive). Version string
     `cabol.blaster.axiom-policy/v2`. Existing `ProductPathDemo*` deny-list
     semantics preserved.
  2. Structural checker: consume the policy file; missing required deep-pin
     module (per the frozen per-bank table) fails instead of being optional;
     the directory-wide `deep_pin` heartbeat exemption becomes an exact
     reviewed `set_option maxHeartbeats` site allowlist.
  3. Live-check contract per §4: `print_blaster_product_axioms.sh --workdir
     <dir> --theorem <qualified-id> --role <role> --policy
     scripts/blaster_axiom_policy.json --out <log>` runs `#print axioms` under
     `scripts/run_lake_timeout.sh` (bounded; default 600 s), requires exit 0
     AND the complete expected declaration set AND role-allowlist match;
     missing/partial/unexpected-axiom/failed output ⇒ non-zero exit with the
     reason. Removes the hardcoded two-fixture limitation and bare-PATH
     `lake` (must use the pinned tool resolution path like sibling gates).
  4. Self-tests: structural positives (approved roles) + negatives
     (unexpected transitive axiom via a synthetic import chain fixture,
     missing declaration, `^axiom` decl, `sorry`), plus parse-level tests for
     the live-check contract (argv validation, fake `lake` shim for exit-code
     honesty: success; partial output then failure; missing declarations;
     unexpected axiom). No real Lake in the lane.
- **Bounded verification commands:** `python3
  scripts/check_blaster_axiom_allowlist.py --self-test`; `python3
  scripts/check_blaster_axiom_allowlist.py`; `bash
  scripts/test_blaster_axiom_policy_unit.sh`; `bash -n
  scripts/print_blaster_product_axioms.sh`.
- **Non-goals:** no execution of the live checks against real proofs
  (Wave G/H under controller scheduling), no C1/C2 changes, no new Makefile
  targets (B-FAST aggregates).
