ISE
# Muse Gate 1 review — workflow DAG + frozen interfaces

I reviewed the full dossier at this worktree's HEAD against `lode/BLASTER_NEXT.md` (B0–B7) and the real tree. The design is fundamentally right — acyclic DAG, disjoint Wave-B ACLs, honesty architecture intact — but three frozen-interface gaps would leave trust-critical behavior to worker invention (exactly what the freeze exists to prevent), plus ordering/consistency defects that must be fixed before dispatch.

## 1. Findings

### P1 — must fix before dispatch

**P1-1. UL-evidence mechanism underspecified: §3 cannot be implemented from the freeze.**
`lode/critical-review/blaster-completion-2026-09-30/interfaces-freeze.md:67-94`
§3 requires a UL receipt v2 with `toolIdentity`, `completion`, `proofTool`, `deepPinClosure` from "a manifest-runner rebuild", but today: the runner's entire evidence path is gated on `*.Theorems` (`scripts/run_blaster_manifest.sh:322-329`, `486-499`; `build_completion` in `scripts/blaster_provenance.py:976-983` requires a `.Theorems` target); fresh-object removal hardcodes `Theorems.olean`; `build_provenance` seals only the 7 generated `leanSources` — the deep-pin modules `rebuild_blaster_universal_lift.sh:287` copies into the project are not sealed at all. Neither the C1 runner/stamp extensions nor the C1/C2 sealing boundary (who computes `deepPinClosure`/`generatedInputs`) is specified, so C1/C2 must invent incompatible halves or stall 7 rows.
Exact edit — insert after line 87 a new `### 3.1 Runner/provenance/validation split (C1/C2 boundary)`:
> Evidence-bearing targets are exactly `*.Theorems` (product) and `CabolBlaster.UniversalLift` (UL). C1 extends `provenance_required`, prior-object removal (delete prior `UniversalLift.olean`/`.ilean` on UL-evidence runs), mandatory `BLASTER_NIX_PROOF_TOOLS` resolution, and `build_completion` (accept `CabolBlaster.UniversalLift` as the evidence target; `theoremObject` = fresh UniversalLift olean) to the UL target; no other target may emit a stamp or completion, with a C4 negative per case. The UL-evidence project is the generated project plus the copied-in committed deep-pin modules; C1 extends the stamp with a `deepPin` section `{bank, moduleDigests:{name:sha256}, closureDigest}` over the copied modules; the receipt's `deepPinClosure` MUST equal the stamp's `closureDigest`, and status re-verifies every module digest live against `test/blaster_bankNN_deep_pin/`. The runner allowlists exactly `CabolBlaster.UniversalLift` as the UL-evidence target (no manifest edit, no generator change) and refuses `BLASTER_ALLOW_EXTRA_TARGETS=1` on any evidence-bearing run; status rejects sealed completions whose `targets` contain a non-manifest-declared target.

**P1-2. No closure-eligibility rule for `generatorRevision`/`dirty`: B1.1's revision binding is unenforceable.**
`interfaces-freeze.md:9-36` defines the `toolIdentity` fields but never states what values permit closure. Wave E reviews trees once at B4, but Wave H regenerates per row *after* E — without a status-enforced `generatorRevision == proofRevision && !dirty` rule, a post-E source change or dirty tree produces self-consistent stamps over unreviewed inputs that could still close. "Live re-hash only when the recorded path still exists" also leaves the missing-path case unbound.
Exact edit — append to §1 Rules:
> Closure eligibility (implemented by C2 in `blaster_status.py`): `toolIdentity.generatorRevision.gitRevision` MUST equal the campaign `proofRevision` in `ledger.json` and `dirty` MUST be `false`; `unknown` revision, `dirty: true`, or `proofRevision: null` classifies the receipt `stale`, never `Valid`, with a C4 mutation negative per case. Generator live re-hash: path exists + digest differs ⇒ `stale`; path absent ⇒ sealed digest accepted only together with the proofRevision+clean-tree match above (Wave-E regeneration carries the binding).

