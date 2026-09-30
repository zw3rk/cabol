# Campaign driver — operator guide (WO-F)

Tool: `scripts/blaster_campaign.py` (Wave F, blaster completion campaign
2026-09-30). Unit suite: `scripts/test_blaster_campaign.py` (hermetic; no
Lake, no nix, no dune, no real proof execution). Frozen shapes:
`interfaces-freeze.md` v1.1 §2/§4/§5/§6.

## What it does

Runs the 24 campaign rows — **17 direct** fixtures via their per-fixture
Make targets and **7 refinement** fixtures (`bank-01/04/05/07/08/09/10`)
via the UniversalLift rebuild path plus the product theorem — strictly
serialized (one row, one attempt at a time; the driver never parallelizes
heavy rows), under one resumable ledger with immutable per-attempt
evidence and committed per-row timeout profiles.

Per row the driver:

1. Looks up `(profile, capSeconds)` in `test/blaster_prep_cek/ctf-matrix.tsv`
   (the single committed authority, freeze §6) after verifying the TSV
   matches the frozen 24-row matrix exactly.
2. Direct rows: runs `scripts/run_lake_timeout.sh <cap> -- make
   <per-fixture -nix target>` (every heavy command the driver launches —
   Make target, UL rebuild, live-check — is routed through
   `run_lake_timeout.sh` with the TSV cap; the per-row TSV cap and the
   shared profile env —
   `plain` / `legacy-list` / `legacy-list-data-only` — are exported exactly
   like `test/blaster_prep_cek/run_ctf_matrix.sh`).
   Refinement rows: first `scripts/run_lake_timeout.sh <cap> -- bash
   scripts/rebuild_blaster_universal_lift.sh <bank>` (the UL rebuild path;
   skipped only when a structurally sealed `universallift-rebuild-v2`
   receipt already exists AND the status classifier live-validates it —
   `universalLiftReceipt == eligible` from a fresh status-CLI call; a v2
   shape alone never earns a skip, the rebuild is forced with a ledger note
   otherwise), then the product step as above. **Both the UL receipt and
   the product receipt are required to close a refinement row** (plan
   B5.4).
3. On a Valid build: copies the bounded log into the attempt dir, runs the
   C3 live-check contract `scripts/run_lake_timeout.sh <cap> -- bash
   scripts/print_blaster_product_axioms.sh
   --workdir <generated project> --theorem <module>.<name> --role
   product-final --policy scripts/blaster_axiom_policy.json --out
   <attempt>/axiom.log` (the Python-side `cap + 120s` subprocess timeout is
   only a safety net; if it ever fires the row degrades to an error
   attempt, it never crashes the run), parses `declarationSetDigest=` from
   its output
   (the theorem id is `sourceTheorems[0].leanTheorem.module + '.' + name`
   of the generated project's `manifest.json`; ambiguity fails closed),
   then invokes `scripts/write_blaster_evidence_receipt.py` with
   `--log <attempt>/bounded.log --axiom-log <attempt>/axiom.log
   --declaration-set-digest <hex64> --policy-version
   cabol.blaster.axiom-policy/v2`. **Retention ordering:** the log copy
   lands in the attempt dir before the writer is invoked, so receipts
   reference only campaign-root repo-relative paths. **Closure gate
   (G2 P2-2):** writer-Valid is necessary, never sufficient — after the
   writer publishes a `Valid` receipt the driver re-classifies the row
   through a FRESH `blaster_status.py --print` call and requires
   `result == Valid` + `productClosed` before `status="closed"`; on
   refusal the row stays `attempted`, the attempt's `outcome` records the
   classifier's verdict (`stale`, `open`, `error`), and the row notes
   carry the full refusal reason. Failed attempts are archived by the
   official writer (content-addressed
   `test/blaster_evidence/attempts/<fid>/`); the driver never hand-writes
   a receipt.

## Prerequisites

The C3 axiom live-check hard-requires the pinned nix proof tools
(`scripts/print_blaster_product_axioms.sh` refuses to run without them).
Build them once (plan B5.2) and point the driver at the store path:

```bash
export BLASTER_NIX_PROOF_TOOLS="$(nix build .#blaster-proof-tools --no-link --print-out-paths)"
```

`BLASTER_NIX_PROOF_TOOLS` must name a directory with an executable
`bin/lake`; if `LAKE` is set in the driver's environment it must equal
`$BLASTER_NIX_PROOF_TOOLS/bin/lake` (the same pinned-tool law the
live-check script enforces). The driver validates this **before any
execution** and exits 2 with the build hint otherwise: a clean shell
refuses in seconds instead of burning hours of proofs and then failing
every row at the live-check gate.

## Commands

```bash
# Full 24-row campaign (17 direct + 7 refinement), serial:
python3 scripts/blaster_campaign.py

# A subset (validated against the frozen 24-row model; unknown or
# duplicate labels fail closed before anything runs):
python3 scripts/blaster_campaign.py --rows ctf-01-sell-nft,bank-01-deposit

# Resume: revalidate retained evidence of closed rows via the status CLI,
# skip what still validates; interrupted (`running`) or invalidated rows
# are reopened and re-executed — closure is never inherited:
python3 scripts/blaster_campaign.py --resume --rows ctf-01-sell-nft
```

Exit codes: `0` all requested rows closed; `1` some row not closed (see
ledger notes); `2` validation/usage refusal — the pre-flight checks
(proof tools, blanket timeout, TSV/ledger/rows drift) run before any
execution, but a status-CLI failure during `--resume` revalidation also
exits 2, possibly mid-campaign.

**Refused:** a blanket lake-timeout override. If `BLASTER_LAKE_TIMEOUT_SECONDS`
or `CABOL_LAKE_TIMEOUT_SECONDS` is set in the driver's environment the
driver exits 2 before running anything — per-row caps come only from
`ctf-matrix.tsv` (freeze §6). TSV drift (changed cap/profile, unknown or
missing row) also fails closed, naming the drifted rows.

Controller scheduling: heavy rows are serialized by the driver itself; run
it under the campaign controller's scheduling regime (`-j 1` equivalents
hold inside the proof chain).

