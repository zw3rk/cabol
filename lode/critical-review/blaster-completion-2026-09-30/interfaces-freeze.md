# Frozen shared interfaces — Blaster completion campaign 2026-09-30

Status: **FROZEN v1.1** (controller-authored, Stage A; amended after Muse G1
REVISE — P1-1/P1-2/P1-3, P2-4…P2-10, P3-1…P3-6 applied). Workers implement
these shapes exactly; any proposed change is a controller decision followed
by a dossier amendment, never a worker-side invention. References:
`lode/BLASTER_NEXT.md` B1/B2/B5, `test/blaster_evidence/README.md`,
`scripts/blaster_provenance.py`, `scripts/blaster_status.py`.

## 1. Common provenance stamp v1 → sealed `toolIdentity` block (B1.1)

The log-stamp formats stay `CABOL_BLASTER_PROVENANCE_V1` / `CABOL_BLASTER_COMPLETION_V1`
(canonical single-line JSON, ≤64 KiB). The provenance JSON gains one new
top-level object sealed by the runner after generation and patches:

```json
"toolIdentity": {
  "runner":       {"path": "scripts/run_blaster_manifest.sh", "sha256": "<hex64>"},
  "provenance":   {"path": "scripts/blaster_provenance.py",   "sha256": "<hex64>"},
  "generator":    {"path": "<abs-or-$PATH cabol executable>", "sha256": "<hex64>"},
  "generatorRevision": {"gitRevision": "<hex40-or-unknown>", "dirty": <bool>}
}
```

Rules:

- `runner`/`provenance` paths are repo-relative, resolved and re-hashed live by
  the validator; a mismatch makes the receipt stale (mutation negative).
- `generator` is the exact executable that produced the generated tree; its
  digest is sealed (live re-hash only when the recorded path still exists).
- `generatorRevision.gitRevision` is the HEAD of the repository containing the
  runner at stamp time; `dirty` is true when `git status --porcelain
  -- Makefile scripts src test flake.nix flake.lock` reports ANY entry,
  tracked or untracked (an untracked file under a proof-relevant path counts;
  `Makefile` included because §6 locates the direct-path profile→env mapping
  in per-fixture Make targets). If git metadata is unavailable, `unknown` +
  `dirty: true`.
- **Closure eligibility (implemented by C2 in `blaster_status.py`):**
  `toolIdentity.generatorRevision.gitRevision` MUST equal the campaign
  `proofRevision` in `ledger.json` and `dirty` MUST be `false`; `unknown`
  revision, `dirty: true`, or `proofRevision: null` classifies the receipt
  `stale`, never `Valid` (C4 mutation negative per case). Generator live
  re-hash: recorded path exists + digest differs ⇒ `stale`; path absent ⇒ the
  sealed digest is accepted only together with the proofRevision + clean-tree
  match above (Wave-E regeneration carries the binding).
- The completion record additionally carries `toolIdentityDigest` (sha256 of
  the canonical `toolIdentity` JSON) so receipt validation can bind all three
  identities plus the revision without re-parsing the stamp.

## 2. Product receipt v3 (proof-run-v3)

`write_blaster_evidence_receipt.py` emits for `Valid`:

- `schemaVersion: 3`, `evidenceFormat: "proof-run-v3"`.
- Exactly the v2 field set (`schemaVersion, evidenceFormat, id, result,
  runnerExit, cabol, cabolHash, wallClockSeconds, logPath, logDigest, digest,
  sealedProvenanceDigest, sealedProvenance, sealedCompletionDigest,
  sealedCompletion, recordedAt, note, formalMethodsOnly`) **plus**:
  - `toolIdentity` — verbatim sealed copy from the provenance stamp;
  - `toolIdentityDigest` — from the completion record;
  - `theoremRole: "product-final"`;
  - `axiomCheck: {"policyVersion": "<see §4>", "logPath": "<repo-rel>",
    "declarationSetDigest": "<hex64>", "outcome": "pass"}`. The writer
    accepts the axiom evidence as sealed inputs (CLI args carrying log path,
    declaration-set digest, policy version) and publishes the receipt ONCE,
    complete — the campaign driver *supplies* axiom evidence to the writer;
    it never post-edits a published receipt (§5). Status requires
    `axiomCheck.outcome == "pass"`, live log presence + digest match,
    declaration-set match, and theorem-object agreement with
    `sealedCompletion.theoremObject`; anything else classifies `stale`, never
    `Valid`.
- Failure attempts stay `schemaVersion: 1 / proof-attempt-v1` under
  `attempts/<fixture-id>/`.

