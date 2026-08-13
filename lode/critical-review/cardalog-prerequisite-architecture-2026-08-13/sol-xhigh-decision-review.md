## Decision review

Current HEAD `b7b33059a` contains accepted S‑Z (`ec8d18189`), Zarith package metadata (`95505dcf9`), and shared SHA‑256 (`d55677b31`). CardaLog tracked paths are unchanged. The matrix remains:

- `example`: 0/16
- `test-only`: 16/16
- `absent`: 0/16

### Paste-ready decision record

```text
CARDALOG-P0P1-COMPATIBILITY-DECISION — 2026-08-13

D1 — Semantic integer cap
Freeze a per-token limit of 1,024 ASCII decimal digits.

Grammar: -?[0-9]+
Counting:
- Count the raw digits before normalization or Z.of_string.
- Exclude the optional leading minus sign.
- Count leading zeroes.
- Do not accept a leading plus sign.
- Apply the cap independently to FACT arguments, THRESHOLD values, and
  goal arguments.
- COLUMN remains a distinct non-negative machine-sized structural index.
- Computed Z.t sums are not truncated back to the source-literal cap.

Reject an over-limit token before Z.of_string with a stable located resource
diagnostic distinct from invalid-decimal syntax.

Required boundaries:
- positive and negative 1,024-digit tokens accept;
- positive and negative 1,025-digit tokens reject;
- the sign does not count;
- leading zeroes do count;
- "-", "+1", hex, embedded signs, and non-digits are syntax errors rather
  than resource errors.

This rejection is authorized by the active P0 goal. It replaces an
uncontrolled exception and does not reject any previously successful
machine-range program.

D2 — Surface and RelCore compatibility
Choose the smallest coherent semantic model:

Surface:
- Change Fact.args from int list to Z.t list.
- Change Threshold.value from int to Z.t.
- Change Goal.args from int list to Z.t list.
- Change policy threshold fields to Z.t.
- Keep Column.index as int.
- Parse semantic values directly to Z.t after lexical and digit-cap checks.

RelCore:
- Add TInteger of Z.t while retaining TInt of int.
- Treat TInt n and TInteger (Z.of_int n) as numerically equal in unification,
  set deduplication, lookup, and aggregation.
- Add Z-valued numeric extraction, summation, and residual-lowering entry
  points.
- Retain existing int-returning/int-argument APIs as checked compatibility
  wrappers.
- A wrapper may convert with Z.to_int only after Z.fits_int; no semantic
  compile path may narrow.
- Surface emits TInteger and uses Cps_builder.integer.
- Existing small TInt callers and existing small-program UPLC bytes remain
  frozen.

Do not create parallel legacy/exact Surface ASTs or two public parser stacks.
That additive alternative duplicates every policy and resolver and creates
long-lived representation debt.

This is an exposed OCaml API break. The active goal requires exact integer
semantics but explicitly does not authorize broader breaking surface changes.
Project rules therefore require explicit user confirmation before dispatch.

D3 — Parsed compilation mode
Add parsed, case-sensitive directives:

  MODE RESIDUAL.
  MODE HOST-FOLD.

Rules:
- No MODE means RESIDUAL.
- At most one MODE directive is allowed.
- Duplicate directives fail at the second directive.
- HOST-FOLD conflicts with FORBID, RULE, and goal-threshold routes rather
  than being ignored.
- RESIDUAL is valid for the existing residual routes.
- Surface.compile, staged resolution/compilation, and compile_with_context
  must agree on the parsed mode.
- Delete every raw-source substring scan for mode selection.
- %, #, identifiers, strings, and arbitrary substrings can never select mode.
- Replace `% mode: host-fold` in vault_host_fold.clog with
  `MODE HOST-FOLD.` and preserve its HOST-FOLD result.
- Correct the README statement that FORBID wins; current behavior rejects
  route conflicts.

The active goal explicitly authorizes making comments semantically inert.
The new directive is additive, and the checked-in source migration directly
preserves the intended example. It does not switch the no-selector route.
No additional approval is required for this choice.

D4 — Publication authority
For the current compatible CLI, choose an exclusive bundle lock plus staged
replacement, rollback, and a SHA-256 manifest committed last. Do not select
immutable generations plus an atomic pointer in this goal.

Compatibility:
- Preserve OUT as UPLC and OUT.map as the optional source map.
- Add OUT.manifest.json for file-output publication.
- Do not change the no-selector, --native, --flagship, -o, or --source-map
  route meanings.
- Keep language version 0.0.0.
- Rewrite source-map `file` to the actual public output path and `sources`
  to the actual input source.

Protocol:
- Hold one exclusive lock for the whole destination bundle.
- Validate output aliases, symlinks, parents, and distinct destinations.
- Stage in the verified destination parent.
- fsync staged bytes.
- Preserve recoverable backups.
- Replace canonical files.
- Write a typed manifest containing nominal route fields, exact lengths,
  and Cabol_common.Sha256 hashes.
- fsync and rename the manifest last.
- On every detected pre-commit failure, restore all old destinations
  byte-for-byte or remove all fresh destinations.
- Cooperating readers take the same lock and accept a generation only after
  manifest/hash verification.

Honest claim:
  "Transactional final-state consistency for cooperating readers and writers,
   with a last-committed SHA-256 manifest."

Do not claim:
- a lock-free atomic two-file update;
- crash-atomic replacement of two mutable canonical paths;
- an immutable-generation authority.

A stale or mixed crash state must fail manifest validation. Immutable
generation files plus an atomic pointer remain the stronger future design,
but changing OUT into a pointer or bundle root changes public path semantics
and requires a versioned CLI decision and explicit approval.

This compatible transactional design is authorized by CardaLog P1.

D5 — stdout and stderr
The desired contract is:
- compile without -o: stdout contains only UPLC and its final newline;
- compile with -o: stdout is empty;
- `stamp=... ok` and all status/diagnostic text go to stderr;
- print the success stamp only after complete publication;
- failures emit no UPLC and no success stamp.

Current tests pin UPLC plus the stamp together on stdout. The repository
boundary says no default CLI migration is authorized. Moving this pinned line
therefore still requires explicit user confirmation. Karda has a direct P0
authorization for the same migration; CardaLog does not.

Approval state:
- Already authorized: D1, D3, compatible D4, corrected map identity, SHA-256.
- Explicit user approval still required: D2 Surface API break and D5 stdout
  stream migration.
- Explicit approval would also be required if D4 were changed to immutable
  generation/pointer publication.

No sample-parity cell changes under these decisions: 0 example / 16 test-only /
0 absent.
```

