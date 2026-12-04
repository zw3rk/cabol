DEFERRED — M‑V5A was correctly stopped after 2/2 attempts. Attempt 2 is structurally unqualified. No v3 product code should be accepted.

Repository provenance matches: branch `audit/2026-06-17-findings`, HEAD `06e5757dfc48125b8b782f26c7ec50e4b65e467c`. The accepted boundary remains schema v2, 0 `example`, 16 `test-only`, 0 `absent`, completeness RED. I independently confirmed the four accepted blob IDs recorded at `lode/critical-review/sample-parity-mv5a-2026-08-12/README.md:95-100`, generated-report identity exit 0, and direct completeness exit 1.

## 1. Attempt-2 blockers

All four are verified.

1. **Wrong executable prefix — verified.**  
   The accepted checker freezes `("dune", "exec", "--no-build", "--")` at `scripts/test/family/check_language_sample_parity.py:89`, then appends the language at `:337-343`. Attempt 2 intentionally used `dune exec -- <language>` (`attempt-2/luna-response.md:17-22`). The manager recorded all 14 mismatches at `manager/attempt-2-blockers.log:1-15`.

2. **Invented `pascard.eval.v1` — verified.**  
   PasCard dispatch exposes `version`, `parse`, `check`, and `compile`, followed by the unknown-command branch; there is no `eval`: `src/pascard/pascard_main.ml:236-266`. The invented profile is recorded at `manager/attempt-2-blockers.log:16`.

3. **Planned profiles rejected during structural validation — verified.**  
   The preserved candidate calls `assert_profile_executable(runtime)` inside vector validation; see the preserved raw candidate at `attempt-2/luna-stderr.log:41525-41527`. The executable counterexample fails at `manager/attempt-2-blockers.log:17`. This contradicts the required separation at `GOAL-SAMPLE-PARITY-MV5-STAGED-2026-08-12.md:122-127`: planned profiles must validate structurally and be rejected only when execution is requested.

4. **Future evidence profiles have the wrong role — verified.**  
   Attempt 2 labels all three planned evidence profiles `diagnostic` (`attempt-2/luna-response.md:19-21`; `manager/attempt-2-blockers.log:18-20`). These commands are runtime evidence producers: they evaluate Unit or signer arguments and emit vector receipts, as specified at `SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:215-225`, `:284-295`, and `:347-359`. Their vector-authority role must therefore be `runtime`.

There is a minor provenance discrepancy: Luna claimed 40 cases at `attempt-2/luna-response.md:8-10`, but the manager dossier and final log contain 39 cases (`README.md:52`, `:86-87`; `manager/final-independent-gates.log:2-40`). This does not affect rejection.

## 2. Additional missed blocker

**The candidate has no invalid-source/check-profile authority.**

Its exact sample key set is only `id`, `sources`, `artifact_groups`, and `vectors`; see `attempt-2/luna-stderr.log:1720` and `:41466`. Nevertheless, its generic example fixture passes:

```python
plan = validate(make_manifest(root, examples=1, four_languages=False), root)
assert plan.counts == (1, 3, 0)
```

This counterexample appears at `attempt-2/luna-stderr.log:867-886`, and the manager credited it at `manager/final-independent-gates.log:13`. That “example” contains no invalid source, diagnostic profile, located diagnostic authority, or check-route digest.

This violates:

- the common cell boundary at `SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:28-31`;
- promotion law at `:393-399`;
- the exact synthetic requirement at `GOAL-SAMPLE-PARITY-MV5-STAGED-2026-08-12.md:215-216`.

A second related defect is I/O direction: the rejected evidence profiles describe artifact/map as natural outputs, but the future evidence commands must open them read-only and create no product files (`SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:221-224`, `:289-293`, `:352-355`).

## 3. Smallest materially different M‑V6A

Use a clean-room, additive two-file implementation:

- `scripts/test/family/sample_parity_schema.py`
- `test/family/test_sample_parity_schema.py`

Do not import it from the v2 checker and do not modify the v2 JSON, checker, wrapper, or report.

The core model should be:

```text
RouteProfile {
  id,
  availability: current | planned,
  role: compile | runtime | diagnostic,
  language,
  language_version,
  full_argv_template,
  read_roles,
  created_roles,
  typed_binding_contract
}

Sample {
  sources,
  invalid_case,
  artifact_groups,
  vectors
}
```

Key laws:

- Every full template begins with exactly  
  `dune exec --no-build -- <language>`.