Classification law in `blaster_status.py`:

- legacy (no `schemaVersion`): historical, never closes.
- v2 (`proof-run-v2`): classified `unsupported-evidence`; never closes. No v2
  receipt exists in the tree today, so this is a forward-compatible floor, not
  a regression.
- v3: full live validation (all v2 checks plus `toolIdentity` re-hash and
  digest match). Only v3 can set `result: Valid` and only v3 counts toward
  `productClosed`.
- Supersession note: the plan's B5.3/Completion-claim "proof-run-v2" strings
  are satisfied by `proof-run-v3`, the versioned successor B1.1 requires; v2
  classifies `unsupported-evidence`.
- **Extra-target rule (plan B1.1, G2 amendment):** evidence-bearing product
  runs refuse `BLASTER_ALLOW_EXTRA_TARGETS=1` (runner error); status rejects
  any sealed completion whose `targets` are not all manifest-declared with at
  least one `*.Theorems` present — **zero UNDECLARED extras** (manifest-
  declared multi-target completions are the pipeline's honest default;
  declaredness is the soundness-relevant law), with a C4 negative using an
  UNDECLARED extra target and a multi-target declared positive. The same
  refusal applies to UL-evidence runs (§3.1).

## 3. UniversalLift receipt v2 (universallift-rebuild-v2)

`test/blaster_evidence/<id>-universallift.json` moves from the trusted-digest
shape to a fully sealed shape produced by a manifest-runner rebuild of the
deep-pin project:

- `schemaVersion: 2`, `evidenceFormat: "universallift-rebuild-v2"`,
  `theoremRole: "universal-lift"`, `id: <fixture-id>`.
- Binds: `cabolHash` (exact CABOL source), `generatedInputs` (generated
  project manifest digest + every proof-relevant generated Lean input digest),
  `deepPinClosure` (digests for PinnedConversion/PreparedDeep/PreparedComposed/
  PropSpecDeep(/NC)/TheoremsDeep/Refinement/Lift(/Kernel/Obs)/PinSpec(/Model/
  Neg)/UniversalLift — the modules present for that bank), `buildInputs`
  (`lean-toolchain`, `lakefile.lean`, `lake-manifest.json`), `dependencies`
  (declared revs + per-tree source digests, same tree policy as product),
  `proofTool` (nix-flake resolved identity, same fields as product),
  `toolIdentity` (same block as §1), `commandTarget` (exact Lake target),
  `logPath`+`logDigest` (one successful bounded log), `completion` (terminal
  `CABOL_BLASTER_COMPLETION_V1` record from the same run),
  `theoremObject` (fresh `.olean` digest from the same run), `recordedAt`,
  `formalMethodsOnly: true`.
- Legacy UL receipts (current `Build-completed` digest-only shape, incl. the
  Bank-09 `trusted-digest-only` architecture lock) classify
  `legacy-unsealed`; **no digest-only UL receipt can product-close a row**,
  Bank-09 included. The Bank-09 free-leaf research lock stays untouched as
  research provenance; it simply is not a product path.
- UL eligibility mirrors product controls: fresh-object removal before build,
  eligible-tool resolution, provenance stamp, terminal completion, zero exit.

**Per-bank required deep-pin module set (controller-derived from HEAD
`81e95a325`; a missing required module fails closed — Muse G1 P2-6).**
Sealed closure = exactly these modules, per bank:

- banks 04/05/07/08/10 (8): PinnedConversion, PreparedDeep, PropSpecDeep,
  PropSpecDeepNC, TheoremsDeep, PinSpec, Lift, UniversalLift.
- bank 01 (11): the 8 above plus PreparedComposed, LiftKernel, LiftObs.
- bank 09 (17): PinnedConversion, PreparedDeep, PreparedComposed,
  PropSpecDeep, PropSpecDeepNC, TheoremsDeep, PinSpecModel, PinSpecNeg, Lift,
  LiftKernel, LiftObs, LiftEq, Refinement, UniversalLift, DecisionDagCore,
  ObsCongruenceProbe, ObsCongruenceProbeBase.

Research/probe modules (bank-09 ObsCongruenceProbe*) are IN the sealed
closure (they are committed tree contents) but carry no product obligation;
the `deepPin.closureDigest` covers exactly the required set above.

### 3.1 Runner/provenance/validation split (C1/C2 boundary — Muse G1 P1-1)

