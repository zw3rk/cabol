# GPT-5.6-sol xhigh PasCard purpose/atomic final review

**Date:** 2026-08-30  
**Reviewer:** fresh GPT-5.6-sol xhigh subagent  
**PasCard range:** `df2ee09a3..5ec8debce`  
**Controller substrate:** through `cf32e8e70`

The review below is preserved verbatim.

---

APPROVE — no material blocker in PasCard `df2ee09a3..5ec8debce` or controller substrate through `cf32e8e70`.

Key review results:

- Source purpose takes precedence over the API purpose and emits the runtime guard.
- Fixed `SignedBy` plus `Validity_datum` preserves both legs and source order. The general E022 viability scan selects exact refusal spans for invalid fields, duplicates, and invalid SHA-256 operands.
- All conjunctive legs remain load-bearing. The datum shortcut has an explicit Spending guard.
- Recursive `ACCEPT` terminality, output/config/filename propagation, real `PROGRAM` line-0 provenance, and emitted-coordinate map validation are covered.
- `V2_teaching` and `Datum_bound` preserve the 4c769 installed API.
- `Datum_bound_core`, `V2_teaching_core`, `Purpose_gate_names`, CLI support, and the atomic publication helper do not enter the installed package.
- Atomic publication uses reserved unique same-directory temporary files, stages both artifacts before mutation, cleans partial allocation, and restores sentinels on backup-2 or publish-2 failure exactly once.
- Ordinary CLI diagnostic failures write no stdout and publish no artifacts under cost, blueprint, map, and combined flag cases.
- Source Map v3 semantic names were preserved. I did not impose an emitted-token-name rule.
- The 27-commit lane is clean, trailer-free, passes `git diff --check`, and changes only allowed backend/PasCard paths. No golden or map-size pin changed.

Independent commands:

```text
timeout 1200 nix develop -c dune exec test/pascard/test_purpose_leg_truth.exe -- -runner sequential
PASS: 27/27

timeout 1200 nix develop -c dune build @install
PASS

timeout 600 nix develop -c dune exec test/pascard/test_installed_elements_client.exe -- -runner sequential
PASS: 4/4

rg -n -i 'datum_bound_core|v2_teaching_core|cli_atomic_publish|pascard_cli_support' _build/default/cabol.install
No matches

find -L _build/install/default -type f -print |
  awk 'tolower($0) ~ /(datum_bound_core|v2_teaching_core|cli_atomic_publish|pascard_cli_support)/'
No matches

timeout 600 nix develop -c make test-family-native-identity
PASS: 4/4

timeout 1200 nix develop -c make test-pascard
Only the approved inherited FC05 pin failed:
expected map_chars 40357, actual 40202
```

Controller substrate checks at `cf32e8e70`:

```text
timeout 1200 nix develop -c dune exec test/backend/test_residual_sc_fragment.exe -- -runner sequential
PASS: 70/70

timeout 1200 nix develop -c dune build @install
PASS

timeout 1200 nix develop -c make test-common-findlib-link
PASS: fresh byte/native installed clients and negative META-link check

Manifest and installed-tree scans for purpose_gate_names
No matches
```

One separate controller integration rebaseline remains. `make test-family-portfolio` passed 26/27 and intentionally tripped its stale byte-census assertion: actual differing fixtures are now `FC00..FC07`, while the expected list is `FC01..FC07`. Update `test/family/test_portfolio.ml` to add `FC00-always-accept` and revise the nearby stale explanation. This is the documented tripwire for a frontend gaining its own lowering; it is not a PasCard lane defect.