- The manifest supplies a profile ID and named authority bindings, never arbitrary argv.
- The pure binder renders exact argv from source, artifact, map, and typed-input authorities.
- Generic validation resolves both current and planned profiles. It never checks executability.
- A separate `require_executable(profile_id)` API rejects `planned`. Later stages call it immediately before process launch.
- A compile profile reads source and creates artifact/map.
- A future evidence profile has role `runtime`, reads source/artifact/map, consumes Unit or arguments, emits no filesystem role, and declares only a future stdout receipt contract.
- Every `example` requires an `invalid_case` with a distinct checked source fact, diagnostic profile, nonzero exit, exact located diagnostic, and digest.
- Profile status, role, complete argv template, I/O direction, binding contract, and diagnostic authority are included in canonical digests.

Freeze only routes supported by current parser code or exact reviewed work orders. In particular:

- Include the four reviewed compile shapes.
- Include only verified diagnostic shapes needed by the schema.
- Include the three exact planned AdaBasic/PasCard/CardaLog evidence shapes as `planned/runtime`.
- Do not include `pascard.eval.v1`.
- Do not invent Karda evidence or common-FC selectors.
- Do not treat current Karda `eval` as parity evidence: it uses dummy Unit and maps `Unsupported` to exit 0 (`src/karda/karda_main.ml:241-282`).

M‑V6A can validate partial and future native plans. A later exact 16/16 synthetic stage must STOP until reviewed exact common-FC and Karda runtime profiles exist.

## 4. Counterexample-first matrix and gates

| Area | Required RED counterexample | Required positive |
|---|---|---|
| Legacy identity | Any byte change in the four v2 files | Exact recorded blob IDs |
| Prefix | Missing/reordered `--no-build --` | Exact five-token language prefix |
| Registry | `pascard.eval.v1`, invented Karda evidence, unknown profile | Exact closed profile inventory |
| Availability | Planned profile rejected by generic validation; planned profile allowed to execute | Planned validates; execution guard rejects |
| Roles | Diagnostic as runtime, runtime as compile, compile as diagnostic | Correct role at each authority edge |
| I/O direction | Evidence claims artifact/map as created outputs | Evidence reads them; creates no files |
| Binding | Unbound placeholder, arbitrary `.uplc` suffix path, artifact/map alias, signer not consumed | Every slot bound to the exact authority |
| Invalid source | `example` without `invalid_case`; reused cell diagnostic; wrong role/location/code | Distinct exact invalid authority per example |
| Typed input | Unit opposite trial, bool-as-int, extra keys, signer mismatch | Unit and arguments bind exactly |
| FC equality | One-language and all-language second-sample divergence | Every occurrence has identical file facts |
| Digests | Mutate prefix, role, availability, I/O direction, source, diagnostic, input, or output without digest change | Every mutation changes its owning digest |
| Stage boundary | Import subprocess/signal/threading, parse receipts, inspect generated outputs | Static source/fact/schema work only |

PASS requires:

- Aggregate and every named structural case exit 0 independently.
- The reconstructed missing-invalid-source candidate rejects for that exact reason.
- The four accepted v2 blobs remain exactly:
  `1e8e55…`, `c77c93…`, `678b89…`, `155a6b…`.
- Existing v2 self-test, audit, generated identity, portfolio, and native identity pass.
- Direct completeness exits 1 with exactly 16 non-example cells.
- No subprocess, receipt, supervisor, `lstat`, inode, signal, fixture bypass, fake tool, environment mode, or live-evidence claim exists in M‑V6A.
- ACL and `git diff --check` pass.
- A fresh cleared-context Sol xhigh review returns PASS.

STOP on the first false green, v2 byte drift, invented selector, planned-profile execution, missing diagnostic authority, I/O-direction error, process/live code, unreviewed common-FC route, or non-PASS independent review.

## 5. Reuse decision

**No rejected product code should be reused.** Do not copy, repair, cherry-pick, or use M‑V3/M‑V4/M‑V5 candidates as a base. Re-express requirements from authoritative goal/work-order/parser sources in a clean implementation.

The manager counterexample shapes and exact diagnostics may be used as forensic test specifications. The accepted v2 implementation and bytes remain the only reusable product base.

## 6. Downstream actionability

**No downstream implementation lane is independently actionable under the current active goal.**

M‑V5B–E require A PASS (`GOAL-SAMPLE-PARITY-MV5-STAGED-2026-08-12.md:199-203`, `:230-237`). Real substrate and FE work begins only after M‑V5E (`:246-256`). The frozen work-order record explicitly says S‑02B.1‑R5, all native lanes, L‑C3D, K2C, common-FC lanes, and promotion were not started because the schema prerequisite failed (`SAMPLE-PARITY-NEXT-WORK-ORDERS-2026-08-12.md:15-19`).

A new M‑V6 authorization is required. M‑V5A’s consumed budget grants neither a third repair nor downstream work.