Evidence-bearing targets are exactly `*.Theorems` (product) and
`CabolBlaster.UniversalLift` (UL). C1 extends `provenance_required`,
prior-object removal (delete prior `UniversalLift.olean`/`.ilean` on
UL-evidence runs), mandatory `BLASTER_NIX_PROOF_TOOLS` resolution, and
`build_completion` (accept `CabolBlaster.UniversalLift` as the evidence
target; `theoremObject` = the fresh UniversalLift `.olean`) to the UL target;
no other target may emit a stamp or completion, with a C4 negative per case.
The UL-evidence project is the generated project plus the copied-in committed
deep-pin modules; C1 extends the stamp with a `deepPin` section
`{bank, moduleDigests:{name:sha256}, closureDigest}` over the copied modules;
the receipt's `deepPinClosure` MUST equal the stamp's `closureDigest`, and
status re-verifies every module digest live against `test/blaster_bankNN_deep_pin/`.
The runner allowlists exactly `CabolBlaster.UniversalLift` as the UL-evidence
target (no manifest edit, no generator change) and refuses
`BLASTER_ALLOW_EXTRA_TARGETS=1` on any evidence-bearing run; status rejects
sealed completions whose `targets` contain a non-manifest-declared target.

## 4. Theorem-role axiom policy v2 (cabol.blaster.axiom-policy/v2)

Roles and per-role transitive-axiom rules (checked live at B5 via
`#print axioms` under `scripts/run_lake_timeout.sh`):

| role | targets | sorryAx | undeclared axioms | `blaster`-tactic deps |
|---|---|---|---|---|
| `product-final` | generated `CabolBlaster.Theorems` final theorem | forbidden | forbidden | recorded, permitted (pin companions aside, product finals may depend on `Blaster.Tactic.blasterProven` — this dependency is recorded, never presented as axiom-free) |
| `pattern-final` | `TheoremsDeep` finals | forbidden | forbidden | forbidden (strict constructive) |
| `pin-companion` | `PinSpec`/`PinSpecModel` `pin_success_to_model` | forbidden | forbidden | recorded, permitted |
| `lift` | `Lift.lean` exports | forbidden | forbidden | recorded, permitted |
| `universal-lift` | `UniversalLift.lean` main theorem | forbidden | forbidden | recorded, permitted |

- Policy file: `scripts/blaster_axiom_policy.json` (version string above; map
  role → target glob/ids → allowlist). `check_blaster_axiom_allowlist.py`
  consumes it; the structural deny-list semantics for `ProductPathDemo*` stay.
- **Live-check contract (C3 implements, the Wave-F driver consumes — Muse G1
  P2-4):** `print_blaster_product_axioms.sh --workdir <attempt-workdir>
  --theorem <qualified-id> --role <role> --policy
  scripts/blaster_axiom_policy.json --out <log>` under
  `scripts/run_lake_timeout.sh`; the per-row product-final `<qualified-id>` is
  the manifest `sourceTheorems` entry's `leanName` — the generator emits
  TOP-LEVEL theorem declarations (no `namespace` block), so the declaration's
  fully qualified name is the bare lowered name and `leanTheorem.module +
  '.' + leanTheorem.name` does NOT resolve (Wave-H smoke finding:
  `Unknown constant` on the first live check). Failing closed unless the
  manifest has exactly one such entry. (Controller amendment 2026-09-30;
  supersedes the module+name construction.)
- Every live check requires: complete expected declaration set, process exit
  0, reviewed role allowlist. Missing/partial/unexpected-axiom/failed output
  fails the gate. Each check log is retained and bound (declaration set
  digest, role, policy version, theorem-object digest).
- The directory-wide `deep_pin` heartbeat exemption is replaced by an exact
  reviewed allowlist of `set_option maxHeartbeats` sites; a missing required
  deep-pin module fails instead of being optional.

## 5. Campaign ledger and immutable attempt layout

- Machine ledger: `lode/critical-review/blaster-completion-2026-09-30/ledger.json`.
  Frozen row shape:
  `{row, path(direct|refinement), status(pending|running|attempted|closed|open),
  baseRevision, attempts:[{n, startedAt, command, profile, capSeconds,
  exitCode, outcome, logPath, receiptPath}], acceptedReceipt, evidenceDigest,
  axiomLog, notes}` plus top-level `{campaign, proofRevision, gates:{...}}`.