### Exact first C‑P0a GLM constraints

```text
C-P0a — exact legacy Surface integers

PRECONDITIONS
- Use a fresh isolated CardaLog worktree based on live controller HEAD.
- Base must contain ec8d18189 (S-Z) and 95505dcf9 (Zarith metadata).
- Record explicit user approval for the Surface payload type break.
- The Luna middle-manager must use glm-lane and dispatch GLM.
- Do not use the stale family/cardalog-dev worktree base without rebasing or
  recreating it from the accepted controller base.

ACL
- src/cardalog/surface.ml
- src/cardalog/relcore.ml
- test/cardalog/test_cardalog.ml
- test/cardalog/test_checked.ml
- only a directly necessary CardaLog interface file if compilation proves it
  unavoidable

FORBIDDEN
- No controller/substrate edits.
- No cardalog_main.ml or cardalog_tooling changes.
- No MODE, example, README, publication, process, receipt, or parity changes.
- No language-version/default-selector change.
- No int_of_string on a semantic integer.
- No unchecked Z.to_int.
- No machine (+), comparison, or formatting on the semantic sum path.
- No synthesized chunk arithmetic in CPS.

IMPLEMENTATION
- Apply D1 and D2 exactly.
- Use TInteger for Surface facts.
- Make mixed TInt/TInteger numeric equality exact.
- Add Z-valued sum/projection and residual entry points.
- Preserve old TInt/int APIs as checked wrappers.
- Lower semantic literals only with Cps_builder.integer.
- Migrate only RelCore paths reachable from Surface host-fold, residual
  sum-threshold, NAF, rule, goal-threshold, and compile_with_context.
- Do not broaden the work into unrelated ScriptContext residual APIs.

RED/GREEN TESTS
1. Two distinct rows whose selected values are max_int sum mathematically,
   without set deduplication hiding the second row.
2. Negative underflow and mixed-sign sums compare mathematically.
3. Values above max_int and below min_int work in host-fold.
4. The same out-of-machine-range values survive parse -> resolve -> RelCore ->
   CPS -> UPLC -> retained evaluation on the residual route.
5. FACT, THRESHOLD, and goal arguments cover the 1,024/1,025 digit boundary,
   positive and negative.
6. The sign-exclusion and leading-zero counting rules are pinned.
7. Invalid syntax and the resource-cap diagnostic are distinct.
8. COLUMN remains a controlled non-negative machine index.
9. TInt and equal TInteger values unify and deduplicate; unequal values do not.
10. Existing small TInt library callers remain green.
11. Existing small CardaLog example UPLC bytes are byte-identical to the
    independently captured base outputs.
12. No uncontrolled exception escapes Surface parsing or compilation.

GATES
- bounded focused CardaLog unit tests;
- timeout 1200 make test-cardalog;
- timeout 1200 make examples-cardalog;
- timeout 1200 make test-family-portfolio;
- timeout 1200 make test-family-native-identity;
- git diff --check;
- ACL and prohibited-attribution scans;
- manager review of every changed line;
- fresh Sol xhigh semantic review.

STOP
- Stop if explicit Surface-break approval is absent.
- Stop if exact values require any shared CPS change after S-Z.
- Stop on any small-program artifact drift.
- Stop if a required production change falls outside the ACL.
- Stop if any semantic value narrows to int.
- Stop after the lane attempt budget without weakening a test.
```

**FAIL — do not dispatch C‑P0a until the user explicitly approves the exposed `Surface` `int → Z.t` API break.**