## Ledger

`lode/critical-review/blaster-completion-2026-09-30/ledger.json`, top level
untouched except the `rows` section (frozen §5 shape). Row:

```json
{
  "row": "<fixture-id>", "path": "direct|refinement",
  "status": "pending|running|attempted|closed|open",
  "baseRevision": "<git rev recorded when the row first closes, else null>",
  "attempts": [{"n": 1, "startedAt": "...", "command": "...",
                "profile": "plain|legacy-list|legacy-list-data-only",
                "capSeconds": 1200, "exitCode": 0, "outcome": "Valid",
                "logPath": "test/blaster_evidence/campaign-2026-09-30/...",
                "receiptPath": "test/blaster_evidence/<fid>.json"}],
  "acceptedReceipt": "...", "evidenceDigest": "<receipt logDigest>",
  "axiomLog": ".../attempt-1/axiom.log", "notes": ["..."]
}
```

Fields absent before the first attempt stay `null` (P3-1). Writes are
atomic (tmp + rename). The ledger is append-only across retries: a failed
retry appends `attempt-<n+1>` and never rewrites an earlier attempt record.
While the campaign's top-level `proofRevision` is still `null` (pre-B5.2),
the real status classifier classifies every receipt stale (freeze §1
closure eligibility), so full-campaign runs close 0/24 by design; each
closure refusal is recorded on the attempt and in the row notes.

Statuses: `open` never-attempted/reopened; `running` mid-execution (a stale
`running` row seen by a later run is reopened with a note — it means an
interrupted run); `attempted` executed but not closed; `closed` product
receipt `Valid` (refinement rows: plus a sealed UL receipt). `pending` is
accepted by the loader and treated like `open`. An attempt whose writer
receipt the status classifier refuses carries the classifier's verdict in
its `outcome` (`stale` / `open` / `error` instead of `Valid`) and its
refusal reason in the row notes — the frozen §5 attempt shape is unchanged.

## Evidence layout and retention policy

```
test/blaster_evidence/
  campaign-2026-09-30/<fixture-id>/attempt-<n>/   # immutable, driver-owned
    bounded.log      # copy of the attempt's bounded make log (pre-writer)
    axiom.log        # retained C3 live-check output (Valid attempts)
    ul-rebuild.log   # refinement rows: UL rebuild log copy
    workspace/       # per-attempt project root (freeze §5 G2 amendment)
      <fixture-id>.blaster/   # generated project + proof workspace
      ul/                     # refinement rows: UL rebuild workdir
  <fixture-id>.json                  # canonical product receipt (writer CLI)
  <fixture-id>-universallift.json    # UL receipt (official UL rebuild path)
  attempts/<fixture-id>/<sha>.json   # failed-attempt archive (writer CLI)
```