- Campaign evidence root (durable DISK retention, referenced by canonical
  receipts): `test/blaster_evidence/campaign-2026-09-30/<fixture-id>/`
  containing per-attempt `attempt-<n>/` dirs (bounded log copy, stamp
  extraction, axiom log, per-attempt workspace). Controller amendment
  (Wave-G freeze, 2026-09-30): the campaign root is GITIGNORED — attempt
  trees under `test/` would otherwise trip §1's untracked-file dirty rule
  and stale every stamp; canonical receipts in `test/blaster_evidence/`
  remain tracked and reference these repo-relative paths, so validation
  survives SCRATCH cleanup while retention is a documented on-disk policy
  (the proof worktree retains the full tree for the campaign's lifetime).
- Immutable attempts: a new attempt never writes into an existing attempt
  directory; failed retries append new `attempt-<n+1>`; the canonical Valid
  receipt and every referenced artifact remain byte-unchanged.
- **Retention ordering (G2 amendment — durable sealed inputs):** the driver
  copies each attempt log into its `attempt-<n>/` dir BEFORE invoking the
  receipt writer with `--log` pointing at that copy, so canonical receipts
  reference only campaign-root paths. BEYOND logs: the generated project and
  proof workspace are created INSIDE the attempt dir (per-attempt project
  root), so every sealed absolute path (manifest, artifacts, Lean sources,
  toolchain, lock, dependency trees, fresh olean) resolves inside the
  retained attempt tree and live validation survives SCRATCH cleanup. The
  driver never deletes a sealed attempt workspace; cleanup may only remove
  scratch that no receipt references.
- Required regression (contract seeded red in Wave B by B-CAP for
  logs/workdirs; the full receipt+artifact byte-identity red test is authored
  in the Wave-F WO, enforced from Wave F): successful receipt → failed retry
  → previous receipt + all referenced artifacts byte-identical. Row fields
  absent before the first attempt are null until then (P3-1).

## 6. Per-row timeout and profile authority

`test/blaster_prep_cek/ctf-matrix.tsv` is the single committed authority
(label, profile, cap). **Wave-H measured amendment (2026-09-30):** uniform
`3600` caps on every row (profiles unchanged) — the qualification-era
`1200` caps were calibrated for prepared-CEK cells, not full Theorems
proofs: three rows timed out mid-proof at 1200 s in the first campaign pass
(ctf-02/03/04, attempts preserved), the pre-campaign direct driver ran an
1800 s blanket, and the Makefile's heaviest rows measure ~3600 s. Drivers consume it;
no driver may export a blanket `BLASTER_LAKE_TIMEOUT_SECONDS` default ahead
of it. Cap validation reads `ctf-matrix.tsv` in both drivers (prep-CEK
matrix: the existing validator; direct matrix: the B-CAP reader asserting
identical label/cap/profile cells). The profile→env mapping lives in exactly
two places — `run_ctf_matrix.sh` (prep-CEK path) and the per-fixture Make
targets (direct path, e.g. the legacy-list chain for ctf-06/07/09) — and
B-CAP MUST NOT invent a third. Cap-drift (tampered/unknown row, cap change)
fails closed.

Controller amendment (B-CAP integration review, 2026-09-30): the direct
driver's profile block is TSV-sourced and therefore authority-driven, not an
invented mapping — accepted as a cross-check of the Make chain, with the
per-row profile env pinned by `scripts/test_blaster_direct_matrix_caps.sh`
(positive ctf-07 `legacy-list=1`; negatives: bank-13/ctf-04 plain must not
leak legacy env). Divergence between the driver's TSV-derived env and a
Make target's chain is a drift bug caught by those pins.

## 7. Fast aggregate shape (B2.2)

`make test-blaster-fast` = hermetic, no-Nix-realization aggregate:
OCaml generator suite (`dune exec -j 1 -- test/test_blaster_theorem.exe
-runner sequential`), status drift/vacuity/anti-fake-close + self-test,
selector strictness tests, manifest validator + runner tests, workspace-lock,
prep-CEK qualification + matrix unit checks, structural integrity
(incl. repaired heartbeat), pin fidelity, residual structural checks, axiom
policy structural check. Nix-requiring checks live under
`test-blaster-fast-integration` (realizes `blaster-proof-tools` once with a
precise prerequisite diagnostic). Generator identity joins the aggregate only
at B4 exit. Status self-tests accept an honestly open registry and use
isolated fixtures. CI runs the fast aggregate.

## 8. Frozen surfaces (hard law, restated)

CABOL lexer/parser/grammar/public syntax, migrated corpus syntax, and frozen
language-family sources are out of bounds. Fixes land in Blaster validation,
lowering, generated Lean, runner, and evidence tooling. New fixtures use
existing frozen syntax only.
