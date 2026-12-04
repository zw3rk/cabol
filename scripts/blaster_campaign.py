#!/usr/bin/env python3
"""Blaster completion-campaign driver (WO-F, 2026-09-30).

Runs the 24 campaign rows — 17 direct fixtures via their per-fixture Make
targets and 7 refinement fixtures via the UniversalLift rebuild path plus
the product theorem — under one resumable JSON ledger
(`lode/critical-review/blaster-completion-2026-09-30/ledger.json`,
interfaces-freeze.md v1.1 §5), with immutable per-attempt evidence
directories, committed per-row timeout profiles
(`test/blaster_prep_cek/ctf-matrix.tsv`, §6), and retention of every
artifact a canonical receipt references.

Law this driver implements (WO-F required behavior):
  1. Exact row-set validation before any execution: unknown, duplicate, or
     missing rows fail closed, naming the problem rows.
  2. One ledger per campaign; every attempt appends the frozen §5 attempt
     record `{n, startedAt, command, profile, capSeconds, exitCode,
     outcome, logPath, receiptPath}`; writes are atomic (tmp + rename).
  3. Immutable attempts: `test/blaster_evidence/campaign-2026-09-30/<fid>/
     attempt-<n>/` is created once and never rewritten; the bounded log is
     COPIED into the attempt dir BEFORE the receipt writer is invoked with
     `--log` pointing at that copy (§5 retention ordering), so receipts
     reference only campaign-root repo-relative paths. Per the §5 G2
     amendment the generated project and proof workspace are created
     INSIDE the attempt dir (per-attempt project root), so every sealed
     absolute path (manifest, artifacts, Lean sources, toolchain, lock,
     dependency trees, fresh olean) resolves inside the retained attempt
     tree; the driver NEVER deletes a sealed attempt workspace — cleanup
     may only remove scratch that no receipt references, and the workspace
     is referenced evidence, not scratch.
  4. Caps come from the committed TSV per row; a blanket
     BLASTER/CABOL_LAKE_TIMEOUT_SECONDS override in the environment is
     refused; TSV drift vs the frozen matrix fails closed (same frozen
     table as scripts/test_blaster_direct_matrix.sh).
  5. Direct rows: per-fixture Make target under scripts/run_lake_timeout.sh
     with the TSV cap, then the C3 live-check contract
     (print_blaster_product_axioms.sh, §4) — itself routed through
     scripts/run_lake_timeout.sh with the row's TSV cap (G4 P2-1) — and the
     receipt writer CLI.
     Refinement rows: the UL rebuild path (rebuild_blaster_universal_lift.sh)
     then the product theorem; BOTH receipts are required to close (B5.4).
     Rows are strictly serialized; `--rows` and `--resume` are honored.
  6. Resume revalidates ALL retained evidence for already-closed rows
     through the status CLI before skipping; any invalidation downgrades
     the row to open and records it — closure is never inherited.
  7. Writer-Valid is necessary, never sufficient (G2 P2-2): after the
     writer publishes a Valid receipt the driver re-classifies the row
     through a FRESH status-CLI invocation and requires `Valid` +
     `productClosed` before status="closed"; the classifier's verdict is
     recorded on the attempt (outcome) and the refusal reason in the row
     notes. The refinement UL skip-if-sealed path likewise live-validates
     the existing receipt through the status classifier (universalLiftReceipt
     == eligible) before skipping the rebuild (G2 P2-3) — a v2 shape alone
     never earns a skip.

No receipt is ever hand-written here: product receipts go through
scripts/write_blaster_evidence_receipt.py only; UniversalLift receipts are
published by the official UL rebuild path. Heavy execution is expected to
be controller-scheduled; this process never parallelizes rows.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from datetime import datetime, timezone
from pathlib import Path

REPO = Path(
    os.environ.get("CABOL_BLASTER_REPO_ROOT", Path(__file__).resolve().parent.parent)
).resolve()

DOSSIER_REL = Path("lode/critical-review/blaster-completion-2026-09-30")
LEDGER_REL = DOSSIER_REL / "ledger.json"
CAMPAIGN_ROOT_REL = Path("test/blaster_evidence/campaign-2026-09-30")
TSV_REL = Path("test/blaster_prep_cek/ctf-matrix.tsv")
POLICY_REL = Path("scripts/blaster_axiom_policy.json")
POLICY_VERSION = "cabol.blaster.axiom-policy/v2"
WRITER_REL = Path("scripts/write_blaster_evidence_receipt.py")
STATUS_REL = Path("scripts/blaster_status.py")
LIVE_CHECK_REL = Path("scripts/print_blaster_product_axioms.sh")
UL_REBUILD_REL = Path("scripts/rebuild_blaster_universal_lift.sh")
RLT_REL = Path("scripts/run_lake_timeout.sh")

EVIDENCE_REL = Path("test/blaster_evidence")

# Frozen row model (interfaces-freeze v1.1 §5/§6; mirrors blaster_status.py
# DIRECT_IDS/RESIDUAL_IDS and the committed ledger row order).
DIRECT_ROWS = [
    "ctf-01-sell-nft",
    "ctf-02-vesting",
    "ctf-03-multisig-treasury",
    "ctf-04-tipjar",
    "ctf-05-purchase-offer",
    "ctf-06-tipjar-v2",
    "ctf-07-multisig-treasury-v2",
    "ctf-08-lending",
    "ctf-09-multisig-treasury-v3",
    "ctf-10-king-of-cardano",
    "bank-00-core-invariant",
    "bank-02-mutual-exclusion",
    "bank-03-increase-balance",
    "bank-06-free-mint",
    "bank-11-cheques",
    "bank-12-free-pass",
    "bank-13-almost-there",
]
REFINEMENT_ROWS = [
    "bank-01-deposit",
    "bank-04-lifecycle",
    "bank-05-misconfiguration",
    "bank-07-no-mint-no-problem",
    "bank-08-self-collision",
    "bank-09-twin-bank",
    "bank-10-transfer",
]
ALL_ROWS = DIRECT_ROWS + REFINEMENT_ROWS
ROW_PATH = {fid: ("direct" if fid in DIRECT_ROWS else "refinement") for fid in ALL_ROWS}
BANK_NUM = {
    "bank-01-deposit": "01",
    "bank-04-lifecycle": "04",
    "bank-05-misconfiguration": "05",
    "bank-07-no-mint-no-problem": "07",
    "bank-08-self-collision": "08",
    "bank-09-twin-bank": "09",
    "bank-10-transfer": "10",
}

# Frozen per-row authority (interfaces-freeze.md §6, Wave-H measured
# amendment): uniform 3600s caps — the qualification-era 1200s caps were
# calibrated for prepared-CEK cells, not full Theorems proofs (three rows
# timed out mid-proof at 1200s in the first campaign pass; the pre-campaign
# direct driver ran a 1800s blanket; Makefile's heaviest rows measure
# ~3600s). Profiles unchanged.
FROZEN_MATRIX = {
    "ctf-01-sell-nft": ("plain", 3600),
    "ctf-02-vesting": ("plain", 3600),
    "ctf-03-multisig-treasury": ("plain", 3600),
    "ctf-04-tipjar": ("plain", 3600),
    "ctf-05-purchase-offer": ("plain", 3600),
    "ctf-06-tipjar-v2": ("legacy-list", 3600),
    "ctf-07-multisig-treasury-v2": ("legacy-list", 3600),
    "ctf-08-lending": ("plain", 3600),
    "ctf-09-multisig-treasury-v3": ("legacy-list", 3600),
    "ctf-10-king-of-cardano": ("plain", 3600),
    "bank-00-core-invariant": ("plain", 3600),
    "bank-01-deposit": ("plain", 3600),
    "bank-02-mutual-exclusion": ("plain", 3600),
    "bank-03-increase-balance": ("plain", 3600),
    "bank-04-lifecycle": ("legacy-list-data-only", 3600),
    "bank-05-misconfiguration": ("plain", 3600),
    "bank-06-free-mint": ("plain", 3600),
    "bank-07-no-mint-no-problem": ("plain", 3600),
    "bank-08-self-collision": ("plain", 3600),
    "bank-09-twin-bank": ("plain", 3600),
    "bank-10-transfer": ("plain", 3600),
    "bank-11-cheques": ("plain", 3600),
    "bank-12-free-pass": ("plain", 3600),
    "bank-13-almost-there": ("plain", 3600),
}

FROZEN_ATTEMPT_FIELDS = (
    "n",
    "startedAt",
    "command",
    "profile",
    "capSeconds",
    "exitCode",
    "outcome",
    "logPath",
    "receiptPath",
)
FROZEN_ROW_FIELDS = (
    "row",
    "path",
    "status",
    "baseRevision",
    "attempts",
    "acceptedReceipt",
    "evidenceDigest",
    "axiomLog",
    "notes",
)


class UsageError(Exception):
    """Validation/usage failure (driver exit 2). Pre-flight refusals
    (prerequisites, blanket overrides, TSV/ledger/rows drift) happen before
    any execution; a status-CLI failure during --resume revalidation raises
    this mid-campaign."""


class StatusCLIError(Exception):
    """The status classifier CLI failed or emitted an unusable registry."""


PROOF_TOOLS_HINT = (
    "Set BLASTER_NIX_PROOF_TOOLS to: "
    "nix build .#blaster-proof-tools --no-link --print-out-paths"
)


def proof_tools_error(env: dict) -> str | None:
    """G4 P2-2: validate the C3 live-check prerequisite up front, mirroring
    the pinned-tool law of print_blaster_product_axioms.sh (which itself
    exits 1 — but only AFTER the expensive proof steps): the campaign drive
    requires BLASTER_NIX_PROOF_TOOLS naming a directory with an executable
    bin/lake, and LAKE — when set — must equal that pinned lake. Returns
    the refusal message, or None when the prerequisite holds."""
    tools = env.get("BLASTER_NIX_PROOF_TOOLS") or ""
    if not tools:
        return (
            "BLASTER_NIX_PROOF_TOOLS is required for the axiom live-check. "
            + PROOF_TOOLS_HINT
        )
    pinned_lake = Path(tools) / "bin" / "lake"
    if not pinned_lake.is_file() or not os.access(pinned_lake, os.X_OK):
        return (
            "BLASTER_NIX_PROOF_TOOLS must name a directory with an "
            f"executable bin/lake (got {tools!r}). " + PROOF_TOOLS_HINT
        )
    lake_env = env.get("LAKE")
    if lake_env and lake_env != str(pinned_lake):
        return f"LAKE must be {pinned_lake} (got {lake_env!r}). " + PROOF_TOOLS_HINT
    return None


def fail_usage(message: str) -> None:
    raise UsageError(message)


def utcnow() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def sha256_file(path: Path) -> str:
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def make_target(fid: str) -> str:
    return "test-blaster-" + "-".join(fid.split("-")[:2]) + "-nix"


def git_head(repo: Path) -> str:
    try:
        out = subprocess.run(
            ["git", "rev-parse", "HEAD"],
            cwd=str(repo),
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            timeout=30,
        )
        rev = out.stdout.decode("utf-8", "replace").strip()
        if out.returncode == 0 and re.fullmatch(r"[0-9a-f]{40}", rev):
            return rev
    except (OSError, subprocess.SubprocessError):
        pass
    return "unknown"


def atomic_write_json(path: Path, payload: dict) -> None:
    data = (json.dumps(payload, indent=2) + "\n").encode("utf-8")
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix="." + path.name + ".", dir=str(path.parent))
    try:
        with os.fdopen(fd, "wb") as handle:
            handle.write(data)
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(tmp, path)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)


def validate_matrix_tsv(repo: Path) -> dict:
    """The committed TSV must be exactly the frozen matrix (freeze §6)."""
    tsv = repo / TSV_REL
    if not tsv.is_file():
        fail_usage(f"matrix authority TSV is not readable: {TSV_REL}")
    actual: dict[str, tuple[str, int]] = {}
    problems: list[str] = []
    for lineno, line in enumerate(tsv.read_text(encoding="utf-8").splitlines(), 1):
        if not line.strip():
            continue
        parts = line.split("\t")
        if len(parts) != 3:
            problems.append(f"line {lineno}: expected 3 tab-separated cells")
            continue
        label, profile, cap = parts
        if label in actual:
            problems.append(f"duplicate row {label}")
            continue
        try:
            actual[label] = (profile, int(cap))
        except ValueError:
            problems.append(f"{label}: non-integer cap {cap!r}")
    for label in sorted(set(actual) - set(FROZEN_MATRIX)):
        problems.append(f"unknown row {label}")
    for label in sorted(set(FROZEN_MATRIX) - set(actual)):
        problems.append(f"missing row {label}")
    for label in sorted(set(actual) & set(FROZEN_MATRIX)):
        if actual[label] != FROZEN_MATRIX[label]:
            frozen = FROZEN_MATRIX[label]
            problems.append(
                f"cap/profile drift on {label}: TSV has {actual[label][1]}s/"
                f"{actual[label][0]}, frozen matrix requires {frozen[1]}s/{frozen[0]}"
            )
    if problems:
        fail_usage(
            f"{TSV_REL} does not match the frozen matrix "
            f"(interfaces-freeze.md §6): " + "; ".join(problems)
        )
    return actual


def validate_policy(repo: Path) -> None:
    policy_path = repo / POLICY_REL
    try:
        policy = json.loads(policy_path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        fail_usage(f"axiom policy unreadable at {POLICY_REL}: {exc}")
    version = policy.get("version") if isinstance(policy, dict) else None
    if version != POLICY_VERSION:
        fail_usage(
            f"axiom policy version drift: {POLICY_REL} declares {version!r}, "
            f"driver requires {POLICY_VERSION!r}"
        )


def validate_ledger_rows(ledger: dict) -> None:
    rows = ledger.get("rows")
    if not isinstance(rows, list):
        fail_usage("ledger.json has no rows section (frozen §5 layout)")
    seen: dict[str, dict] = {}
    problems: list[str] = []
    for row in rows:
        if not isinstance(row, dict) or not isinstance(row.get("row"), str):
            problems.append("row entry without a row label")
            continue
        label = row["row"]
        if label in seen:
            problems.append(f"duplicate row {label}")
            continue
        seen[label] = row
        expected_path = ROW_PATH.get(label)
        if expected_path is None:
            problems.append(f"unknown row {label}")
        elif row.get("path") != expected_path:
            problems.append(
                f"row {label} declares path {row.get('path')!r}, "
                f"campaign model requires {expected_path!r}"
            )
    for label in ALL_ROWS:
        if label not in seen:
            problems.append(f"missing row {label}")
    if problems:
        fail_usage(
            "ledger rows section does not match the frozen 24-row "
            "17 direct / 7 refinement model: " + "; ".join(problems)
        )


def normalize_row(raw: dict) -> dict:
    """Fill the frozen §5 row shape; fields absent before the first attempt
    stay null (P3-1)."""
    row = {"row": raw["row"], "path": raw["path"]}
    row["status"] = raw.get("status") or "open"
    row["baseRevision"] = raw.get("baseRevision")
    attempts = raw.get("attempts")
    row["attempts"] = attempts if isinstance(attempts, list) else []
    row["acceptedReceipt"] = raw.get("acceptedReceipt")
    row["evidenceDigest"] = raw.get("evidenceDigest")
    row["axiomLog"] = raw.get("axiomLog")
    notes = raw.get("notes")
    row["notes"] = notes if isinstance(notes, list) else []
    return row


def parse_rows_request(value: str | None) -> list[str]:
    if value is None:
        return list(ALL_ROWS)
    labels = [token.strip() for token in value.split(",")]
    problems: list[str] = []
    seen: set[str] = set()
    for label in labels:
        if not label:
            problems.append("empty row label in --rows")
            continue
        if label in seen:
            problems.append(f"duplicate row {label}")
        seen.add(label)
        if label not in ROW_PATH:
            problems.append(f"unknown row {label}")
    if not labels or all(not label for label in labels):
        problems.append("--rows requested no rows")
    if problems:
        fail_usage("invalid --rows request: " + "; ".join(problems))
    requested = [label for label in ALL_ROWS if label in seen]
    return requested


def child_env(fid: str, profile: str, cap: int, workspace: Path) -> dict:
    """Per-row environment: the TSV cap and profile env, nothing blanket."""
    env = dict(os.environ)
    env.pop("CABOL_LAKE_TIMEOUT_SECONDS", None)
    env["BLASTER_LAKE_TIMEOUT_SECONDS"] = str(cap)
    env["BLASTER_CTF_WORKDIR"] = str(workspace)
    env["BLASTER_CTF_KEEP_WORKDIR"] = "1"
    env["BLASTER_CTF_CASES"] = fid
    if profile == "plain":
        env.pop("BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES", None)
        env.pop("BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY", None)
    elif profile == "legacy-list":
        env["BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES"] = "1"
        env.pop("BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY", None)
    elif profile == "legacy-list-data-only":
        env["BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES"] = "1"
        env["BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY"] = "1"
    else:
        fail_usage(f"unknown matrix profile for {fid}: {profile!r}")
    return env


FALSIFIED_MARKERS = (
    "❌ Falsified",
    "Goal was falsified",
    "Tactic `blaster` failed: Goal was falsified",
)
COMPLETE_MARKER = "strict Cardano CTF Blaster Lake targets complete"
ERROR_MARKERS = (
    "error: Lean exited",
    "error: build failed",
    "Blaster target failed",
)


# The writer's exact derive_failed_log_outcome timeout markers
# (blaster_provenance.py) so the driver's classification precedence
# matches the writer's; run_lake_timeout.sh's uppercase "TIMED OUT" is
# covered on both sides via rc == 124 (G4 P3-7).
TIMEOUT_MARKERS = (
    "Blaster Lake build timed out after",
    "Blaster Lake build CabolBlaster.Theorems timed out after",
)


def classify_make_run(runner_exit: int, log_text: str) -> str:
    """Aligned with the writer's derive_failed_log_outcome precedence:
    timeout > Falsified > error; Valid only with exit 0 + completion."""
    timeout_seen = runner_exit == 124 or any(
        marker in log_text for marker in TIMEOUT_MARKERS
    )
    falsified_seen = any(marker in log_text for marker in FALSIFIED_MARKERS)
    if timeout_seen:
        return "timeout"
    if falsified_seen:
        return "Falsified"
    if runner_exit == 0 and COMPLETE_MARKER in log_text and not any(
        marker in log_text for marker in ERROR_MARKERS
    ):
        return "Valid"
    return "error"


def manifest_lean_module(project_dir: Path) -> str:
    """Import module (manifest leanTheorem.module) for the live check."""
    manifest_path = project_dir / "manifest.json"
    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return ""
    sources = manifest.get("sourceTheorems")
    if isinstance(sources, list) and len(sources) == 1 and isinstance(sources[0], dict):
        lean = sources[0].get("leanTheorem")
        if isinstance(lean, dict):
            return str(lean.get("module") or "")
    return ""


def extract_theorem_id(project_dir: Path) -> tuple[str | None, str | None]:
    """Per-row product-final qualified id: exactly one sourceTheorems entry
    with leanTheorem module + name (interfaces-freeze §4), else fail closed."""
    manifest_path = project_dir / "manifest.json"
    if not manifest_path.is_file():
        return None, f"generated manifest missing: {manifest_path}"
    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        return None, f"generated manifest unreadable: {exc}"
    sources = manifest.get("sourceTheorems")
    if not isinstance(sources, list) or len(sources) != 1:
        return None, (
            "generated manifest must declare exactly one sourceTheorems entry, "
            f"found {len(sources) if isinstance(sources, list) else 'non-list'}"
        )
    lean = sources[0].get("leanTheorem") if isinstance(sources[0], dict) else None
    if (
        not isinstance(lean, dict)
        or not isinstance(lean.get("module"), str)
        or not isinstance(lean.get("name"), str)
    ):
        return None, "sourceTheorems entry has no leanTheorem module/name"
    module = lean["module"]
    name = lean["name"]
    if not module or not name:
        return None, "sourceTheorems leanTheorem module/name must be non-empty"
    # The generator emits top-level declarations (no namespace block), so the
    # declaration's qualified name is the bare leanName (freeze §4 amendment;
    # module+'.'+name does not resolve — Wave-H smoke finding).
    lean_name = sources[0].get("leanName") if isinstance(sources[0], dict) else None
    if not isinstance(lean_name, str) or not lean_name:
        return None, "sourceTheorems entry has no leanName"
    return lean_name, None  # (bare declaration id; module read separately)


class CampaignDriver:
    def __init__(self, repo: Path, requested: list[str], resume: bool):
        self.repo = repo
        self.requested = requested
        self.resume = resume
        self.matrix = validate_matrix_tsv(repo)
        validate_policy(repo)
        self.ledger_path = repo / LEDGER_REL
        if not self.ledger_path.is_file():
            fail_usage(f"campaign ledger missing: {LEDGER_REL}")
        try:
            ledger = json.loads(self.ledger_path.read_text(encoding="utf-8"))
        except (OSError, ValueError) as exc:
            fail_usage(f"campaign ledger unreadable: {exc}")
        validate_ledger_rows(ledger)
        self.ledger = ledger
        self.rows = {
            raw["row"]: normalize_row(raw)
            for raw in ledger["rows"]
            if isinstance(raw, dict) and isinstance(raw.get("row"), str)
        }
        self._status_registry: dict | None = None

    # -- ledger ------------------------------------------------------------

    def save_ledger(self) -> None:
        self.ledger["rows"] = [self.rows[fid] for fid in ALL_ROWS]
        atomic_write_json(self.ledger_path, self.ledger)

    def note(self, fid: str, message: str) -> None:
        self.rows[fid]["notes"].append(f"{utcnow()} {message}")

    # -- status CLI (resume revalidation + closure/skip gates) --------------

    def run_status_cli(self) -> dict:
        """One FRESH status-CLI invocation -> {fixture-id: fixture}.

        Never cached: the P2-2 closure gate and the P2-3 UL skip gate must
        classify the evidence as it exists right now (a receipt written
        moments ago must be visible), unlike the resume path below which
        may reuse one registry for revalidating untouched rows.
        """
        try:
            proc = subprocess.run(
                [sys.executable, str(self.repo / STATUS_REL), "--print"],
                cwd=str(self.repo),
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                timeout=300,
            )
        except subprocess.TimeoutExpired:
            # G4 P3-1: degrade to the existing gate-refusal / resume-exit-2
            # paths instead of crashing with a traceback.
            raise StatusCLIError("status CLI timed out after 300s") from None
        if proc.returncode != 0:
            raise StatusCLIError(
                "status CLI failed: "
                + proc.stderr.decode("utf-8", "replace").strip()
            )
        try:
            registry = json.loads(proc.stdout.decode("utf-8"))
        except ValueError as exc:
            raise StatusCLIError(f"status CLI emitted unparsable JSON: {exc}") from exc
        fixtures = registry.get("fixtures") if isinstance(registry, dict) else None
        if not isinstance(fixtures, list):
            raise StatusCLIError("status CLI registry has no fixtures list")
        return {
            fx.get("id"): fx for fx in fixtures if isinstance(fx, dict)
        }

    def status_registry(self) -> dict:
        if self._status_registry is None:
            try:
                self._status_registry = self.run_status_cli()
            except StatusCLIError as exc:
                fail_usage(f"status CLI failed during resume revalidation: {exc}")
        return self._status_registry

    def classify_row(self, fid: str) -> tuple[dict | None, str | None]:
        """Fresh (uncached) status classification of one row's retained
        evidence — the P2-2 closure gate and the P2-3 UL skip gate.
        Returns (fixture, error_reason); fixture is None on error."""
        try:
            registry = self.run_status_cli()
        except StatusCLIError as exc:
            return None, str(exc)
        return registry.get(fid), None

    def revalidate_closed_row(self, fid: str) -> bool:
        """Revalidate ALL retained evidence before skipping a closed row.
        Returns True when the closure still holds."""
        row = self.rows[fid]
        fixture = self.status_registry().get(fid)
        reasons: list[str] = []
        if fixture is None:
            reasons.append("status registry has no fixture entry")
        else:
            if fixture.get("result") != "Valid":
                reasons.append(
                    f"status CLI reports result={fixture.get('result')!r}, need Valid"
                )
            if not fixture.get("productClosed"):
                reasons.append("status CLI does not classify the row product-closed")
            if (
                row.get("evidenceDigest")
                and fixture.get("evidenceDigest") != row["evidenceDigest"]
            ):
                reasons.append(
                    "status evidenceDigest differs from the ledger's accepted digest"
                )
            if ROW_PATH[fid] == "refinement" and fixture.get(
                "universalLiftReceipt"
            ) != "eligible":
                reasons.append(
                    "universalLiftReceipt="
                    f"{fixture.get('universalLiftReceipt')!r}, need eligible"
                )
        accepted = row.get("acceptedReceipt")
        if not accepted:
            reasons.append("closed row has no accepted receipt")
        else:
            receipt_path = self.repo / accepted
            if not receipt_path.is_file():
                reasons.append(f"accepted receipt missing: {accepted}")
            else:
                try:
                    receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
                except (OSError, ValueError) as exc:
                    reasons.append(f"accepted receipt unreadable: {exc}")
                    receipt = None
                if receipt is not None:
                    if receipt.get("result") != "Valid":
                        reasons.append("accepted receipt no longer records Valid")
                    digest = receipt.get("logDigest") or receipt.get("digest")
                    log_path = None
                    for attempt in reversed(row["attempts"]):
                        if attempt.get("logPath"):
                            log_path = attempt["logPath"]
                            break
                    if digest and log_path:
                        log_file = self.repo / log_path
                        if not log_file.is_file():
                            reasons.append(f"referenced attempt log missing: {log_path}")
                        elif sha256_file(log_file) != digest:
                            reasons.append(
                                f"referenced attempt log bytes differ from logDigest: {log_path}"
                            )
                    if row.get("axiomLog"):
                        axiom_file = self.repo / row["axiomLog"]
                        if not axiom_file.is_file():
                            reasons.append(f"referenced axiom log missing: {row['axiomLog']}")
        if reasons:
            # Downgrade: the row stops claiming acceptance — a reopened row
            # whose evidence the classifier just refused must not keep an
            # acceptedReceipt/evidenceDigest/axiomLog pointing at refused
            # evidence (closure is never inherited; the files on disk stay
            # byte-unchanged). Acceptance is re-earned only by a fresh
            # attempt passing the P2-2 gate.
            row["status"] = "open"
            row["acceptedReceipt"] = None
            row["evidenceDigest"] = None
            row["axiomLog"] = None
            self.note(
                fid,
                "resume: closed evidence invalidated (acceptance cleared, "
                "row reopened): " + "; ".join(reasons),
            )
            return False
        return True

    # -- attempts -----------------------------------------------------------

    def next_attempt_number(self, fid: str) -> int:
        row = self.rows[fid]
        highest = 0
        for attempt in row["attempts"]:
            try:
                highest = max(highest, int(attempt.get("n", 0)))
            except (TypeError, ValueError):
                pass
        campaign_dir = self.repo / CAMPAIGN_ROOT_REL / fid
        if campaign_dir.is_dir():
            for entry in campaign_dir.iterdir():
                match = re.fullmatch(r"attempt-(\d+)", entry.name)
                if match:
                    highest = max(highest, int(match.group(1)))
        return highest + 1

    def attempt_record(self, **fields) -> dict:
        record = {name: None for name in FROZEN_ATTEMPT_FIELDS}
        record.update(fields)
        return record

    # -- heavy steps ---------------------------------------------------------

    def run_bounded(self, cap: int, command: list, log_path: Path, env: dict) -> tuple:
        """Route one heavy command through scripts/run_lake_timeout.sh with
        the TSV cap (WO-F bounded-verification law). run_lake_timeout.sh
        itself enforces the cap; the subprocess timeout is a safety net and
        degrades to the same exit-124 timeout outcome."""
        started = time.monotonic()
        try:
            with log_path.open("wb") as handle:
                proc = subprocess.run(
                    ["bash", str(self.repo / RLT_REL), str(cap), "--", *command],
                    cwd=str(self.repo),
                    env=env,
                    stdout=handle,
                    stderr=subprocess.STDOUT,
                    timeout=cap + 120,
                )
            rc = proc.returncode
        except subprocess.TimeoutExpired:
            rc = 124
        return rc, time.monotonic() - started

    def run_product_step(self, fid: str, attempt_dir: Path, workspace: Path):
        profile, cap = self.matrix[fid]
        target = make_target(fid)
        command_text = f"scripts/run_lake_timeout.sh {cap} -- make {target}"
        env = child_env(fid, profile, cap, workspace)
        rc, wall = self.run_bounded(cap, ["make", target], workspace / "make.log", env)
        log_text = (workspace / "make.log").read_text(encoding="utf-8", errors="replace")
        outcome = classify_make_run(rc, log_text)
        # Retention ordering: copy into the immutable attempt dir BEFORE the
        # writer is invoked (freeze §5); the writer's --log points at the copy.
        log_copy = attempt_dir / "bounded.log"
        shutil.copyfile(workspace / "make.log", log_copy)
        log_rel = str(log_copy.relative_to(self.repo))
        return {
            "rc": rc,
            "wall": wall,
            "outcome": outcome,
            "log_copy": log_copy,
            "log_rel": log_rel,
            "command_text": command_text,
            "workspace": workspace,
            "project": workspace / f"{fid}.blaster",
        }

    def invoke_writer(self, fid: str, result: str, runner_exit: int, log_rel: str,
                      wall: float, attempt_number: int, axiom_rel: str | None,
                      axiom_digest: str | None) -> tuple[int, str]:
        command = [
            sys.executable,
            str(self.repo / WRITER_REL),
            fid,
            "--result",
            result,
            "--runner-exit",
            str(runner_exit),
            "--log",
            log_rel,
            "--wall-clock-seconds",
            f"{wall:.3f}",
            "--note",
            f"campaign-2026-09-30 attempt {attempt_number}",
        ]
        if axiom_rel is not None:
            command += [
                "--axiom-log",
                axiom_rel,
                "--declaration-set-digest",
                axiom_digest,
                "--policy-version",
                POLICY_VERSION,
            ]
        try:
            proc = subprocess.run(
                command, cwd=str(self.repo), stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT, timeout=300,
            )
        except subprocess.TimeoutExpired:
            # G4 P3-1: callers treat nonzero as writer failure; 124 reads
            # as the timeout it is.
            return 124, "receipt writer timed out after 300s"
        return proc.returncode, proc.stdout.decode("utf-8", "replace").strip()

    def run_axiom_live_check(self, fid: str, attempt_dir: Path, project: Path) -> tuple:
        """C3 live-check contract per row (controller amendment): derive the
        qualified theorem id from the generated manifest, route
        print_blaster_product_axioms.sh through scripts/run_lake_timeout.sh
        with the row's TSV cap (G4 P2-1; the subprocess timeout below is
        only a safety net), forward its outputs to the writer."""
        theorem_id, reason = extract_theorem_id(project)
        import_module = manifest_lean_module(project)
        if theorem_id is None:
            return None, None, reason
        axiom_out = attempt_dir / "axiom.log"
        cap = self.matrix[fid][1]
        try:
            proc = subprocess.run(
                [
                    "bash",
                    str(self.repo / RLT_REL),
                    str(cap),
                    "--",
                    "bash",
                    str(self.repo / LIVE_CHECK_REL),
                    "--module",
                    import_module,
                    "--workdir",
                    str(project),
                    "--theorem",
                    theorem_id,
                    "--role",
                    "product-final",
                    "--policy",
                    str(self.repo / POLICY_REL),
                    "--out",
                    str(axiom_out.relative_to(self.repo)),
                ],
                cwd=str(self.repo),
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                timeout=cap + 120,
            )
        except subprocess.TimeoutExpired:
            # G4 P2-1: a fired safety net must degrade to an error attempt,
            # never crash the whole campaign run.
            return None, None, (
                f"live-check timed out (theorem {theorem_id}; "
                f"run_lake_timeout.sh cap {cap}s plus the {cap + 120}s "
                f"subprocess safety net); log retained at {axiom_out.name}"
            )
        output = proc.stdout.decode("utf-8", "replace")
        match = re.search(r"declarationSetDigest=([0-9a-f]{64})", output)
        if proc.returncode != 0:
            return None, None, (
                f"live-check contract exited {proc.returncode} "
                f"(theorem {theorem_id}); log retained at {axiom_out.name}"
            )
        if match is None:
            return None, None, (
                f"live-check output has no declarationSetDigest "
                f"(theorem {theorem_id}); log retained at {axiom_out.name}"
            )
        axiom_rel = str(axiom_out.relative_to(self.repo))
        return axiom_rel, match.group(1), theorem_id

    def run_ul_step(self, fid: str, attempt_dir: Path, workspace: Path) -> tuple:
        """The UL rebuild path for refinement rows; both receipts are
        required (plan B5.4). Returns (ok, ul_receipt_rel, note, rc) — the
        rebuild's exit code so the attempt record keeps its fidelity
        (G4 P3-5: a 124 timeout must not be misrecorded as exit 1)."""
        ul_receipt_rel = f"{EVIDENCE_REL}/{fid}-universallift.json"
        ul_receipt = self.repo / ul_receipt_rel
        if ul_receipt.is_file():
            shaped = False
            try:
                existing = json.loads(ul_receipt.read_text(encoding="utf-8"))
                shaped = (
                    existing.get("schemaVersion") == 2
                    and existing.get("evidenceFormat") == "universallift-rebuild-v2"
                )
            except (OSError, ValueError):
                shaped = False
            if shaped:
                # P2-3: a v2 shape alone never earns a skip — the existing
                # receipt must live-validate through the status classifier
                # (wrong revision, rotated deep-pin etc. must force a
                # rebuild, not a ledger close against an open registry).
                fixture, status_error = self.classify_row(fid)
                if (
                    status_error is None
                    and fixture is not None
                    and fixture.get("universalLiftReceipt") == "eligible"
                ):
                    return (
                        True,
                        ul_receipt_rel,
                        f"UL rebuild skipped: existing sealed receipt "
                        f"{ul_receipt_rel} live-validated by the status "
                        f"classifier",
                        0,
                    )
                reason = (
                    status_error
                    if status_error is not None
                    else (
                        "status universalLiftReceipt="
                        f"{fixture.get('universalLiftReceipt')!r}, need eligible"
                        if fixture is not None
                        else "status registry has no fixture entry"
                    )
                )
                self.note(
                    fid,
                    f"UL receipt {ul_receipt_rel} is sealed-v2 shaped but "
                    f"failed live validation ({reason}); rebuilding",
                )
            else:
                self.note(
                    fid,
                    f"UL receipt {ul_receipt_rel} is not sealed-v2 shaped; "
                    f"rebuilding",
                )
        profile, cap = self.matrix[fid]
        bank = BANK_NUM[fid]
        env = child_env(fid, profile, cap, workspace / "ul")
        # The UL rebuild is its own evidence path on the committed deep-pin
        # project: the row's prep-CEK profile env applies ONLY to the
        # generated product path. The runner hard-fails a legacy-list
        # request on the deep-pin project (its PreProcess.lean carries no
        # specialized CEK patch) — Wave-H first-pass finding, bank-04.
        env.pop("BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES", None)
        env.pop("BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY", None)
        env.pop("BLASTER_LAKE_PREP_CEK", None)
        env["UL_REBUILD_WORKDIR"] = str(workspace / "ul")
        command = ["bash", str(self.repo / UL_REBUILD_REL), bank]
        rc, _ = self.run_bounded(cap, command, workspace / "ul-rebuild.log", env)
        ul_log_copy = attempt_dir / "ul-rebuild.log"
        shutil.copyfile(workspace / "ul-rebuild.log", ul_log_copy)
        ul_log_rel = str(ul_log_copy.relative_to(self.repo))
        sealed = False
        if rc == 0 and ul_receipt.is_file():
            try:
                receipt = json.loads(ul_receipt.read_text(encoding="utf-8"))
                sealed = (
                    receipt.get("schemaVersion") == 2
                    and receipt.get("evidenceFormat") == "universallift-rebuild-v2"
                )
            except (OSError, ValueError):
                sealed = False
        if rc != 0 or not sealed:
            return (
                False,
                None,
                f"UL rebuild failed (rc={rc}, sealed={sealed}); "
                f"log retained at {ul_log_rel}; product step skipped",
                rc,
            )
        return (
            True,
            ul_receipt_rel,
            f"UL rebuild rc=0 receipt={ul_receipt_rel} log={ul_log_rel}",
            0,
        )

    # -- row execution --------------------------------------------------------

    def execute_row(self, fid: str) -> None:
        row = self.rows[fid]
        profile, cap = self.matrix[fid]
        attempt_number = self.next_attempt_number(fid)
        attempt_dir = self.repo / CAMPAIGN_ROOT_REL / fid / f"attempt-{attempt_number}"
        attempt_dir.mkdir(parents=True, exist_ok=False)
        row["status"] = "running"
        self.save_ledger()

        # P1-4 / freeze §5 G2 amendment: the generated project and proof
        # workspace are created INSIDE the attempt dir (per-attempt project
        # root), so every sealed absolute path (manifest, artifacts, Lean
        # sources, toolchain, lock, dependency trees, fresh olean) resolves
        # inside the retained attempt tree and live validation survives
        # SCRATCH cleanup. The workspace is referenced evidence, not scratch:
        # the driver never deletes a sealed attempt workspace.
        workspace = attempt_dir / "workspace"
        workspace.mkdir(parents=True, exist_ok=False)

        record = self.attempt_record(
            n=attempt_number,
            startedAt=utcnow(),
            profile=profile,
            capSeconds=cap,
        )
        closed = False
        try:
            ul_note = None
            if ROW_PATH[fid] == "refinement":
                ul_ok, ul_receipt_rel, ul_note, ul_rc = self.run_ul_step(
                    fid, attempt_dir, workspace
                )
                if not ul_ok:
                    record["command"] = (
                        f"scripts/run_lake_timeout.sh {cap} -- "
                        f"scripts/rebuild_blaster_universal_lift.sh {BANK_NUM[fid]}"
                    )
                    # G4 P3-5: keep the rebuild's real exit code; a 124 is
                    # a timeout, everything else nonzero is an error.
                    record["exitCode"] = ul_rc
                    record["outcome"] = "timeout" if ul_rc == 124 else "error"
                    record["logPath"] = str(
                        (attempt_dir / "ul-rebuild.log").relative_to(self.repo)
                    )
                    record["receiptPath"] = None
                    self.note(fid, ul_note)
                    row["attempts"].append(record)
                    row["status"] = "attempted"
                    return
                self.note(fid, ul_note)

            product = self.run_product_step(fid, attempt_dir, workspace)
            record["command"] = product["command_text"]
            record["exitCode"] = product["rc"]
            record["logPath"] = product["log_rel"]
            if product["outcome"] != "Valid":
                # Failure attempt: the official writer archives it without
                # touching any canonical receipt.
                record["outcome"] = product["outcome"]
                rc, output = self.invoke_writer(
                    fid,
                    product["outcome"],
                    product["rc"],
                    product["log_rel"],
                    product["wall"],
                    attempt_number,
                    None,
                    None,
                )
                if rc == 0:
                    record["receiptPath"] = None
                    # G4 P3-6: link the writer's failure archive (B5.1);
                    # unparseable output is non-fatal, the attempt dir is
                    # retained regardless.
                    archived = re.search(r"archived failed attempt (\S+)", output)
                    if archived:
                        self.note(fid, f"failure archive: {archived.group(1)}")
                else:
                    record["receiptPath"] = None
                    self.note(fid, f"receipt writer failed for failure attempt: {output}")
                row["attempts"].append(record)
                row["status"] = "attempted"
                return

            axiom_rel, axiom_digest, reason = self.run_axiom_live_check(
                fid, attempt_dir, product["project"]
            )
            if axiom_rel is None:
                record["outcome"] = "error"
                record["receiptPath"] = None
                self.note(fid, f"axiom live-check gate failed: {reason}")
                row["attempts"].append(record)
                row["status"] = "attempted"
                return

            rc, output = self.invoke_writer(
                fid,
                "Valid",
                0,
                product["log_rel"],
                product["wall"],
                attempt_number,
                axiom_rel,
                axiom_digest,
            )
            receipt_rel = f"{EVIDENCE_REL}/{fid}.json"
            valid_receipt = False
            if rc == 0 and (self.repo / receipt_rel).is_file():
                try:
                    receipt = json.loads(
                        (self.repo / receipt_rel).read_text(encoding="utf-8")
                    )
                    valid_receipt = receipt.get("result") == "Valid"
                except (OSError, ValueError):
                    valid_receipt = False
            if not valid_receipt:
                record["outcome"] = "error"
                record["receiptPath"] = None
                self.note(fid, f"receipt writer failed: {output}")
                row["attempts"].append(record)
                row["status"] = "attempted"
                return

            # P2-2: writer-Valid is necessary, never sufficient (writer-Valid
            # ⊋ status-Valid: targets, closure eligibility, live inputs).
            # Classify through a FRESH status-CLI invocation and require
            # Valid + productClosed before status="closed".
            fixture, status_error = self.classify_row(fid)
            gate_reasons: list[str] = []
            if status_error is not None:
                gate_reasons.append(f"status CLI failed: {status_error}")
            elif fixture is None:
                gate_reasons.append("status registry has no fixture entry")
            else:
                if fixture.get("result") != "Valid":
                    gate_reasons.append(
                        f"status result={fixture.get('result')!r}, need Valid"
                    )
                if not fixture.get("productClosed"):
                    gate_reasons.append(
                        "status does not classify the row product-closed"
                    )
            if gate_reasons:
                if status_error is not None:
                    verdict = "error"
                elif fixture is not None and fixture.get("result") != "Valid":
                    verdict = str(fixture.get("result"))
                else:
                    verdict = "open"
                record["outcome"] = verdict
                record["receiptPath"] = receipt_rel
                row["attempts"].append(record)
                self.note(
                    fid,
                    f"status gate refused closure for attempt {attempt_number} "
                    f"(writer receipt Valid at {receipt_rel}): verdict="
                    f"{verdict}; " + "; ".join(gate_reasons),
                )
                row["status"] = "attempted"
                return

            record["outcome"] = "Valid"
            record["receiptPath"] = receipt_rel
            row["attempts"].append(record)
            row["baseRevision"] = row.get("baseRevision") or git_head(self.repo)
            row["acceptedReceipt"] = receipt_rel
            receipt = json.loads(
                (self.repo / receipt_rel).read_text(encoding="utf-8")
            )
            row["evidenceDigest"] = receipt.get("digest") or receipt.get("logDigest")
            row["axiomLog"] = axiom_rel
            if ROW_PATH[fid] == "refinement":
                self.note(fid, f"refinement row closed with both receipts: {ul_receipt_rel} + {receipt_rel}")
            row["status"] = "closed"
            closed = True
        finally:
            if not closed:
                if row["status"] == "running":
                    row["status"] = "attempted"
            self.save_ledger()
            # P1-4 (freeze §5 G2 amendment): no post-attempt deletion. The
            # workspace lives inside the sealed attempt dir and is referenced
            # evidence; the driver never rmtrees a sealed attempt workspace,
            # and no scratch outside it remains to clean.

    # -- driver ----------------------------------------------------------------

    def run(self) -> int:
        for fid in self.requested:
            row = self.rows[fid]
            if row["status"] == "running":
                # Stale running state: an interrupted earlier run. Never
                # inherited — reopen with a record.
                self.note(fid, "reopening row left running by an interrupted run")
                row["status"] = "open"
                self.save_ledger()
            if row["status"] == "closed":
                if not self.resume:
                    print(
                        f"== {fid}: closed; re-running without --resume "
                        "(closure is never inherited, it is re-earned)"
                    )
                elif self.revalidate_closed_row(fid):
                    print(f"== {fid}: closed; retained evidence revalidated, skipping")
                    self.save_ledger()
                    continue
                else:
                    print(
                        f"== {fid}: closed evidence INVALID, downgraded to open "
                        "(see ledger notes); re-running"
                    )
                    self.save_ledger()
            print(
                f"== {fid}: {ROW_PATH[fid]} row, profile={self.matrix[fid][0]} "
                f"cap={self.matrix[fid][1]}s"
            )
            self.execute_row(fid)
            row = self.rows[fid]
            print(
                f"== {fid}: status={row['status']} "
                f"attempts={len(row['attempts'])} "
                f"receipt={row.get('acceptedReceipt')}"
            )
        closed_count = sum(
            1 for fid in self.requested if self.rows[fid]["status"] == "closed"
        )
        print(f"campaign rows closed: {closed_count}/{len(self.requested)}")
        return 0 if closed_count == len(self.requested) else 1


def main(argv: list) -> int:
    parser = argparse.ArgumentParser(
        description="Blaster completion-campaign driver (WO-F).",
    )
    parser.add_argument(
        "--rows",
        default=None,
        help="comma-separated subset of the 24 campaign labels",
    )
    parser.add_argument(
        "--resume",
        action="store_true",
        help="revalidate retained evidence for closed rows, then skip them; "
        "interrupted or invalidated rows are reopened, never inherited",
    )
    args = parser.parse_args(argv)

    # Refuse a blanket timeout override (interfaces-freeze §6): the per-row
    # authority is the committed TSV, never the caller's environment.
    blanket = [
        var
        for var in ("BLASTER_LAKE_TIMEOUT_SECONDS", "CABOL_LAKE_TIMEOUT_SECONDS")
        if var in os.environ
    ]
    if blanket:
        print(
            "REFUSED: blanket lake-timeout override in the environment: "
            + ", ".join(blanket)
            + f"; per-row caps come from {TSV_REL} — unset the variable(s) and rerun",
            file=sys.stderr,
        )
        return 2

    # G4 P2-2: the C3 live-check hard-requires the pinned nix proof tools.
    # Fail closed here, before any execution, instead of burning hours of
    # proofs and then failing every row at the live-check gate.
    tools_error = proof_tools_error(os.environ)
    if tools_error is not None:
        print(f"REFUSED: {tools_error}", file=sys.stderr)
        return 2

    try:
        requested = parse_rows_request(args.rows)
        driver = CampaignDriver(REPO, requested, args.resume)
    except UsageError as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        return 2
    try:
        return driver.run()
    except UsageError as exc:
        # Mid-campaign validation failure (resume-revalidation status-CLI
        # refusal): same exit contract, not a traceback (G4 P3-8b).
        print(f"FAIL: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
