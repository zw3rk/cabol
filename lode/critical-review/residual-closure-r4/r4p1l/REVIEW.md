verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r4 P1 lane review, fresh context)

Lane: R4P1L (cardalog parameter surface spelling, CLG-28, SUB-PARAM-1).
Worktree `/Users/angerman/Projects/zw3rk/cabol-r4p1l-res01`, branch
`family/r4p1l-res01`, range `0412c7034673b1c1d9fa3e3fd0172cb743471b91..HEAD`
(5 commits, dfedcc54c). Reviewed read-only; the only file written by this
review is this dossier.

## Verdict rationale

The claimed outcome — the CLG-28 spelling shipped with applied-instance
value semantics at the frontend compile invocation, CLI publication
recorded pending-route (A6) per the goal's posture ladder, baking-vs-
runtime-fact posture answered with corpus evidence — is TRUE, and every
semantic claim was re-proven independently in this session (not by
trusting the lane's tests): a 20-check driver against the built lane
libraries, the real CLI binary on seven sidecar/route shapes, the locked
`cardalog check` route, mechanical golden regeneration from an empty
directory, the full serialized failure-set gate, and a base-commit A/B
that settles the one extra failing signature as a pre-existing flake.
The two out-of-ACL files (Makefile, test/golden/params) are the
COMMON-LAWS-mandated mechanical-golden class with the controller-merged
R4-P0 precedent, disclosed in the report body; the report's line-30
"all inside the ACL" header is the one false sentence found (finding 1)
and is contradicted by the report's own §6/§8 — a wording defect the
controller can fix at merge, not a hidden excursion. No finding touches
the deliverable's substance, the protection laws, or the executable
evidence.

## Findings

1. **[LOW — report accuracy]** `R4P1L-REPORT.md:30` claims "What landed
   (all inside the ACL: src/cardalog/, test/cardalog/, report)"; the lane
   diff additionally touches `Makefile:1394-1406` (+17/-1: `.PHONY`
   entries and the `test-r4p1l-params-golden`/`update-r4p1l-params-golden`
   targets) and adds `test/golden/params/cardalog_min_total_25.{uplc,
   sidecar.json}` — both outside the WO ACL (`src/cardalog/, test/cardalog/,
   report`). Both ARE disclosed elsewhere in the same report (line 324
   lists the Makefile in the gate diff list; lines 204–206, 234–235 and
   490–494 name the golden paths), so this is an internal inconsistency,
   not concealment. Fix: correct the §1 header (controller at merge, or a
   one-line worker amend).
2. **[LOW — report accuracy / dead wiring]** `src/cardalog/cardalog_main.ml:573-590`:
   the CLI `BE-PARAM-AUDIT` warning branch is unreachable through the CLI
   today — every canonical PARAM-declaring source is refused earlier and
   finally (`CLOG-CANONICAL-PARAM`, Phase_parse → final per the ownership
   invariant at `src/cardalog/cardalog_tooling.ml:1368-1400` + `:2018-2021`;
   verified with the binary), and no other CLI-reachable route declares
   canonical PARAMs. Report §1 lines 109–114 read as if the CLI prints
   this warning for sidecar-less param sources; what actually prints is
   the located route refusal (fail-closed — the correct behavior). The
   warning itself is real and tested at the compile invocation
   (`test/cardalog/test_r4p1_params.ml:162-179`). Fix: one sentence in
   the report.
3. **[INFO — additive-only boundary]** `src/cardalog/surface.ml:610-614,749`:
   admitting keyword `PARAM` captures the formerly bare-FACT shape
   `PARAM(<int>).` (parsed as `FACT PARAM` at base via the W6-030
   dual-parse; now a located refusal "PARAM: expected name/arity").
   Verified the boundary is exactly the keyword (`FOO(25).` and
   `PARAMx(25).` still parse as FACTs). Inherent cost of any new keyword
   in this line grammar (THRESHOLD/PREDICATE precedent); no corpus row
   affected (sweep 154 HOLD / 0 REGRESS); the refusal is loud and
   located. Not a breach of the sweep-verified additive-only guarantee.
4. **[INFO — hazard confirmation, not a defect]** The curried audit
   artifact applied ledger-style (`run_applied [Data(I 5); Unit]` →
   `Success(VConst)`) ACCEPTS with the redeemer occupying the parameter
   binder — exactly the SUB-PARAM-1 / CLG-28 DON'T ("deploy the curried
   audit form"). Through the validator entry the audit artifact is
   under-applied (`Success(VClosure)`, `is_unit_success = false`) and its
   fingerprint differs from the applied instance; the lane's
   countermeasures are the sanctioned construction-level ones (audit
   mode + BE-PARAM-AUDIT warning + hash-after-apply law + register
   DON'T text). No sanctioned route deploys it.
5. **[INFO — flake discrimination depth]** The worker discriminated
   `reg-c07-lexer-columns` by a single standalone pass ("Ran: 17 … OK").
   In this session the suite flakes even standalone (2-of-3 failures,
   moving assertions); my base-commit A/B (below) is what actually
   settles it. The worker's disposition (pre-existing flake, not the
   lane) is nonetheless correct.

## ACL-excursion rulings (explicit, as requested)

- **Makefile targets — ACCEPT.** COMMON-LAWS "Value-level tests" section
  mandates "Regenerate goldens mechanically (Makefile targets), never
  hand-edit"; these two targets are that mechanism for the lane's
  determinism golden. Direct controller-merged precedent in the same
  campaign: `test-r4p0-params-golden`/`update-r4p0-params-golden` exist
  at the fork base (Makefile:1394-1406 at 0412c7034). The change is
  additive (`.PHONY` list entries + two new targets; nothing existing
  altered) and is disclosed at report line 324.
- **`test/golden/params/cardalog_min_total_25.{uplc,sidecar.json}` —
  ACCEPT.** Same COMMON-LAWS mandate (the committed golden bytes the
  targets check and regenerate); same R4-P0 precedent
  (`fee_guard_42.sidecar.json`, `fee_guard_applied.uplc` committed at
  the fork in that directory). Verified byte-exact regenerable: I
  regenerated both from an empty scratch dir through the lane's own
  update path and both sha256s equal the committed files
  (`39c590be…` / `e7a23aa5…`). Disclosed at report lines 204–206,
  234–235, 490–494. No protected path involved.
- **The report's line-30 "all inside the ACL" claim — REJECTED as a
  statement** (it is false), while the underlying excursions are
  accepted per the two rulings above. Because the same report discloses
  both excursions in its own body, this is a wording defect (finding 1),
  not a hidden excursion; it does not gate the merge.

## Dimension evidence

### A. Law compliance — PASS (with the rulings above)

- File set: `git diff --name-only 0412c7034..HEAD` = 17 files; everything
  is inside `src/cardalog/`, `test/cardalog/`, and the report EXCEPT the
  two ruled excursions. No `examples/`, no corpus ledgers, no
  register/style-guide files, no `test/family/locked_fc01/` changes.
- Pinned-test changes are disclosed capability flips, additive-convention
  class, none weakened:
  - `test/cardalog/test_cardalog.ml:3565,5056` — two `Surface.policy`
    record patterns gained `threshold_param = _` (mechanical new field;
    all other assertions intact).
  - `test/cardalog/test_ox_h11_derived_precedence.ml:196` — call site
    gained `~params_sidecar:None` (mechanical new required argument; the
    CLOG-E2815 mutant-refusal assertion unchanged).
  - `test/cardalog/test_ox_h11_installed_client.ml` /
    `test_ox_h12_installed_client.ml` — exact-digest interface pins
    re-pinned for the four touched interfaces (cardalog_tooling.mli,
    locked_surface.mli, relcore.ml, surface.ml), each with a per-pin
    disclosure comment; the assertion form (exact digest equality via the
    tests' own strip-and-md5/ocamlc-i pipeline) is unchanged. Verified:
    the h11/h12 suites pass against the real installed interfaces in my
    forced dir gate, and `diff` shows install == source for both .mli
    files (locked_surface.mli md5 `7fb10ced…` equals its pin).
- Fixture pins at lane HEAD equal the campaign record (report §5):
  `e04afa5e…/.cabol`, `3a8ae2ce…/.pascard`, `964b9604…/.abas`,
  `ad279f33…/.karda`, `a806be07…/.clog` (shasum run this session); the
  fixture files are outside the diff range, so base bytes are identical
  by git.
- Five locked-fixture route exits at HEAD — all 0 (run this session):
  `cabol parse`, `pascard parse`, `adabasic parse`, `karda check`,
  `cardalog check`.
- Commits: no attribution trailers (`git log --format=%B | grep -iE
  'co-authored|signed-off|generated|assisted'` → no hits); plain author
  identity; branch has no upstream (never pushed); worktree clean at
  HEAD.
- R4-P1 owns no corpus rows (WO "dispositions N/A"); no coverage.jsonl /
  STATUS.md / migration-ledger / register changes in the diff.

### B. Outcome honesty — PASS (outcome re-proven independently)

The report claims the spelling shipped with applied-instance value
semantics at the compile invocation (`Surface.compile ~script_params`)
and CLI publication recorded pending-route (A6, CLG-25-consistent). Both
parts verified TRUE:

- **Applied-instance value semantics** (my own 20-check driver linked
  against the lane's built libraries, `/tmp/r4p1l_review_driver.ml`):
  sidecar 25 (CBOR 0x1819) → `Success`; sidecar 31 (0x181f) → `Failure`
  — the SAME program, the deployment value decides; all 20 checks PASS
  ("ALL REVIEW DRIVER CHECKS PASS"), including:
  - hash-after-apply: applied vs audit fingerprints differ; different
    sidecar values → different instance bytes AND different
    build_fingerprint AND different params_digest; same sidecar →
    byte-identical instance, equal fingerprint, equal digest;
  - envelope: `params_mode = "applied"`, `params_names = ["min_total"]`,
    `params_digest = Apply_params.digest` of the bound values;
  - audit form: `BE-PARAM-AUDIT` present, mode "audit", curried
    `lam min_total` binder retained, under-applied through the validator
    entry (`is_unit_success = false`);
  - binder-order law: a declaration naming `other_name` → `BE-PARAM-BINDER`,
    no artifact;
  - DATA ONLY: a bytes value (0x4100) binds and substitutes (`con data`);
  - additive-only: the param-free THRESHOLD program compiles
    byte-identically with and without `script_params:[]`, no
    `script_params_info`, still accepts; fixed-THRESHOLD resolve
    unchanged (`threshold = 25`, `threshold_param = None`).
- **FAM-2 untouched**: the channel carries only Plutus Data (CBOR-hex →
  Data via `Apply_params.parse_and_bind`); the grammar has no value slot
  (`PARAM name/1.` declares the name only — verified: `PARAM pair/2.`,
  `PARAM 9bad/1.`, second `PARAM`, PARAM+THRESHOLD/FORBID/RULE/MODE all
  refuse located); the locked surface refuses source clauses for params
  (`CLOG-E3023`, verified with the binary at exact span 6:1-6:4); no
  identity derivation anywhere in the diff. Identity literals stay
  unsanctioned in source AND sidecar (CLG-28 DON'T text).
- **CLI surfacing** (real `cardalog_main.exe`, this session):
  param source + sidecar → `CLOG-CANONICAL-PARAM` located at 3:1 (exit
  1); no-param compiling source + non-empty sidecar → `BE-PARAM-ARITY`
  at the sidecar's span (exit 1); + ghost name → `BE-PARAM-ARITY`;
  missing sidecar file → IO refusal; malformed JSON → `BE-PARAM-SIDECAR`
  with location; empty sidecar → no-op (exit 0, same as baseline);
  `always_accept.` baseline exit 0 unchanged. BE-PARAM-DATA covered
  through the same seam by the lane's suite (bad hex "zz").
- **Locked-surface route** (real binary): a module with
  `:- param(fee_pkh/1).` checks exit 0 with
  `"declared_params":["fee_pkh/1"]` in the `cardalog.locked.manifest.v1`
  output and the A6 lowering posture unchanged; a source clause for a
  param refuses `CLOG-E3023` at 6:1-6:4.
- **§7.1 grounds verified in code**: `compile_surface` requires a
  nonempty Source Map v3 (`src/cardalog/cardalog_tooling.ml:1934-1943`
  "successful residual compile omitted a nonempty Source Map v3"); the
  param carrier sets `source_map_locs = None` per DEF-012
  (`src/cardalog/relcore.ml`, input record); the canonical line surface
  was already CLI-gated before this lane (`legacy_line_surface`,
  `cardalog_tooling.ml:1725-1745` — my THRESHOLD source hits the
  pre-existing `CLOG-LC2-E-LEGACY` gate). The lane chose a located
  route-boundary refusal over weakening any recorded gate — the R10
  "recorded-with-design, never patched-around" law, correctly applied.
- **Failure-set gate** (REQUIRED): I ran
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` (full,
  serialized; `--force` added so my run replays from scratch instead of
  the worker's cached results — the ask's plain command replays dune's
  cache): **406 suite summaries, overall exit 1**. Failing signatures:
  **all 17 base signatures reproduce** (a4g-fc05-residual:12;
  adabasic-installed-api:{0,1,8}; constant provenance:{6,7}; CPS
  producer seams:{0,1,10,11,12,13}; flagship-envelope:5;
  lsp_compile_helper:5; pascard-pc03-installed-api:0;
  test_blaster_theorem_keywords:2; threshold-v2:15) plus ONE extra:
  `reg-c07-lexer-columns:16`. Discrimination (one rerun + base A/B):
  standalone at HEAD the suite fails 2-of-3 with MOVING assertions
  (9-vs-0, 34-vs-11; the in-suite failure was 9-vs-1 at index 16); at
  the BASE commit 0412c7034 (fresh worktree, same shared cache) it fails
  2-of-5 standalone with the SAME moving assertions — a pre-existing,
  collision-sensitive flake present at base, not a lane regression.
  The driver-d2/d3 flake class did NOT appear in my capture. **0 NEW
  deterministic signatures.**
- **Orphaned-process sweep**: `ps -axo pid,etime,command | grep -E
  '[t]est_driver'` → zero test_driver processes (the only ps hit is the
  grep's own shell wrapper). No processes from this lane's scratch runs
  remain; the only live lane-related process during review was my own
  gate. The worker's §6 note (terminating 19 PRIOR-campaign orphans) is
  disclosed; the current state is clean.

### C. Implementation correctness — PASS

- Fail-closed on malformed data everywhere I probed: sidecar IO, JSON,
  CBOR, unknown name, count mismatch are FINAL (Phase_io/Phase_parse)
  with the sidecar's own primary span; a param-free program refuses a
  non-empty sidecar (`BE-PARAM-ARITY`) instead of silently deploying
  nothing.
- The SUB-PARAM-1 invariant is enforced in-ACL at the compile policy
  (`src/cardalog/surface.ml:1229-1264`): no caller values →
  self-declared audit compile; non-empty caller declarations pass
  through UNTOUCHED to `Compile`'s binder-order law (`BE-PARAM-BINDER`
  on mismatch — verified, no artifact). There is no path to a plain,
  deployable, declaration-free param-bearing artifact.
- The frozen W6 walker is untouched: the relcore.ml diff is pure
  additions (`compile_residual_param_threshold` + two helpers); the
  pre-existing functions are unmodified.
- `compile_with_context`'s reroute through `compile_policy`
  (`src/cardalog/surface.ml:2144-2156`) is byte-equivalent for fixed
  thresholds — the local `compile_sum` was literally
  `Relcore.compile_residual_sum_threshold` (surface.ml:2078-2081), the
  same call `compile_policy` makes for `threshold_param = None`.
- Both disclosed incidents are fixed in the committed tree and verified
  by value-level behavior: the `PUnIData` unwrap of the applied Data
  value (relcore.ml `residual_param_threshold_check` — without it the
  evaluator rejected "non-integer args"; my 25/31 verdict flips prove it
  works), and the caller-declaration pass-through (surface.ml
  `compile_policy`).
- Exact-position diagnostics verified through the CLI: `CLOG-E3023` at
  6:1-6:4 (predicate span), `CLOG-CANONICAL-PARAM` at 3:1, sidecar spans
  from the sidecar file, spelling refusals at their lines (arity at line
  2 in the suite).

### D. Test quality + report honesty — PASS (findings 1–2 aside)

- Lane suite green in my run: `make test-r4p1l-params-golden` →
  "Ran: 33 tests in: 0.20 seconds. OK" (includes the committed-golden
  byte check). Cardalog directory gate forced:
  `dune test -j 1 test/cardalog --force` → exit 0, 62 suites, 62 `OK`,
  0 failures. Tests are value-level (reference evaluator verdicts,
  bytes, fingerprints, digests, CLI failure envelopes) — not structural
  smoke.
- Golden regeneration is mechanical and reproduces the committed bytes
  exactly (empty-dir regeneration through the lane's update path; both
  sha256s equal).
- Report claims match the diff everywhere I checked (33 tests, 62 suites,
  sweep numbers, pins, routes, goldens, register numbering, CU-111 /
  CU-225-hydrozoa:94 / CLG-19.3 / CLG-25 citations all verified verbatim
  in tree) except findings 1 and 2.
- Admitted limitations are true and scoped: §7.1 CLI publication
  pending-route (both grounds verified in code); §7.2 one-slot bound;
  §7.3 typed stratum; §7.4 plan params section (deviation from the
  dossier sketch's "plan gains a params section", with reason); §7.5
  re-pins; §7.6 compile_with_context.
- REGISTER PROPOSAL: present, drafted **CLG-28**, cites SUB-PARAM-1,
  with DO (locked CU-111-shaped module) and DON'T counter-examples.
  Numbering verified free at the fork (`git grep CLG-28 0412c7034 --
  …/sections/` → no hits), untouched at lane HEAD, and free at
  controller HEAD affc708fe (cardalog register tail is CLG-27 at
  sections/cardalog.md:1341; no CLG-28 anywhere in sections/). No
  collisions.

## Checks run this session (commands and outcomes)

- `git log/--name-only/--stat 0412c7034..HEAD`; `git log --format=%B`
  trailer grep; `git branch -vv` (no upstream); `git status --porcelain`
  (clean).
- `DUNE_CACHE=enabled direnv exec . dune build -j 1
  test/cardalog/test_r4p1_params.exe` → exit 0.
- `make test-r4p1l-params-golden` → "Ran: 33 tests in: 0.20 seconds. OK".
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/cardalog --force`
  → exit 0; 62 suites; 62 `OK`; 0 failures.
- `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` (background,
  full) → 406 suite summaries; exit 1 with exactly the 17 base
  signatures + the A/B-discriminated reg-c07 flake (details above).
- `_build/default/test/reg_C07_lexer_columns.exe` ×3 at HEAD (fail/pass/
  fail, moving assertions) and ×5 at base 0412c7034 in a fresh worktree
  (pass/fail/fail/pass/pass, same moving assertions) → pre-existing
  flake.
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,
  pascard,abas,karda,clog}` → equal to the report's recorded pins.
- Five route exits via the built binaries → 0/0/0/0/0.
- `python3 scripts/test/family/route_sweep.py --langs cardalog` →
  "sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0 / cardalog HOLD 154
  IMPROVE 0 REGRESS 0".
- Independent value-level driver (20 checks, linked against the lane's
  `@install` libraries) → "ALL REVIEW DRIVER CHECKS PASS"; audit-hazard
  probes: validator-entry → Success(VClosure); ledger-shaped
  [Data(I 5); Unit] → Success(VConst) (the DON'T confirmed).
- CLI probes with `cardalog_main.exe`: CLOG-CANONICAL-PARAM (3:1),
  BE-PARAM-ARITY (sidecar span), BE-PARAM-SIDECAR, IO refusal, empty
  sidecar no-op, baseline exits unchanged; `cardalog check` on a
  `:- param(fee_pkh/1).` module → manifest with declared_params, exit 0;
  clause refusal CLOG-E3023 at 6:1-6:4.
- Golden regeneration from an empty scratch dir via the exe's update
  path → both sha256s equal the committed goldens.
- `ps -axo pid,etime,command | grep -E '[t]est_driver'` → none.
- `md5` of installed cardalog_tooling.mli / locked_surface.mli + diff
  vs source (install == source; locked_surface.mli digest equals its
  re-pin; tooling digest verified through the passing h11 suite's own
  pipeline).
- Register checks: `git grep CLG-28` at fork / lane HEAD / controller
  HEAD; tail confirmation CLG-27.

Not run / not independently verifiable: the worker's historical
`/tmp/r4p1l-*.txt` gate artifacts (referenced in report §5–§6) are not
present in this session — every quantity they record was re-derived
above; the worker's termination of 19 prior-campaign orphan processes
(past event, disclosed) could not be replayed, only the clean current
state confirmed.