Attempt directories are created once and never written again; a retry uses
the next free `attempt-<n>` (numbering also scans existing dirs, so a
killed run's partial attempt dir is never reused). Canonical receipts bind
only repo-relative campaign-root paths, so validation survives SCRATCH /
workspace cleanup. **Per-attempt durable workspace (G2 P1-4 / freeze §5
amendment):** the generated project and proof workspace are created INSIDE
the attempt dir (`attempt-<n>/workspace/`), so every sealed absolute path
(manifest, artifacts, Lean sources, toolchain, lock, dependency trees,
fresh olean) resolves inside the retained attempt tree and live validation
survives cleanup. That covers the project/workspace paths: nix-store paths
(pinned toolchain, proof tools) and the tool-identity digests are
pinned-durable outside the attempt tree by construction. The driver never
deletes a sealed attempt workspace —
there is no post-attempt rmtree; cleanup may only remove scratch that no
receipt references, and the workspace is referenced evidence, not scratch.

## Resume semantics

`--resume` revalidates ALL retained evidence for every already-closed row
through the status CLI (`scripts/blaster_status.py --print`: live receipt
validation, `result == Valid`, `productClosed`, refinement rows additionally
`universalLiftReceipt == eligible`) plus ledger-level byte-identity checks
(accepted receipt present and `Valid`; the accepted attempt's log copy and
axiom log exist; the log copy still hashes to the receipt's `logDigest`;
digest agreement with the registry). Any invalidation downgrades the row to
`open`, clears the row's acceptance state (`acceptedReceipt`, `evidenceDigest`,
`axiomLog` — the on-disk evidence stays byte-unchanged), records the reason
in `notes`, and re-executes it; acceptance is re-earned only by a fresh
attempt passing the closure gate. Rows already closed and still valid are
skipped. Without `--resume` every requested row re-executes (a closure is
re-earned, never inherited); the writer's semantics keep the earlier
canonical receipt and its artifacts byte-identical when a retry fails.

## Tests

```bash
timeout 600 python3 scripts/test_blaster_campaign.py
python3 -m py_compile scripts/blaster_campaign.py
```

The suite (31 tests) drives the driver against PATH-shimmed `make` and
scratch-repo fakes for `run_lake_timeout.sh`,
`print_blaster_product_axioms.sh`, `write_blaster_evidence_receipt.py`,
`blaster_status.py`, and `rebuild_blaster_universal_lift.sh` (B-CAP's
pattern), covering: row-set validation negatives (unknown/duplicate/missing,
TSV drift incl. duplicate-row and non-integer-cap cells, ledger drift); cap
pinning (ctf-07/bank-13 at 3600, plain 1200) with exact profile env;
blanket-override refusal (env + grep-level negatives); the fail-closed
`BLASTER_NIX_PROOF_TOOLS` prerequisite (unset/empty/invalid/non-executable/
`LAKE`-mismatch exits 2 before any execution — G4 P2-2); the required
regression (successful receipt → failed retry → receipt and every
referenced artifact byte-unchanged, attempts append-only, failure archive
linked in the notes); resume after SIGKILL mid-row (closed rows skipped
after revalidation, interrupted row reopened, partial attempt dir never
reused); invalidated closure reopen (including: with the invalidating
condition still present the re-executed row must NOT re-close — the P2-2
gate); retention ordering (writer `--log` inside the attempt dir); every
heavy command bounded through `run_lake_timeout.sh` at the TSV cap — make
target, UL rebuild, and the C3 live-check alike (G4 P2-1); live-check
contract invocation with manifest-derived theorem id and outputs forwarded
to the writer, plus its failure legs (nonzero exit, missing
`declarationSetDigest` — P3-2); refinement dual-receipt requirement; frozen
§5 ledger shape; derived make targets pinned against the real committed
Makefile (P3-9); and the G2 corrective guards — durable per-attempt
workspace surviving the row (P1-4), the writer-Valid-but-status-open
refusal with recorded verdict (P2-2, `stale` and `open` verdicts), and the
stale-shaped UL receipt forcing a rebuild instead of a skip (P2-3, plus
the live-validated skip positive). The fake status CLI mirrors the real
classifier's result/UL-eligibility derivation: `productClosed` is derived
(refinement rows additionally require a sealed-eligible UL receipt), never
hand-set; the vacuity/pure-ACCEPT/source-lift legs are untestable seams
the driver delegates to the real CLI.
