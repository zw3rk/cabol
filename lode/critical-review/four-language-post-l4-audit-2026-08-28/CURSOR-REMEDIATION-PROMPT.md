# Cursor remediation execution directive

> **STATUS (2026-08-28): SUPERSEDED FOR EXECUTION.** Preserve the original
> directive below as audit history, but do not execute its FE dispatch or old
> wave order. Read
> [`HANDOFF-CODEX-GPT56-SOL-XHIGH.md`](./HANDOFF-CODEX-GPT56-SOL-XHIGH.md)
> and the live checklist first. Keep all FE lanes stopped. Do not wait for or
> invoke ZCode, GLM, or Qwen. Diagnose the common controller-owned FC03/FC04
> path, then return independent review to a cleared GPT-5.6-sol xhigh Codex
> context.

Work autonomously from the current controller `master` in
`/Users/angerman/Projects/zw3rk/cabol`. Implement the permitted remediations in
this directive. Continue until the corrected coverage boundary is accepted or
you hit a real authority/external blocker. Never push or deploy.

## Read and record before changing anything

Read completely:

1. the applicable `AGENTS.md` / `CLAUDE.md` and any `CONTEXT.md` files;
2. `lode/language-family/GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal`;
3. this dossier's `README.md`, `WRITEUP.md`, and `CHECKLIST.md`;
4. `lode/critical-review/ox-alpha-remediation-checklist-2026-08-23.md`;
5. the current family coverage, receipt, route, and lane-manager sources that
   each checklist item cites.

Record controller HEAD/status, every worktree tip/status/ancestry, and active
processes. Preserve all existing unrelated state, including these untracked
directories:

- `_build_final/`
- `_build_iso/`
- `_build_iso2/`
- `_build_iso3/`

Do not clean, reset, delete, overwrite, or stage them.

The reviewed baseline is `70fb4c89`. That commit contains a forbidden
`Co-authored-by: Cursor` trailer. Never add any attribution trailer. Do not
rewrite existing history without explicit user approval, and never force-push.

## Hard role and process law

- Controller-owned work includes `src/family_evidence`, shared substrate,
  drivers, receipt/evidence/census harnesses, manifests, generators, and
  controller documentation.
- Never implement frontend changes under
  `src/test/examples/{pascard,adabasic,karda,cardalog}` in the controller cwd.
- For each frontend, use its isolated worktree and the required lane
  middle-manager/GLM process. Read `.grok/skills/glm-lane/SKILL.md`. Freeze a
  bounded work order and ACL, dispatch GLM, wait under an outer timeout, inspect
  all output/diff/commits/dirt, and independently run the lane gate before
  integration.
- Never run two implementers in one cwd. Never call a dispatcher exit code
  acceptance.
- PasCard, Karda, and CardaLog lane tips are stale relative to the reviewed
  baseline. AdaBasic also has two branch-only commits, `1a9d4310` and
  `f168619a`. Audit and preserve/integrate/archive those two commits before
  updating that lane. Never reset the AdaBasic lane blindly.
- Use TDD. Add failing and positive controls before or with every fix. Do not
  weaken existing tests to match wrong behavior.
- Make small, semantic, high-quality commits. Do not push. Use no
  `Co-authored-by`, `Generated-by`, `Assisted-by`, or similar trailers.
- Bound every build, evaluator, external tool, and dispatcher. Prefer project
  Make targets and timeout wrappers. Never hide a long build behind `tail`.

## Absolute order of work

### 1. Demote and canonicalize before emission

Implement `FL-W-1-00`, `FL-W-1-01`, and `FL-W-1-11` first.

- Make the census ignore/retire current synthetic `l4_facts` for promotion.
- Do not claim false L3 for Karda FC00 or incomplete FC05/FC06 cells.
- Add a red mutant proving arbitrary 64-hex roots plus
  `route_enrolled=true` cannot promote.