**P1-3. `axiomCheck` "filled by the driver" contradicts receipt immutability and the fixed v3 field set.**
`interfaces-freeze.md:50-53` vs `interfaces-freeze.md:133-135`. A driver post-fill means mutating a published receipt, violating §5 byte-immutability; it also contradicts "Exactly the v2 field set plus …" (the writer would emit field-incomplete v3 that status must reject). Wave F cannot be implemented as written.
Exact edit — replace the parenthetical at lines 50-53 with:
> The writer accepts the axiom evidence as sealed inputs (CLI args carrying log path, declaration-set digest, policy version) and publishes the receipt once, complete — the driver *supplies* axiom evidence to the writer; it never post-edits a published receipt (§5). Status requires `axiomCheck.outcome == "pass"`, live log presence + digest match, declaration-set match, and theorem-object agreement with `sealedCompletion.theoremObject`; anything else classifies `stale`, never `Valid`.

### P2 — fix before dispatch

**P2-4. Wave F must wait for C3: the live-check contract F consumes is not frozen.**
`CAMPAIGN.md:22`, `interfaces-freeze.md:96-118`. §2 makes the driver supply per-row axiom evidence, but C3 invents the check invocation; F-after-C1+C2 lets F land before its axiom interface exists, with no lane assigned to wire them later. (`print_blaster_product_axioms.sh` today hardcodes 2 fixtures/theorems, uses bare-PATH `lake`, unbounded — C3 generalizes all of it.)
Exact edits: (a) `CAMPAIGN.md:22`: `F  campaign driver (after C1+C2)` → `(after C1+C2+C3)`; (b) append to §4: `Live-check contract (C3 implements, F consumes): print_blaster_product_axioms.sh --workdir <attempt-workdir> --theorem <qualified-id> --role <role> --policy scripts/blaster_axiom_policy.json --out <log> under run_lake_timeout.sh; per-row product-final <qualified-id> is that fixture's manifest sourceTheorems[].theorem; exit 0 plus a depends on axioms listing required.`

**P2-5. Missing post-C registry-regen step; B2.2 self-test rework implicitly assigned.**
`CAMPAIGN.md:46-52`. Plan B2.2 requires "after B1 changes receipt eligibility, regenerate the honestly open registry and then require its drift check to pass" — the DAG regens status only in Wave I, so Wave G's fast-gate rerun (incl. drift) fails on a C2-staled registry. The status-self-test rework (isolated fixtures, accept open registry) is also described only in §7 while `blaster_status.py` belongs to C2.
Exact edits: (a) `CAMPAIGN.md:48-49`: `C2 UL receipt v2 + status eligibility` → `C2 UL receipt v2 + status v3/UL-v2 eligibility + self-test rework (isolated fixtures, accept honestly-open registry)`; (b) append to the Wave-C paragraph: `Integration step C-int: after C2 integrates, the supervisor regenerates the honestly-open registry (make blaster-status) and requires --check-drift green as G2 entry criteria.`

**P2-6. Per-bank required deep-pin module set not frozen.**
`interfaces-freeze.md:76-80,116-118`. "A missing required deep-pin module fails instead of being optional" with no required-set table, while the tree differs per bank (bank01 has LiftKernel/LiftObs/PreparedComposed; bank09 alone has Refinement, LiftEq, ObsCongruenceProbe*; probes and DecisionDagCore.lean appear in no freeze list) and `check_blaster_axiom_allowlist.py:295-305` treats five modules as optional. C2/C3 cannot derive "required" from the plan.
Exact edit — append a controller-derived table to §3 (Stage A, from HEAD): required per bank, e.g. all banks `PinnedConversion/PreparedDeep/PropSpecDeep/PropSpecDeepNC/TheoremsDeep/PinSpec* /Lift/UniversalLift`; bank01+ `PreparedComposed/LiftKernel/LiftObs`; bank09+ `Refinement/LiftEq/LiftKernel/LiftObs`, with probes explicitly in or out of the sealed closure.

**P2-7. Three inconsistent base commits; docs-only-delta claim has no in-dossier proof.**
`CAMPAIGN.md:32-35` + `ledger.json:25-28` say `bbb008a4a`; all four `WO-B-*.md:10` say `d1e581825` ("docs-only delta"); the gate candidate is `81e95a325`. Git history is unverifiable from this worktree (broken gitdir, see §2), so none of this can be checked here.
Exact edit: align `CAMPAIGN.md` lane table and `ledger.json` base fields to the single actual dispatch base, and append the `git diff --stat bbb008a4a..d1e581825` output to `baseline-b0.md` proving docs-only (or correct the WOs if the delta is not docs-only).

