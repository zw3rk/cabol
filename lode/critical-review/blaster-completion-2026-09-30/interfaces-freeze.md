# Frozen shared interfaces — Blaster completion campaign 2026-09-30

Status: **FROZEN v1** (controller-authored, Stage A). Workers implement these
shapes exactly; any proposed change is a controller decision followed by a
dossier amendment, never a worker-side invention. References:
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
  runner at stamp time; `dirty` is true when `git status --porcelain` is
  non-empty for tracked proof-relevant paths (`scripts/`, `src/`, `flake.nix`,
  `flake.lock`). If git metadata is unavailable, `unknown` + `dirty: true`.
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
    "declarationSetDigest": "<hex64>", "outcome": "pass"}` (filled by the
    campaign driver at B5; a receipt without a live axiom check cannot
    product-close once B5 wiring lands — status enforces, not the writer).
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
- Campaign evidence root (durable, repo-tracked, referenced by canonical
  receipts): `test/blaster_evidence/campaign-2026-09-30/<fixture-id>/`
  containing per-attempt `attempt-<n>/` dirs (bounded log copy, stamp
  extraction, axiom log) — canonical receipts reference these repo-relative
  paths so validation survives SCRATCH cleanup.
- Immutable attempts: a new attempt never writes into an existing attempt
  directory; failed retries append new `attempt-<n+1>`; the canonical Valid
  receipt and every referenced artifact remain byte-unchanged.
- Required regression (red test authored in Wave B, enforced from Wave F):
  successful receipt → failed retry → previous receipt + all referenced
  artifacts byte-identical.

## 6. Per-row timeout and profile authority

`test/blaster_prep_cek/ctf-matrix.tsv` is the single committed authority
(label, profile, cap): 19× `plain 1200`; `ctf-06`/`ctf-09`
`legacy-list 1200`; `ctf-07` `legacy-list 3600`; `bank-04`
`legacy-list-data-only 1200`; `bank-13` `plain 3600`. Drivers consume it;
no driver may export a blanket `BLASTER_LAKE_TIMEOUT_SECONDS` default ahead
of it; profile→env mapping and cap validation are shared, not per-driver
inventions. Cap-drift (tampered/unknown row, cap change) fails closed.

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