- Reject duplicate JSON keys at every evidence boundary.
- Make `merge_review` replace one field instead of prepending it.
- Normalize `cell_review.json` to one `l4_facts` key per accepted entry.
- Require ledger fact = overlay fact = one unique enrolled authority.
- Resolve the five decoded AdaBasic ledger/overlay mismatches.
- Retire the four undeclared FC01 `port` overlay facts that borrow claim
  authorities, or first give them an honest declared topology and unique route.
- Add duplicate-key, borrowed-authority, stale-overlay, and two-run
  byte-idempotence regressions.

Do **not** run the current `emit_l4_facts` before these protections are green.

### 2. Reconcile FE lanes and repair frozen policies

Implement `FL-W-1-06` through the lane managers, then `FL-W-1-08`,
`FL-W-1-09`, and `FL-W-1-10`.

- Karda FC00 must be true unconditional success through its normal array route.
  A 0-of-1 threshold is forbidden as the accepted policy.
- FC05 must implement real claim/cancel action dispatch in all four languages.
  Execute unknown-action rejection. Separate claim and cancel programmes do not
  satisfy the frozen law.
- FC06 must implement claim and refund in all four languages, including
  hashlock/buyer, deadline/seller, action dispatch, invalid action, malformed
  action, and wrong-purpose behavior.
- Update SPEC/topology/source/tests together. Preserve each language's intended
  form. Do not use scanners, fixture switches, host oracles, direct hidden ASTs,
  expected-answer tables, or Spending substitutes for Minting.

### 3. Execute the complete qualification set

Implement `FL-W-1-07`.

- Execute every applicable frozen semantic and ABI case against every retained
  FE artifact. The stated boundary is 76 semantic plus 54 ABI cases; derive the
  applicable per-policy set from the frozen law.
- Bind exact source, input/context bytes, purpose, route, artifact identity, and
  observed result.
- Join the census-owned expected value only after execution.
- A Python oracle self-test is not implementation evidence.
- Add killed mutants for every conjunct, malformed ABI, boundary, duplicate,
  wrong-purpose, and invalid-action gate.

### 4. Fix identity, topology, and public diagnostic APIs

Complete Wave 1, blocking Wave 2 items, and `FL-W4-01` before any real L4
emission.

- Drive purpose from the enrolled cell identity. FC04 is Minting. Every other
  FC00–FC07 cell is Spending. Test every cell, not only a partial table.
- Resolve FC01 `port` honestly. It must have its own declared identity and
  authority if retained as a claimed implementation; otherwise keep/retire it
  as an unclaimed source without publication facts. Never borrow claim.
- Karda `compile_auto` and CardaLog `Surface.compile` must return structured
  outcomes for controlled rejection. Remove Karda span-from-message salvage and
  CardaLog's evidence wrapper that invents `CLOG-CHECK` at `1:1`.
- Carry native CardaLog Horn spans. Correct diagnostic origins by route:
  preserve PasCard's distinctions, fix AdaBasic checker-as-Parser, audit
  Karda's Typing/Parser mapping, and remove CardaLog wrapper-obscured origins.

All frontend edits go through their isolated lane. The controller owns only the
shared harness and integration changes.

### 5. Rebuild L4 through real public routes

Only now implement `FL-W-1-02` through `FL-W-1-05` and `FL-W1-05`.

- Replace in-process FE calls with the enrolled public
  parse/check/compile/eval D1→D2→D3 route and exact argv.
- Capture exact CLI stdout/stderr, `--family-diagnostic`, and exact atomic
  artifacts. No fallback map JSON, blueprint stub, invented fingerprint/tool
  version, label payload, or library-only substitute.
- Retain actual vector input/context bytes and actual evaluator result. Never
  assign expected as actual.
- Run two distinct clean generations. Feed the two independently observed D3
  inputs to R5. Do not copy one in-memory artifact into both generations.
- Run serial, 8-worker parallel, and clean-checkout deterministic identity.
- Validate atomic publication, receipt-last acceptance, path/symlink safety,
  no partial artifacts, and available/unavailable facts according to the typed
  receipt law.