**P2-8. Extra-target rule for product evidence runs unspecified (plan B1.1).**
`interfaces-freeze.md:38-65`. `build_completion` (`blaster_provenance.py:976-983`) accepts up to 32 targets with extras alongside Theorems, and the UL path uses the override today; the freeze never states the B1.1 "arbitrary extra targets ineligible" rule for v3 runs (P1-1 covers only the UL side).
Exact edit — append to §2: `Evidence-bearing product runs refuse BLASTER_ALLOW_EXTRA_TARGETS=1 (runner error); status rejects any sealed completion whose targets are not all manifest-declared (Theorems present, zero extras), with a C4 negative.`

**P2-9. §5 "red test authored in Wave B" overclaims; no WO authors it.**
`interfaces-freeze.md:136-138`. B-CAP authors only a log/workdir seed with fake make and no receipts (`WO-B-CAP.md:40-47`); the full receipt+artifact byte-identity test needs the writer + stamped logs, which is not Wave-B-hermetic (stamp emission requires Nix proof tools).
Exact edit — replace `Required regression (red test authored in Wave B, enforced from Wave F):` with `Required regression (contract seeded red in Wave B by B-CAP for logs/workdirs; full receipt+artifact byte-identity red test authored in the Wave-F WO, enforced from Wave F):` and add to §5: `Retention ordering: the driver copies each attempt log into its attempt-<n>/ dir BEFORE invoking the writer with --log pointing at that copy, so canonical receipts reference only campaign-root paths.`

**P2-10. "Shared" profile→env/cap mapping names no shared file or owner.**
`interfaces-freeze.md:146-148`. B-CAP's ACL contains no shared module, and B-ENV owns only the prep-CEK matrix; a literal reading forces B-CAP to invent shared code outside its ACL.
Exact edit — replace `profile→env mapping and cap validation are shared, not per-driver inventions.` with: `Cap validation reads ctf-matrix.tsv in both drivers (prep-CEK matrix: existing validator; direct matrix: B-CAP reader asserting identical label/cap/profile cells). Profile→env mapping lives in exactly two places — run_ctf_matrix.sh (prep-CEK path) and the per-fixture Make targets (direct path, e.g. the legacy-list chain for ctf-06/07/09) — and B-CAP MUST NOT invent a third.`

### P3 — polish, may ride with the P1/P2 amendment

- **P3-1.** `ledger.json:42-65` rows lack frozen §5 fields (`baseRevision`, `acceptedReceipt`, `evidenceDigest`, `axiomLog`, `notes`, attempt subfields). Mark them nullable/absent-until-first-attempt in §5 or add explicit nulls.
- **P3-2.** `WO-B-SEL.md:20-21` "comma-or-whitespace separated" misdescribes the comma-only splitter (`test_blaster_ctf_strict.sh:98`); reword to comma-separated with whitespace-containing identifiers failing closed.
- **P3-3.** Record a one-line supersession note in §2: plan B5.3/Completion-claim "proof-run-v2" strings are satisfied by `proof-run-v3` (the versioned successor B1.1 requires); v2 classifies `unsupported-evidence`.
- **P3-4.** `CAMPAIGN.md:54-57`: D1 bundles DUMP2 removal (plan B8, post-closure) — justify as shared-file efficiency with the `test_blaster_theorem.ml` edit or move to B8; and `ledger.json:35-39` D/E/F ACLs are empty — publish per-lane `src/` + dune-file ACLs when D WOs are authored (three lanes editing one dune file integrate serially).
- **P3-5.** `ledger.json:29-30`: B-ID/B-FAST have `wo: null`. Author the B-ID WO before Wave-C dispatch (E depends on its tooling); B-FAST correctly waits for B-integration.
- **P3-6.** `interfaces-freeze.md:30-33`: clarify whether untracked files under proof-relevant dirs count toward `dirty` (`git status --porcelain` shows `??`; "tracked … paths" is ambiguous).

## 2. Commands run and outcomes

All read-only: no edits, no builds, no Lake/Lean/Nix. Git history commands were attempted but unusable — this worktree's `.git` is a pointer to `/Users/angerman/Projects/zw3rk/cabol/.git/worktrees/review`, which is denied/absent here, so commit-ancestry claims are unverifiable from this tree (see P2-7).