- Keep every changed cell below L4 until a fresh cleared reviewer who did not
  implement or run the emitter reviews the exact source/artifact/vector roots.
  Cursor, the controller, GLM implementers, and the emitter runner cannot
  self-sign or mechanically carry old verdicts.

### 6. Refresh the full record

Complete Wave 0 after levels and roots settle. An early one-line demotion note
is allowed, but do not repeatedly churn generated hashes.

- `--check-generated` currently fails `GENERATED-MANUAL` for DEFECTS. Review
  the manual hash first. Then make generated qualification prose derive live
  levels and first missing gates. Do not hardcode L3-blocked or L4-complete.
- Refresh DEFECTS, EXPOSE, PORTFOLIO, GAPS, LANGUAGE-READINESS,
  FAMILY-CONTRACT-COVERAGE, all family SPEC/STATUS generated blocks, portfolio
  comments, and related generated documents.
- Rebuild the full PasCard parity record. Current drift is recursive 44→48,
  public top-level 43→7, total 55→59, 41 live paths absent, and 37 stale
  paths moved under `legacy/`. Repair discovery classes, probe paths, omitted
  paths, source facts/digests, retained-evidence paths, and generated Markdown.
  Do not relabel legacy sources as current public examples.
- State that pretty-UPLC text length is artifact-shape evidence only. Correct
  stale Karda FC03 values (`60,816` vs `6,416` at the reviewed baseline).

### 7. Measure, but do not optimize

After exact retained contexts exist, complete `FL-W3-00`, `FL-W3-07`,
`FL-W3-08`, and `FL-W3-09`.

- Record comparable pretty and compact text, raw and validated Flat,
  double-CBOR, PluC CPU/memory, tool version, ledger era, cost-model digest,
  exact retained context, and artifact identity.
- Use typed unavailable states when an axis cannot be observed.
- Pin provenance and baseline measurements. Never infer serialized size or
  ExUnits from pretty text.
- Narrow L3-D001 to the observed output-level fact. Identical digests do not
  prove identical internal control flow.

Do not implement `FL-W3-01` through `FL-W3-06`. They are deferred optimization
candidates. The governing goal forbids cost-driven lowering until the corrected
coverage boundary is accepted, unless the user accepts a separate reviewed
exception packet.

## Required bounded verification

Run the smallest focused red/green gate after each change, then the applicable
bounded integration set. Use `direnv exec . timeout <seconds> ...` where the
Make target does not already enforce a stricter wrapper.

At minimum before final handoff:

```text
python3 scripts/test/family/check_family_contract_coverage.py --audit
python3 scripts/test/family/check_family_contract_coverage.py --completeness
python3 scripts/test/family/check_family_contract_coverage.py --check-generated
python3 scripts/test/family/check_language_sample_parity.py --schema-self-test --no-probes
python3 scripts/test/family/check_language_sample_parity.py --audit
make test-family-portfolio
dune exec test/family/test_receipt_r3.exe -- -runner sequential
dune exec test/family/test_receipt_r5.exe -- -runner sequential
make test-pascard
make test-adabasic
make test-karda
make test-cardalog
```

Also run the new complete semantic/ABI implementation gate, duplicate-key and
idempotence gates, exact D1/D2/D3 integration, serial/parallel/clean-checkout
identity, and measurement-provenance mutants. Bound each command according to
the project rules.

The current portfolio (27/27), R3 (13/13), and R5 (6/6) unit suites are useful
regressions but do not prove the missing trust or policy boundaries.

## Progress and handoff discipline

- Keep the dossier checklist current with exact commits and command outcomes.
- Update durable project notes before compaction or handoff.
- Report exact failures. Do not rerun an unchanged failure without a diagnosed
  source change.
- Stop and ask only for a real authority decision, such as rewriting existing
  Git history or changing the frozen policy. Do not treat slow or difficult
  implementation as authority to weaken a gate.
- When complete, report the final accepted level distribution, route/vector
  counts, independent review identity, exact commands/outcomes, remaining
  unavailable measurement axes, and every deliberately deferred optimization.