- `ls test/blaster_evidence/`, receipt scan: 24 canonical + 7 UL receipts; **zero** `schemaVersion: 2` receipts; `attempts/` and `archive/` absent — freeze §2 and baseline claims confirmed.
- UL receipt shape dump: all 7 are `Build completed` digest-only (no sealed provenance) — §3 "legacy UL" premise confirmed.
- `BLASTER_STATUS.json` parse: 24 rows, `productClosedCount` 0, all `stale`/`legacy-unsealed` with source-hash-mismatch, 7/7 refinement rows `pattern-closed` — baseline composition confirmed.
- `PYTHONDONTWRITEBYTECODE=1 python3 scripts/blaster_status.py --check-drift` → `ok`, exit 0; `--check-vacuity` → `ok`, exit 0 (pure-python, read-only; reproduces `baseline-b0.md:24-29` exactly).
- `cat src/blaster_gen.ml` (3-line facade), `grep maxHeartbeats src/blaster_scaffold_internal.ml` (lines 84/226/341), revs at lines 6-13, `flake.nix:214-229` greps of the facade, `Makefile` 3600-defaults at ctf-07/bank-13 targets, mappings heredoc 24 rows, `ctf-matrix.tsv` cell counts (19× plain-1200, ctf-06/09 legacy-list-1200, ctf-07 legacy-list-3600, bank-04 legacy-list-data-only-1200, bank-13 plain-3600), `test_blaster_ctf_strict.sh:89-106,229-262` selector defect, `run_ctf_matrix.sh:67-85` missing `BLASTER_NIX_PROOF_TOOLS`, `test_blaster_direct_matrix.sh:48,50,108` blanket/shared/fixed-path defects — every WO line-number and defect claim verified accurate.
- Existence checks: `test_blaster_ctf_prep_cek_matrix_unit.sh`, `fake_ctf_driver.sh`, `rebuild_blaster_universal_lift.sh`, `print_blaster_product_axioms.sh`, `test_blaster_status.sh`, `test/test_blaster_theorem.ml`, Make targets `test-blaster-ctf-driver`, `-matrix-unit`, `-product-integrity-structural` all exist; `blaster_axiom_policy.json`, `test_blaster_direct_matrix_caps.sh`, `test_blaster_generator_identity_unit.py` correctly absent (new files); `test-blaster-fast` correctly absent; deep-pin dirs have no `manifest.json` (supports P1-1); per-bank `.lean` listings differ (supports P2-6).
- Runner/provenance reads: evidence path Theorems-only, completion seals `targets` + `theoremObject`, UL rebuild uses `BLASTER_ALLOW_EXTRA_TARGETS=1` without tool resolution — support P1-1/P2-8.

## 3. Frozen CABOL syntax

**No element of the design requires frozen CABOL syntax to change.** `interfaces-freeze.md:164-169`, `WORK-ORDER-COMMON.md:12-15`, and every Wave-B WO forbid lexer/parser/grammar/surface edits (all four Wave-B ACLs exclude `src/`); Wave D follows the plan's lowering-fix-or-eligibility-error rule, with D3 explicitly preserving syntax. Nothing in the DAG, interfaces, or ACLs creates pressure toward a syntax change.

## 4. Claims vs evidence

**No dossier claim is contradicted by the tree; all tree-checkable claims verified** (registry composition, zero v2 receipts, absent attempts/archive, both B0 gates reproduced, every WO defect/line citation, TSV counts, facade/emission sites, Make defaults). **Git-anchored claims exceed what is verifiable here**: candidate `81e95a325`, WO base `d1e581825`, dossier base `bbb008a4a`, plan-commit ancestry, branch/worktree existence, and dirty-tree disposition cannot be confirmed from this worktree (broken gitdir) — they are currently assertions, not evidence. P2-7 requires the alignment plus recorded diff proof; host-load/process snapshots are time-bound observations, fine as such.

## 5. Formal honesty

**The design preserves formal honesty, conditional on the P1 fixes.** As drawn: legacy receipts never close; v2 classifies `unsupported-evidence` (with zero v2 receipts in-tree, no regression); UL legacy/digest-only receipts — Bank-09 included — classify `legacy-unsealed` and cannot close, while the free-leaf research lock stays untouched as non-product provenance; C2 replaces the current content-hash-trust UL check with sealed validation; C4 mutation negatives land after C1+C2; E repins only after D with reconstruction-match plus G5 review (no silent-repin path); §5 immutability plus the retry regression bars overwrite-by-retry; structural checks stay labeled structural with live axiom checks at proof time. The honesty load-bearing gaps are exactly P1-1 (UL seal must actually bind the deep-pin sources), P1-2 (revision/dirty must gate closure, else post-E drift closes dishonestly), and P1-3 (axiom evidence must enter receipts without breaking immutability). With those amended, there is no path from legacy/digest-only receipts to product closure and no silent repinning.

VERDICT: REVISE
