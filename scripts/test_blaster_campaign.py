#!/usr/bin/env python3
"""Hermetic unit suite for the Wave-F campaign driver (WO-F).

Blaster completion campaign 2026-09-30. No Lake, no nix, no dune, no real
proof execution: every heavy command the driver could launch is a fake.
Per the B-CAP pattern, `make` is shimmed via PATH; the evidence CLIs
(`write_blaster_evidence_receipt.py`, `blaster_status.py`) and the shell
contracts (`run_lake_timeout.sh`, `print_blaster_product_axioms.sh`,
`rebuild_blaster_universal_lift.sh`) are fakes planted in a scratch repo
that the driver sees through CABOL_BLASTER_REPO_ROOT (the same repo-root
override `write_blaster_evidence_receipt.py` honors). The real repo is
never written.

Covered (WO-F required behavior 7):
  - row-set validation negatives (unknown / duplicate / missing rows),
  - cap pinning (ctf-07 / bank-13 at 3600) + cap-drift negatives,
  - blanket timeout override refusal (no BLASTER/CABOL lake-timeout env
    may precede the committed TSV authority),
  - the required regression: successful receipt -> failed retry ->
    previous receipt and every referenced artifact byte-unchanged,
  - resume after interruption (kill mid-row; resume skips closed rows,
    reopens interrupted/invalid ones),
  - ledger append-only across retries (frozen section-5 row shape),
  - retention ordering (the writer's --log argument points inside the
    attempt dir and the copy predates the writer call),
  - C3 live-check contract invocation per row (controller amendment):
    theorem id derived from the generated manifest, outputs passed to
    the writer, both shimmed,
  - refinement rows require BOTH the UL rebuild receipt and the product
    receipt (plan B5.4),
  - every heavy command routed through scripts/run_lake_timeout.sh with
    the per-row TSV cap — make target, UL rebuild, and the C3 live-check
    alike (G4 P2-1; asserted via the shim + grep-level negatives),
  - the fail-closed BLASTER_NIX_PROOF_TOOLS prerequisite (G4 P2-2):
    unset/empty/invalid-dir/non-executable-lake/LAKE-mismatch exits 2
    before any execution, and the fake live-check shim enforces the same
    pinned-tool law as the real print_blaster_product_axioms.sh,
  - G2 corrective guards (WO-G2FIX-B): the generated project / proof
    workspace is created INSIDE the attempt dir and survives the row
    (freeze §5 amendment, P1-4); a writer-Valid receipt is re-classified
    through the fresh status CLI and closure requires Valid + productClosed
    (P2-2); a v2-shaped UL receipt is skipped only after the status
    classifier live-validates it (P2-3).

The fake status CLI mirrors the real blaster_status.py result/UL-
eligibility derivation law: refinement `productClosed` additionally
requires a sealed-eligible UL receipt, and `forceProductClosed` models a
Valid-but-open verdict (P3-3). The real classifier's remaining legs —
vacuity, the pure-ACCEPT block, the universal-lift source check — are
untestable seams here; the driver delegates them to the real CLI.
"""

from __future__ import annotations

import hashlib
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent
DRIVER = SCRIPTS / "blaster_campaign.py"
REAL_REPO = SCRIPTS.parent
REAL_TSV = REAL_REPO / "test" / "blaster_prep_cek" / "ctf-matrix.tsv"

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
BANK_NUM = {
    "bank-01-deposit": "01",
    "bank-04-lifecycle": "04",
    "bank-05-misconfiguration": "05",
    "bank-07-no-mint-no-problem": "07",
    "bank-08-self-collision": "08",
    "bank-09-twin-bank": "09",
    "bank-10-transfer": "10",
}
POLICY_VERSION = "cabol.blaster.axiom-policy/v2"
AXIOM_DIGEST = "a" * 64

LEDGER_REL = Path("lode/blaster/ledger.json")
CAMPAIGN_ROOT_REL = Path("test/blaster_evidence/campaign-v03")


def sha256_file(path: Path) -> str:
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def make_target(fid: str) -> str:
    return "test-blaster-" + "-".join(fid.split("-")[:2]) + "-nix"


def theorem_name(fid: str) -> str:
    return fid.replace("-", "_") + "_final"


def theorem_id(fid: str) -> str:
    # Top-level declarations (no namespace block): the qualified id is the
    # bare leanName (freeze §4 amendment, Wave-H smoke finding).
    return theorem_name(fid)


class ScratchRepo:
    """A disposable fake repo with shims at every path the driver invokes."""

    def __init__(self, root: Path):
        self.root = root
        self.repo = root / "repo"
        self.records = root / "records"
        self.shim = root / "shim"
        self.proof_tools = root / "proof-tools"
        for d in (self.repo, self.records, self.shim):
            d.mkdir(parents=True, exist_ok=True)
        self._write_tsv()
        self._seed_ledger()
        self._write_policy()
        self._write_shim_make()
        self._write_fake_rlt()
        self._write_stub_proof_tools()
        self._write_fake_axioms()
        self._write_fake_writer()
        self._write_fake_status()
        self._write_fake_ul()

    # -- static skeleton -------------------------------------------------

    def _write_tsv(self, tamper=None) -> None:
        text = REAL_TSV.read_text(encoding="utf-8")
        if tamper == "cap":
            text = text.replace(
                "ctf-07-multisig-treasury-v2\tlegacy-list\t3600",
                "ctf-07-multisig-treasury-v2\tlegacy-list\t1800",
            )
        elif tamper == "unknown":
            text += "bank-99-ghost\tplain\t1200\n"
        elif tamper == "missing":
            text = "".join(
                line
                for line in text.splitlines(keepends=True)
                if not line.startswith("ctf-01-sell-nft\t")
            )
        elif tamper == "dup":
            text += next(
                line
                for line in text.splitlines(keepends=True)
                if line.startswith("ctf-04-tipjar\t")
            )
        elif tamper == "nonint":
            text = text.replace(
                "ctf-04-tipjar\tplain\t3600", "ctf-04-tipjar\tplain\tsoon"
            )
        (self.repo / "test/blaster_prep_cek").mkdir(parents=True, exist_ok=True)
        (self.repo / "test/blaster_prep_cek/ctf-matrix.tsv").write_text(
            text, encoding="utf-8"
        )

    def retamper_tsv(self, tamper: str) -> None:
        self._write_tsv(tamper=tamper)

    def _write_policy(self) -> None:
        # The driver cross-checks the policy version (freeze §4); give the
        # scratch repo the committed policy file.
        policy_dir = self.repo / "scripts"
        policy_dir.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(
            REAL_REPO / "scripts/blaster_axiom_policy.json",
            policy_dir / "blaster_axiom_policy.json",
        )

    def _seed_ledger(self, rows=None) -> None:
        if rows is None:
            rows = [
                {
                    "row": fid,
                    "path": "direct" if fid in DIRECT_ROWS else "refinement",
                    "status": "open",
                    "attempts": [],
                }
                for fid in ALL_ROWS
            ]
        data = {
            "campaign": "campaign-v03",
            "proofRevision": None,
            "gates": {"G4-driver": {"status": "pending"}},
            "tasks": {"F": {"status": "pending"}},
            "rows": rows,
        }
        path = self.repo / LEDGER_REL
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")

    def rewrite_ledger(self, rows) -> None:
        self._seed_ledger(rows=rows)

    # -- fakes ------------------------------------------------------------

    def _write_shim_make(self) -> None:
        shim = self.shim / "make"
        shim.write_text(
            """#!/usr/bin/env bash
# Fake make: records env, optionally fails/sleeps, writes a generated
# project manifest for the theorem-id extraction, prints the success marker.
set -euo pipefail
record=${FAKE_DIR:?}/make.tsv
target=
for arg in "$@"; do
  case "$arg" in test-blaster-*) target=$arg ;; esac
done
[ -n "$target" ] || { echo "fake make: no target in $*" >&2; exit 90; }
printf '%s\\t%s\\t%s\\t%s\\t%s\\t%s\\n' "$target" \\
  "${BLASTER_LAKE_TIMEOUT_SECONDS-unset}" \\
  "${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES-unset}" \\
  "${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY-unset}" \\
  "${BLASTER_CTF_WORKDIR-unset}" \\
  "${BLASTER_CTF_CASES-unset}" >> "$record"
case ",${FAKE_MAKE_FAIL_TARGETS:-}," in
  *",${target},"*)
    echo "error: Lean exited with nonzero status code" >&2
    exit 1
    ;;
esac
case ",${FAKE_MAKE_SLEEP_TARGETS:-}," in
  *",${target},"*) sleep "${FAKE_MAKE_SLEEP_SECONDS:-30}" ;;
esac
label=${BLASTER_CTF_CASES:?}
project="${BLASTER_CTF_WORKDIR:?}/${label}.blaster"
mkdir -p "$project/CabolBlaster"
name=$(printf '%s' "$label" | tr '-' '_')_final
case "${FAKE_MAKE_MANIFEST_MODE:-ok}" in
  ok)
    cat > "$project/manifest.json" <<JSON
{"sourceTheorems": [{"theorem": "x", "leanName": "$name", "leanTheorem": {"module": "CabolBlaster.Theorems", "name": "$name"}}]}
JSON
    ;;
  none)
    printf '{"sourceTheorems": []}\\n' > "$project/manifest.json"
    ;;
  two)
    cat > "$project/manifest.json" <<JSON
{"sourceTheorems": [{"leanTheorem": {"module": "CabolBlaster.Theorems", "name": "a"}}, {"leanTheorem": {"module": "CabolBlaster.Theorems", "name": "b"}}]}
JSON
    ;;
esac
echo "strict Cardano CTF Blaster Lake targets complete"
""",
            encoding="utf-8",
        )
        shim.chmod(0o755)

    def _write_fake_rlt(self) -> None:
        path = self.repo / "scripts/run_lake_timeout.sh"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(
            """#!/usr/bin/env bash
# Fake run_lake_timeout.sh: records the cap and command, then execs.
set -euo pipefail
cap=${1:?cap required}
shift
[ "${1:-}" = "--" ] && shift
printf '%s\\t%s\\n' "$cap" "$*" >> "${FAKE_DIR:?}/rlt.tsv"
[ -n "${FAKE_RLT_RECORD_ONLY:-}" ] && exit 0
exec "$@"
""",
            encoding="utf-8",
        )
        path.chmod(0o755)

    def _write_stub_proof_tools(self) -> None:
        # G4 P2-2: production (and the fake live-check alike) requires
        # BLASTER_NIX_PROOF_TOOLS naming a directory with an executable
        # bin/lake. The tests point the driver at this stub the way an
        # operator points it at the `nix build .#blaster-proof-tools`
        # output.
        lake = self.proof_tools / "bin" / "lake"
        lake.parent.mkdir(parents=True, exist_ok=True)
        lake.write_text("#!/usr/bin/env sh\nexit 0\n", encoding="utf-8")
        lake.chmod(0o755)

    def _write_fake_axioms(self) -> None:
        path = self.repo / "scripts/print_blaster_product_axioms.sh"
        path.write_text(
            """#!/usr/bin/env bash
# Fake C3 live-check: records args, writes a complete #print axioms log,
# prints the declarationSetDigest line the driver parses.
# Pinned-tool law mirrors the real script (G4 P2-2): the live-check
# hard-requires BLASTER_NIX_PROOF_TOOLS with an executable bin/lake, and
# LAKE — when set — must equal the pinned lake.
set -euo pipefail
workdir= module= theorem= role= policy= out=
while [ $# -gt 0 ]; do
  case "$1" in
    --workdir) workdir=$2; shift 2 ;;
    --module) module=$2; shift 2 ;;
    --theorem) theorem=$2; shift 2 ;;
    --role) role=$2; shift 2 ;;
    --policy) policy=$2; shift 2 ;;
    --out) out=$2; shift 2 ;;
    *) echo "fake axioms: unknown arg $1" >&2; exit 2 ;;
  esac
done
: "${BLASTER_NIX_PROOF_TOOLS:?BLASTER_NIX_PROOF_TOOLS is required for the live axiom check}"
[ -x "${BLASTER_NIX_PROOF_TOOLS}/bin/lake" ] || {
  echo "fake axioms: pinned lake is not executable: ${BLASTER_NIX_PROOF_TOOLS}/bin/lake" >&2
  exit 1
}
lake="${LAKE:-${BLASTER_NIX_PROOF_TOOLS}/bin/lake}"
[ "$lake" = "${BLASTER_NIX_PROOF_TOOLS}/bin/lake" ] || {
  echo "fake axioms: LAKE must be ${BLASTER_NIX_PROOF_TOOLS}/bin/lake (got $lake)" >&2
  exit 1
}
: "${module:?fake axioms: --module is required (production law)}" >&2
printf '%s\\t%s\\t%s\\t%s\\t%s\\t%s\\n' "$workdir" "$module" "$theorem" "$role" "$policy" "$out" \\
  >> "${FAKE_DIR:?}/axioms.tsv"
if [ -n "${FAKE_AXIOM_RC:-}" ]; then
  echo "fake axioms: induced failure" >&2
  exit "${FAKE_AXIOM_RC}"
fi
mkdir -p "$(dirname "$out")"
{
  echo "info: '$theorem' depends on axioms: [propext, Classical.choice, Quot.sound]"
  echo "ok: live-check role=$role theorem=$theorem policy=cabol.blaster.axiom-policy/v2"
} > "$out"
echo "ok: live-check role=$role theorem=$theorem"
echo "policyVersion=cabol.blaster.axiom-policy/v2"
echo "declarationSetDigest=${FAKE_AXIOM_DIGEST:-aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa}"
""",
            encoding="utf-8",
        )
        path.chmod(0o755)

    def _write_fake_writer(self) -> None:
        path = self.repo / "scripts/write_blaster_evidence_receipt.py"
        path.write_text(
            '''#!/usr/bin/env python3
"""Fake receipt writer: records argv; mirrors real writer placement
semantics (Valid -> canonical test/blaster_evidence/<fid>.json, failure ->
content-addressed attempts/<fid>/<sha>.json, canonical untouched)."""
import hashlib
import json
import os
import sys
from datetime import datetime, timezone
from pathlib import Path

args = sys.argv[1:]
fid = args[0]
opts = {}
i = 1
while i < len(args):
    key = args[i]
    assert key.startswith("--"), key
    if i + 1 < len(args) and not args[i + 1].startswith("--"):
        opts[key] = args[i + 1]
        i += 2
    else:
        opts[key] = True
        i += 1

rec = {"argv": args, "logSha256": None}
log = opts.get("--log")
if isinstance(log, str) and Path(log).is_file():
    rec["logSha256"] = hashlib.sha256(Path(log).read_bytes()).hexdigest()
with open(os.environ["FAKE_DIR"] + "/writer.jsonl", "a", encoding="utf-8") as fh:
    fh.write(json.dumps(rec) + "\\n")

if os.environ.get("FAKE_WRITER_RC"):
    print("fake writer: induced failure", file=sys.stderr)
    sys.exit(int(os.environ["FAKE_WRITER_RC"]))

if opts["--result"] == "Valid":
    # P3-4: mirror the real writer's derive precedence — no Valid receipt
    # from a log without the proof completion marker.
    log_text = ""
    if isinstance(log, str) and Path(log).is_file():
        log_text = Path(log).read_text(encoding="utf-8", errors="replace")
    if "strict Cardano CTF Blaster Lake targets complete" not in log_text:
        print("fake writer: refusing Valid -- log has no completion marker", file=sys.stderr)
        sys.exit(1)

now = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
common = {
    "id": fid,
    "result": opts["--result"],
    "runnerExit": int(opts["--runner-exit"]),
    "logPath": opts["--log"],
    "logDigest": rec["logSha256"],
    "digest": rec["logSha256"],
    "recordedAt": now,
    "formalMethodsOnly": True,
}
if opts["--result"] == "Valid":
    payload = {
        "schemaVersion": 3,
        "evidenceFormat": "proof-run-v3",
        **common,
        "theoremRole": "product-final",
        "axiomCheck": {
            "policyVersion": opts["--policy-version"],
            "logPath": opts["--axiom-log"],
            "declarationSetDigest": opts["--declaration-set-digest"],
            "outcome": "pass",
        },
    }
    out = Path("test/blaster_evidence") / f"{fid}.json"
else:
    payload = {"schemaVersion": 1, "evidenceFormat": "proof-attempt-v1", **common}
    data = (json.dumps(payload, indent=2, sort_keys=True) + "\\n").encode()
    digest = hashlib.sha256(data).hexdigest()
    out = Path("test/blaster_evidence/attempts") / fid / f"{digest}.json"
out.parent.mkdir(parents=True, exist_ok=True)
if not out.exists():
    out.write_bytes(data if opts["--result"] != "Valid" else (json.dumps(payload, indent=2, sort_keys=True) + "\\n").encode())
if opts["--result"] == "Valid":
    print(f"ok: fake writer wrote {out} result=Valid")
else:
    # Same phrasing the real writer prints (G4 P3-6), so the driver's
    # failure-archive note extraction is exercised.
    print(f"ok: archived failed attempt {out}")
''',
            encoding="utf-8",
        )
        path.chmod(0o755)

    def _write_fake_status(self) -> None:
        path = self.repo / "scripts/blaster_status.py"
        template = '''#!/usr/bin/env python3
"""Fake status CLI: --print derives per-fixture classifications from the
receipt files, with optional overrides from $FAKE_DIR/status-control.json."""
import hashlib
import json
import os
import sys
from pathlib import Path

ALL = %(direct)s + %(refinement)s

control = {}
ctrl = Path(os.environ["FAKE_DIR"]) / "status-control.json"
if ctrl.is_file():
    control = json.loads(ctrl.read_text(encoding="utf-8"))

fixtures = []
for fid in ALL:
    receipt_path = Path("test/blaster_evidence") / f"{fid}.json"
    result, digest = "not-run", None
    if receipt_path.is_file():
        receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
        if receipt.get("result") == "Valid":
            result, digest = "Valid", receipt.get("digest")
    ul_path = Path("test/blaster_evidence") / f"{fid}-universallift.json"
    ul = "none"
    if ul_path.is_file():
        ul_receipt = json.loads(ul_path.read_text(encoding="utf-8"))
        if (
            ul_receipt.get("schemaVersion") == 2
            and ul_receipt.get("evidenceFormat") == "universallift-rebuild-v2"
        ):
            ul = "eligible"
        else:
            ul = "legacy-unsealed"
    # Mirror the real classifier's derive law (blaster_status.py:
    # "productClosed is DERIVED, never hand-set"): the control patch
    # models what the classifier SEES (result / universalLiftReceipt), and
    # productClosed is derived from those patched inputs — a refinement
    # row additionally requires a sealed-eligible UL receipt.
    row = {
        "id": fid,
        "productPath": "refinement" if fid in %(refinement)s else "direct",
        "result": result,
        "evidenceDigest": digest,
        "universalLiftReceipt": ul,
    }
    if fid in control:
        row.update(control[fid])
    if row["productPath"] == "refinement":
        row["productClosed"] = (
            row["result"] == "Valid" and row["universalLiftReceipt"] == "eligible"
        )
    else:
        row["productClosed"] = row["result"] == "Valid"
    if row.get("forceProductClosed") is False:
        # P3-3 seam: models the real classifier's remaining legs (vacuous,
        # pure-ACCEPT, source-lift) that this fake does not derive — a
        # Valid receipt whose row the classifier still refuses to call
        # product-closed.
        row["productClosed"] = False
    fixtures.append(row)

print(json.dumps({"fixtures": fixtures}, indent=2))
'''
        path.write_text(
            template
            % {
                "direct": json.dumps(DIRECT_ROWS),
                "refinement": json.dumps(REFINEMENT_ROWS),
            },
            encoding="utf-8",
        )
        path.chmod(0o755)

    def _write_fake_ul(self) -> None:
        path = self.repo / "scripts/rebuild_blaster_universal_lift.sh"
        path.write_text(
            """#!/usr/bin/env bash
# Fake UL rebuild: records the bank number, materializes a workspace file
# under UL_REBUILD_WORKDIR (the real rebuild honors the same variable), and
# writes a sealed v2 UL receipt unless FAKE_UL_FAIL is set.
set -euo pipefail
num=${1:?bank number required}
echo "$num" >> "${FAKE_DIR:?}/ul-banks.txt"
: "${UL_REBUILD_WORKDIR:?UL_REBUILD_WORKDIR required}"
mkdir -p "$UL_REBUILD_WORKDIR"
printf 'deep-pin workspace marker\\n' > "$UL_REBUILD_WORKDIR/deep-pin-workspace.marker"
if [ -n "${FAKE_UL_FAIL:-}" ]; then
  echo "fake UL rebuild: induced failure" >&2
  exit 1
fi
case "$num" in
  01) fid=bank-01-deposit ;;
  04) fid=bank-04-lifecycle ;;
  05) fid=bank-05-misconfiguration ;;
  07) fid=bank-07-no-mint-no-problem ;;
  08) fid=bank-08-self-collision ;;
  09) fid=bank-09-twin-bank ;;
  10) fid=bank-10-transfer ;;
  *) echo "fake UL rebuild: unknown bank $num" >&2; exit 2 ;;
esac
out="test/blaster_evidence/${fid}-universallift.json"
mkdir -p "$(dirname "$out")"
python3 - "$out" <<'PY'
import json, sys
from datetime import datetime, timezone
out = sys.argv[1]
receipt = {
    "schemaVersion": 2,
    "evidenceFormat": "universallift-rebuild-v2",
    "theoremRole": "universal-lift",
    "id": out.split("/")[-1].replace("-universallift.json", ""),
    "recordedAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "formalMethodsOnly": True,
}
with open(out, "w", encoding="utf-8") as fh:
    json.dump(receipt, fh, indent=2, sort_keys=True)
    fh.write("\\n")
PY
echo "fake UL rebuild: wrote $out"
""",
            encoding="utf-8",
        )
        path.chmod(0o755)

    # -- inspection helpers ------------------------------------------------

    def ledger(self) -> dict:
        return json.loads((self.repo / LEDGER_REL).read_text(encoding="utf-8"))

    def row(self, fid: str) -> dict:
        for row in self.ledger()["rows"]:
            if row["row"] == fid:
                return row
        raise AssertionError(f"row {fid} missing from ledger")

    def record_lines(self, name: str) -> list[str]:
        path = self.records / name
        if not path.exists():
            return []
        return [
            line
            for line in path.read_text(encoding="utf-8").splitlines()
            if line
        ]

    def writer_records(self) -> list[dict]:
        path = self.records / "writer.jsonl"
        if not path.exists():
            return []
        return [
            json.loads(line)
            for line in path.read_text(encoding="utf-8").splitlines()
            if line
        ]

    def set_status_control(self, fid: str, patch: dict) -> None:
        path = self.records / "status-control.json"
        control = {}
        if path.exists():
            control = json.loads(path.read_text(encoding="utf-8"))
        control[fid] = patch
        path.write_text(json.dumps(control), encoding="utf-8")

    def clear_status_control(self, fid: str) -> None:
        path = self.records / "status-control.json"
        if not path.exists():
            return
        control = json.loads(path.read_text(encoding="utf-8"))
        control.pop(fid, None)
        path.write_text(json.dumps(control), encoding="utf-8")


class CampaignTests(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.mkdtemp(prefix="blaster-campaign-test.")
        self.addCleanup(self._cleanup)
        self.scratch = ScratchRepo(Path(self._tmp))

    def _cleanup(self) -> None:
        import shutil

        shutil.rmtree(self._tmp, ignore_errors=True)

    # -- driver invocation -------------------------------------------------

    def run_driver(self, *args: str, env_extra=None, timeout=120):
        env = dict(os.environ)
        env.pop("BLASTER_LAKE_TIMEOUT_SECONDS", None)
        env.pop("CABOL_LAKE_TIMEOUT_SECONDS", None)
        env["CABOL_BLASTER_REPO_ROOT"] = str(self.scratch.repo)
        env["FAKE_DIR"] = str(self.scratch.records)
        env["PATH"] = f"{self.scratch.shim}:{env['PATH']}"
        # G4 P2-2: satisfy the live-check prerequisite the way an operator
        # would (a None value in env_extra removes the variable entirely,
        # for the fail-closed negatives).
        env["BLASTER_NIX_PROOF_TOOLS"] = str(self.scratch.proof_tools)
        if env_extra:
            for key, value in env_extra.items():
                if value is None:
                    env.pop(key, None)
                else:
                    env[key] = value
        return subprocess.run(
            [sys.executable, str(DRIVER), *args],
            env=env,
            cwd=str(self.scratch.repo),
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            timeout=timeout,
        )

    def assert_exit(self, proc, code: int, ctx: str = "") -> None:
        self.assertEqual(
            proc.returncode,
            code,
            f"{ctx}: exit {proc.returncode} (want {code})\n"
            f"stdout:\n{proc.stdout}\nstderr:\n{proc.stderr}",
        )

    def test_tracked_ledger_and_status_share_campaign(self):
        # A live ledger advances with each proof run. Check its identity,
        # shape and transport paths independently of individual outcomes.
        import blaster_campaign
        import blaster_status
        self.assertEqual(LEDGER_REL, blaster_status.CAMPAIGN_LEDGER_RELPATH)
        self.assertEqual(LEDGER_REL, blaster_campaign.LEDGER_REL)
        self.assertEqual(CAMPAIGN_ROOT_REL, blaster_campaign.CAMPAIGN_ROOT_REL)
        ledger = json.loads((REAL_REPO / LEDGER_REL).read_text(encoding="utf-8"))
        blaster_campaign.validate_ledger_rows(ledger)
        self.assertEqual([r["row"] for r in ledger["rows"]], ALL_ROWS)
        self.assertEqual(ledger["proofRevision"],
                         blaster_status.campaign_proof_revision(REAL_REPO))

    # -- 1. row-set validation negatives -----------------------------------

    def test_row_set_validation_negatives(self):
        cases = {
            "unknown": (["--rows", "bank-07-no-mint-no-problem,ctf-99-bogus"], "ctf-99-bogus"),
            "duplicate": (["--rows", "ctf-04-tipjar,ctf-04-tipjar"], "ctf-04-tipjar"),
            "empty": (["--rows", ""], ""),
        }
        for name, (args, needle) in cases.items():
            with self.subTest(case=name):
                proc = self.run_driver(*args)
                self.assert_exit(proc, 2, name)
                if needle:
                    self.assertIn(needle, proc.stderr, name)
                self.assertEqual(self.scratch.record_lines("rlt.tsv"), [], name)
                self.assertEqual(self.scratch.record_lines("make.tsv"), [], name)

    def test_ledger_row_set_drift_fails_closed(self):
        good = self.scratch.ledger()["rows"]
        cases = {}
        rows = [dict(r) for r in good if r["row"] != "ctf-02-vesting"]
        cases["missing"] = (rows, "ctf-02-vesting")
        rows = [dict(r) for r in good]
        rows.append(dict(rows[0]))
        cases["duplicate"] = (rows, rows[0]["row"])
        rows = [dict(r) for r in good]
        rows.append(
            {"row": "bank-99-ghost", "path": "direct", "status": "open", "attempts": []}
        )
        cases["unknown"] = (rows, "bank-99-ghost")
        rows = [dict(r) for r in good]
        for r in rows:
            if r["row"] == "bank-01-deposit":
                r["path"] = "direct"
        cases["wrong-path"] = (rows, "bank-01-deposit")
        for name, (rows, needle) in cases.items():
            with self.subTest(case=name):
                self.scratch.rewrite_ledger(rows)
                proc = self.run_driver("--rows", "ctf-04-tipjar")
                self.assert_exit(proc, 2, name)
                self.assertIn(needle, proc.stderr, name)
                self.assertEqual(self.scratch.record_lines("rlt.tsv"), [], name)

    def test_full_campaign_requires_exact_frozen_split(self):
        # The full-set request (no --rows) must validate the ledger against
        # the frozen 24 = 17 direct + 7 refinement model before executing.
        rows = self.scratch.ledger()["rows"]
        rows = [r for r in rows if r["row"] != "ctf-03-multisig-treasury"]
        self.scratch.rewrite_ledger(rows)
        proc = self.run_driver("--rows", "ctf-04-tipjar")
        self.assert_exit(proc, 2, "ledger drift must fail even for a subset run")
        self.assertIn("ctf-03-multisig-treasury", proc.stderr)

    # -- 2. cap pinning + drift --------------------------------------------

    def test_cap_pinning_ctf07_bank13_and_plain(self):
        for fid, cap, profile, legacy in (
            ("ctf-07-multisig-treasury-v2", "3600", "legacy-list", "1"),
            ("bank-13-almost-there", "3600", "plain", "unset"),
            ("ctf-04-tipjar", "3600", "plain", "unset"),
        ):
            with self.subTest(row=fid):
                proc = self.run_driver("--rows", fid)
                self.assert_exit(proc, 0, fid)
                rlt = self.scratch.record_lines("rlt.tsv")
                # Both heavy steps bounded: the make target AND the C3
                # live-check each under its own run_lake_timeout.sh call
                # carrying the row's TSV cap (G4 P2-1).
                self.assertEqual(len(rlt), 2, fid)
                self.assertEqual(rlt[0].split("\t")[0], cap, fid)
                self.assertIn(make_target(fid), rlt[0], fid)
                self.assertIn("print_blaster_product_axioms.sh", rlt[1], fid)
                self.assertEqual(rlt[1].split("\t")[0], cap, fid)
                make = self.scratch.record_lines("make.tsv")
                self.assertEqual(len(make), 1, fid)
                cols = make[0].split("\t")
                self.assertEqual(cols[1], cap, fid)  # per-row TSV cap exported
                self.assertEqual(cols[2], legacy, fid)  # profile env exact
                self.assertEqual(cols[3], "unset", fid)
                (self.scratch.records / "rlt.tsv").unlink()
                (self.scratch.records / "make.tsv").unlink()

    def test_tsv_drift_fails_closed_naming_rows(self):
        for tamper, needle in (
            ("cap", "ctf-07-multisig-treasury-v2"),
            ("unknown", "bank-99-ghost"),
            ("missing", "ctf-01-sell-nft"),
            ("dup", "duplicate row ctf-04-tipjar"),
            ("nonint", "non-integer cap"),
        ):
            with self.subTest(tamper=tamper):
                fresh = ScratchRepo(Path(self._tmp) / f"tsv-{tamper}")
                fresh.retamper_tsv(tamper)
                scratch, self.scratch = self.scratch, fresh
                try:
                    proc = self.run_driver("--rows", "ctf-04-tipjar")
                    self.assert_exit(proc, 2, tamper)
                    self.assertIn(needle, proc.stderr, tamper)
                    self.assertEqual(
                        self.scratch.record_lines("rlt.tsv"),
                        [],
                        "no execution after drift",
                    )
                finally:
                    self.scratch = scratch

    def test_no_blanket_timeout_default_in_driver_source(self):
        source = DRIVER.read_text(encoding="utf-8")
        self.assertIsNone(
            re.search(r"BLASTER_LAKE_TIMEOUT_SECONDS[:-]-?[0-9]", source),
            "driver carries a blanket BLASTER_LAKE_TIMEOUT_SECONDS default",
        )
        self.assertIsNone(
            re.search(r'BLASTER_LAKE_TIMEOUT_SECONDS=["\']?[0-9]', source),
            "driver hard-codes a BLASTER_LAKE_TIMEOUT_SECONDS literal",
        )

    # -- 3. blanket override refusal ----------------------------------------

    def test_blanket_timeout_override_refused(self):
        for var in ("BLASTER_LAKE_TIMEOUT_SECONDS", "CABOL_LAKE_TIMEOUT_SECONDS"):
            with self.subTest(var=var):
                proc = self.run_driver(
                    "--rows", "ctf-04-tipjar", env_extra={var: "999"}
                )
                self.assert_exit(proc, 2, var)
                self.assertIn(var, proc.stderr)
                self.assertIn("ctf-matrix.tsv", proc.stderr)
                self.assertEqual(self.scratch.record_lines("rlt.tsv"), [], var)
                self.assertEqual(self.scratch.record_lines("make.tsv"), [], var)

    # -- 3b. fail-closed proof-tools prerequisite (G4 P2-2) ------------------

    def test_missing_proof_tools_fails_closed(self):
        # G4 P2-2: the C3 live-check hard-requires the pinned nix proof
        # tools (print_blaster_product_axioms.sh exits 1 without them — but
        # only AFTER the expensive proof steps ran). The driver must refuse
        # BEFORE any execution, so a clean shell fails in seconds naming
        # the variable and the build hint, instead of burning hours of
        # proofs and then failing every row at the live-check gate.
        notexec = Path(self._tmp) / "tools-not-executable"
        (notexec / "bin").mkdir(parents=True, exist_ok=True)
        (notexec / "bin" / "lake").write_text(
            "#!/usr/bin/env sh\nexit 0\n", encoding="utf-8"
        )  # no chmod: bin/lake exists but is not executable
        cases = {
            "unset": {"BLASTER_NIX_PROOF_TOOLS": None},
            "empty": {"BLASTER_NIX_PROOF_TOOLS": ""},
            "missing-dir": {
                "BLASTER_NIX_PROOF_TOOLS": str(Path(self._tmp) / "no-such-tools")
            },
            "lake-not-executable": {"BLASTER_NIX_PROOF_TOOLS": str(notexec)},
            "lake-mismatch": {
                "LAKE": str(Path(self._tmp) / "elsewhere" / "lake")
            },
        }
        for name, env_extra in cases.items():
            with self.subTest(case=name):
                fresh = ScratchRepo(Path(self._tmp) / f"tools-{name}")
                scratch, self.scratch = self.scratch, fresh
                try:
                    proc = self.run_driver(
                        "--rows", "ctf-04-tipjar", env_extra=env_extra
                    )
                    self.assert_exit(proc, 2, name)
                    self.assertIn("BLASTER_NIX_PROOF_TOOLS", proc.stderr, name)
                    self.assertIn(
                        "nix build .#blaster-proof-tools --no-link --print-out-paths",
                        proc.stderr,
                        name,
                    )
                    # The refusal happened before any execution.
                    self.assertEqual(self.scratch.record_lines("rlt.tsv"), [], name)
                    self.assertEqual(self.scratch.record_lines("make.tsv"), [], name)
                    self.assertEqual(self.scratch.record_lines("axioms.tsv"), [], name)
                    row = self.scratch.row("ctf-04-tipjar")
                    self.assertEqual(row["status"], "open", name)
                    self.assertEqual(row["attempts"], [], name)
                finally:
                    self.scratch = scratch

    # -- 4. direct row success: ledger shape, live-check, retention ----------

    def test_direct_row_success_closes_row(self):
        fid = "ctf-01-sell-nft"
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        row = self.scratch.row(fid)
        self.assertEqual(row["status"], "closed", proc.stdout)
        self.assertEqual(len(row["attempts"]), 1)
        attempt = row["attempts"][0]
        for field in (
            "n",
            "startedAt",
            "command",
            "profile",
            "capSeconds",
            "exitCode",
            "outcome",
            "logPath",
            "receiptPath",
        ):
            self.assertIn(field, attempt, f"attempt field {field} missing")
        self.assertEqual(attempt["n"], 1)
        self.assertEqual(attempt["profile"], "plain")
        self.assertEqual(attempt["capSeconds"], 3600)
        self.assertEqual(attempt["exitCode"], 0)
        self.assertEqual(attempt["outcome"], "Valid")
        self.assertIn(make_target(fid), attempt["command"])
        self.assertIn("run_lake_timeout.sh", attempt["command"])
        attempt_dir = self.scratch.repo / CAMPAIGN_ROOT_REL / fid / "attempt-1"
        self.assertTrue(
            attempt["logPath"].startswith(str(CAMPAIGN_ROOT_REL)),
            f"logPath must be repo-relative under the campaign root: {attempt['logPath']}",
        )
        log_copy = self.scratch.repo / attempt["logPath"]
        self.assertTrue(log_copy.is_file(), attempt["logPath"])
        self.assertEqual(log_copy.parent, attempt_dir)
        self.assertEqual(attempt["receiptPath"], f"test/blaster_evidence/{fid}.json")
        receipt = json.loads(
            (self.scratch.repo / attempt["receiptPath"]).read_text(encoding="utf-8")
        )
        self.assertEqual(receipt["result"], "Valid")
        # P3-1: baseRevision recorded on first attempt; frozen fields present.
        self.assertTrue(row["baseRevision"])
        self.assertEqual(row["acceptedReceipt"], attempt["receiptPath"])
        self.assertEqual(row["evidenceDigest"], receipt["digest"])
        self.assertEqual(
            self.scratch.repo / row["axiomLog"], attempt_dir / "axiom.log"
        )
        self.assertTrue(
            row["baseRevision"] == "unknown"
            or re.fullmatch(r"[0-9a-f]{40}", row["baseRevision"]),
            f"baseRevision must be a git rev or 'unknown': {row['baseRevision']}",
        )

    def test_live_check_contract_invoked_and_outputs_forwarded(self):
        fid = "ctf-02-vesting"
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        axioms = self.scratch.record_lines("axioms.tsv")
        self.assertEqual(len(axioms), 1, "live-check must run exactly once per row")
        workdir, module, theorem, role, policy, out = axioms[0].split("\t")
        self.assertTrue(workdir.endswith(f"{fid}.blaster"), workdir)
        self.assertEqual(module, "CabolBlaster.Theorems", module)
        self.assertEqual(theorem, theorem_id(fid), "theorem id from manifest leanName")
        self.assertEqual(role, "product-final")
        self.assertTrue(policy.endswith("scripts/blaster_axiom_policy.json"), policy)
        attempt_dir_rel = CAMPAIGN_ROOT_REL / fid / "attempt-1"
        self.assertEqual(Path(out), attempt_dir_rel / "axiom.log")
        writer = self.scratch.writer_records()
        self.assertEqual(len(writer), 1)
        argv = writer[0]["argv"]
        self.assertIn("--axiom-log", argv)
        self.assertEqual(
            argv[argv.index("--axiom-log") + 1], str(attempt_dir_rel / "axiom.log")
        )
        self.assertIn("--declaration-set-digest", argv)
        self.assertEqual(argv[argv.index("--declaration-set-digest") + 1], AXIOM_DIGEST)
        self.assertIn("--policy-version", argv)
        self.assertEqual(argv[argv.index("--policy-version") + 1], POLICY_VERSION)
        self.assertIn("--log", argv)
        self.assertEqual(
            argv[argv.index("--log") + 1], str(attempt_dir_rel / "bounded.log")
        )

    def test_live_check_failure_refuses_receipt(self):
        # P3-2: a nonzero live-check exit must yield an error attempt with
        # no writer invocation and no receipt — never a receipt without
        # axiom evidence.
        fid = "bank-02-mutual-exclusion"
        proc = self.run_driver("--rows", fid, env_extra={"FAKE_AXIOM_RC": "1"})
        self.assert_exit(proc, 1, fid)
        row = self.scratch.row(fid)
        self.assertEqual(row["status"], "attempted")
        self.assertEqual(len(row["attempts"]), 1)
        self.assertEqual(row["attempts"][0]["outcome"], "error")
        self.assertIsNone(row["attempts"][0]["receiptPath"])
        self.assertEqual(self.scratch.writer_records(), [])
        self.assertTrue(
            any("live-check" in n for n in row["notes"]),
            f"refusal must name the live-check: {row['notes']}",
        )

    def test_live_check_missing_digest_refuses_receipt(self):
        # P3-2: exit 0 without a complete 64-hex declarationSetDigest is
        # the same refusal path (partial live-check output fails the gate).
        fid = "bank-03-increase-balance"
        proc = self.run_driver(
            "--rows", fid, env_extra={"FAKE_AXIOM_DIGEST": "zzz"}
        )
        self.assert_exit(proc, 1, fid)
        row = self.scratch.row(fid)
        self.assertEqual(row["status"], "attempted")
        self.assertEqual(len(row["attempts"]), 1)
        self.assertEqual(row["attempts"][0]["outcome"], "error")
        self.assertIsNone(row["attempts"][0]["receiptPath"])
        self.assertEqual(self.scratch.writer_records(), [])
        self.assertTrue(
            any("live-check" in n for n in row["notes"]),
            f"refusal must name the live-check: {row['notes']}",
        )

    def test_retention_ordering_writer_log_inside_attempt_dir(self):
        fid = "ctf-03-multisig-treasury"
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        attempt_dir_rel = CAMPAIGN_ROOT_REL / fid / "attempt-1"
        attempt_dir = self.scratch.repo / attempt_dir_rel
        writer = self.scratch.writer_records()
        self.assertEqual(len(writer), 1)
        log_arg = writer[0]["argv"][writer[0]["argv"].index("--log") + 1]
        self.assertEqual(Path(log_arg), attempt_dir_rel / "bounded.log")
        # Repo-relative, inside the campaign attempt dir, never the workspace.
        self.assertFalse(log_arg.startswith("/"), log_arg)
        self.assertTrue(
            log_arg.startswith(str(CAMPAIGN_ROOT_REL) + "/"),
            "writer --log must point inside the campaign attempt dir",
        )
        # The copy the writer saw is byte-identical to the retained file.
        retained = self.scratch.repo / log_arg
        self.assertTrue(retained.is_file())
        self.assertEqual(writer[0]["logSha256"], sha256_file(retained))
        # The retained log is not the disposable workspace path.
        workdir_arg = self.scratch.record_lines("axioms.tsv")[0].split("\t")[0]
        workspace = str(Path(workdir_arg).parent)
        self.assertNotIn(workspace, log_arg)
        axiom_out = self.scratch.record_lines("axioms.tsv")[0].split("\t")[5]
        self.assertEqual(Path(axiom_out), attempt_dir_rel / "axiom.log")

    def test_manifest_ambiguity_fails_closed(self):
        for mode in ("none", "two"):
            with self.subTest(mode=mode):
                fresh = ScratchRepo(Path(self._tmp) / f"manifest-{mode}")
                scratch, self.scratch = self.scratch, fresh
                try:
                    env = {"FAKE_MAKE_MANIFEST_MODE": mode}
                    proc = self.run_driver("--rows", "ctf-04-tipjar", env_extra=env)
                    self.assert_exit(proc, 1, mode)
                    row = self.scratch.row("ctf-04-tipjar")
                    self.assertNotEqual(row["status"], "closed", mode)
                    self.assertEqual(len(row["attempts"]), 1, mode)
                    self.assertEqual(row["attempts"][0]["outcome"], "error", mode)
                    self.assertIsNone(row["attempts"][0]["receiptPath"], mode)
                    self.assertEqual(
                        [], self.scratch.writer_records(), "no receipt on ambiguity"
                    )
                    self.assertTrue(
                        any("sourceTheorems" in n for n in row["notes"]),
                        f"note must name the failure: {row['notes']}",
                    )
                finally:
                    self.scratch = scratch

    # -- 5. refinement rows: UL rebuild + product, both receipts required ----

    def test_refinement_row_runs_ul_rebuild_then_product(self):
        fid = "bank-01-deposit"
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        banks = self.scratch.record_lines("ul-banks.txt")
        self.assertEqual(banks, ["01"], "UL rebuild invoked with the bank number")
        row = self.scratch.row(fid)
        self.assertEqual(row["status"], "closed", proc.stdout)
        ul_receipt = self.scratch.repo / f"test/blaster_evidence/{fid}-universallift.json"
        self.assertTrue(ul_receipt.is_file())
        notes = "\n".join(row["notes"])
        self.assertIn("universallift", notes)
        # Both receipts referenced; product attempt recorded fully.
        self.assertEqual(row["attempts"][0]["outcome"], "Valid")
        rlt = self.scratch.record_lines("rlt.tsv")
        self.assertEqual(
            len(rlt), 3, f"UL + product + live-check all bounded: {rlt}"
        )
        caps = [line.split("\t")[0] for line in rlt]
        self.assertEqual(
            caps, ["3600", "3600", "3600"], "TSV cap on every heavy step"
        )
        self.assertIn(
            "print_blaster_product_axioms.sh", rlt[2], "live-check bounded"
        )

    def test_refinement_row_fails_without_ul_receipt(self):
        fid = "bank-04-lifecycle"
        proc = self.run_driver("--rows", fid, env_extra={"FAKE_UL_FAIL": "1"})
        self.assert_exit(proc, 1, fid)
        row = self.scratch.row(fid)
        self.assertNotEqual(row["status"], "closed")
        self.assertEqual(row["attempts"][0]["outcome"], "error")
        self.assertTrue(any("UL rebuild" in n or "universal" in n.lower() for n in row["notes"]),
                        f"UL failure recorded: {row['notes']}")
        # No product execution after a failed UL rebuild (heavy step skipped).
        self.assertEqual(self.scratch.record_lines("make.tsv"), [])

    # -- 6. the required regression ------------------------------------------

    def test_failed_retry_preserves_successful_receipt_and_artifacts(self):
        fid = "ctf-05-purchase-offer"
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        receipt_path = self.scratch.repo / f"test/blaster_evidence/{fid}.json"
        receipt_before = receipt_path.read_bytes()
        attempt_dir = self.scratch.repo / CAMPAIGN_ROOT_REL / fid / "attempt-1"
        attempt1_before = {
            p.relative_to(attempt_dir): p.read_bytes()
            for p in sorted(attempt_dir.rglob("*"))
            if p.is_file()
        }
        ledger_before = self.scratch.row(fid)

        proc2 = self.run_driver(
            "--rows", fid, env_extra={"FAKE_MAKE_FAIL_TARGETS": make_target(fid)}
        )
        self.assert_exit(proc2, 1, "failed retry")
        # Canonical receipt byte-identical.
        self.assertEqual(receipt_path.read_bytes(), receipt_before)
        # Every artifact referenced by the successful attempt byte-identical.
        attempt1_after = {
            p.relative_to(attempt_dir): p.read_bytes()
            for p in sorted(attempt_dir.rglob("*"))
            if p.is_file()
        }
        self.assertEqual(attempt1_after, attempt1_before)
        # Ledger appended, never rewrote the earlier attempt.
        row = self.scratch.row(fid)
        self.assertEqual(row["status"], "attempted")
        self.assertEqual(len(row["attempts"]), 2)
        self.assertEqual(row["attempts"][0], ledger_before["attempts"][0])
        self.assertEqual(row["attempts"][1]["n"], 2)
        self.assertEqual(row["attempts"][1]["outcome"], "error")
        # Failure receipt went to the attempts archive referencing attempt-2.
        attempt2_dir = self.scratch.repo / CAMPAIGN_ROOT_REL / fid / "attempt-2"
        self.assertTrue((attempt2_dir / "bounded.log").is_file())
        writer = self.scratch.writer_records()
        self.assertEqual(len(writer), 2)
        log2 = writer[1]["argv"][writer[1]["argv"].index("--log") + 1]
        self.assertEqual(log2, str(CAMPAIGN_ROOT_REL / fid / "attempt-2" / "bounded.log"))
        archived = self.scratch.repo / "test/blaster_evidence/attempts" / fid
        self.assertTrue(any(archived.glob("*.json")), "failure attempt archived")
        # P3-6: the writer's failure-archive path is linked in the notes.
        self.assertTrue(
            any("failure archive" in n for n in row["notes"]),
            f"failure-attempt archive path recorded: {row['notes']}",
        )

    def test_retry_then_success_appends_third_attempt(self):
        fid = "ctf-06-tipjar-v2"
        self.run_driver("--rows", fid, env_extra={"FAKE_MAKE_FAIL_TARGETS": make_target(fid)})
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        row = self.scratch.row(fid)
        self.assertEqual([a["n"] for a in row["attempts"]], [1, 2])
        self.assertEqual(row["attempts"][0]["outcome"], "error")
        self.assertEqual(row["attempts"][1]["outcome"], "Valid")
        self.assertEqual(row["status"], "closed")
        dirs = sorted(p.name for p in (self.scratch.repo / CAMPAIGN_ROOT_REL / fid).iterdir())
        self.assertEqual(dirs, ["attempt-1", "attempt-2"])

    # -- 7. resume after interruption ----------------------------------------

    def _kill_driver_midrow(self, first: str, second: str):
        env = dict(os.environ)
        env.pop("BLASTER_LAKE_TIMEOUT_SECONDS", None)
        env.pop("CABOL_LAKE_TIMEOUT_SECONDS", None)
        env["CABOL_BLASTER_REPO_ROOT"] = str(self.scratch.repo)
        env["FAKE_DIR"] = str(self.scratch.records)
        env["PATH"] = f"{self.scratch.shim}:{env['PATH']}"
        env["BLASTER_NIX_PROOF_TOOLS"] = str(self.scratch.proof_tools)
        env["FAKE_MAKE_SLEEP_TARGETS"] = make_target(second)
        env["FAKE_MAKE_SLEEP_SECONDS"] = "60"
        proc = subprocess.Popen(
            [sys.executable, str(DRIVER), "--rows", f"{first},{second}"],
            env=env,
            cwd=str(self.scratch.repo),
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            start_new_session=True,
        )
        deadline = time.time() + 30
        state = None
        while time.time() < deadline:
            try:
                state = self.scratch.row(second)["status"]
            except Exception:
                state = None
            if state == "running":
                break
            if proc.poll() is not None:
                break
            time.sleep(0.05)
        self.assertEqual(state, "running", "second row must reach running before the kill")
        os.killpg(os.getpgid(proc.pid), signal.SIGKILL)
        proc.wait(timeout=30)
        return proc

    def test_resume_after_kill_skips_closed_reopens_interrupted(self):
        first, second = "ctf-08-lending", "ctf-09-multisig-treasury-v3"
        self._kill_driver_midrow(first, second)
        row1 = self.scratch.row(first)
        self.assertEqual(row1["status"], "closed")
        row2 = self.scratch.row(second)
        self.assertEqual(row2["status"], "running", "interrupted mid-row")
        self.assertEqual(row2["attempts"], [], "no attempt appended for the killed row")

        proc = self.run_driver("--resume", "--rows", f"{first},{second}")
        self.assert_exit(proc, 0, "resume")
        # Closed row skipped after revalidation: still exactly one attempt.
        row1 = self.scratch.row(first)
        self.assertEqual(row1["status"], "closed")
        self.assertEqual(len(row1["attempts"]), 1)
        # Interrupted row reopened, then re-executed as a NEW attempt number:
        # the killed attempt's dir (created before execution) is never reused.
        row2 = self.scratch.row(second)
        self.assertEqual(row2["status"], "closed")
        self.assertEqual([a["n"] for a in row2["attempts"]], [2])
        attempt1_dir = self.scratch.repo / CAMPAIGN_ROOT_REL / second / "attempt-1"
        self.assertTrue(attempt1_dir.is_dir(), "killed attempt dir must be retained")
        attempt2_log = self.scratch.repo / row2["attempts"][0]["logPath"]
        self.assertEqual(attempt2_log.parent.name, "attempt-2")
        self.assertTrue(
            any("interrupt" in n.lower() for n in row2["notes"]),
            f"reopen must be recorded: {row2['notes']}",
        )

    def test_resume_reopens_invalidated_closed_row(self):
        fid = "ctf-10-king-of-cardano"
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        self.assertEqual(self.scratch.row(fid)["status"], "closed")
        # Retained evidence goes stale (e.g. tool mutation): the status CLI
        # no longer classifies it Valid.
        self.scratch.set_status_control(fid, {"result": "timeout"})
        proc = self.run_driver("--resume", "--rows", fid)
        # Re-pinned to the G2 amended closure law (P2-2): with the mutation
        # still present the row is reopened and re-executed, but closure is
        # REFUSED — a fresh writer-Valid receipt does not close the row while
        # the status classifier reports the evidence stale (the old rule let
        # the ledger re-close against an open registry).
        self.assert_exit(proc, 1, "closure must not be re-earned while evidence is stale")
        row = self.scratch.row(fid)
        self.assertNotEqual(row["status"], "closed")
        self.assertEqual([a["n"] for a in row["attempts"]], [1, 2])
        self.assertTrue(
            any("invalid" in n.lower() or "stale" in n.lower() for n in row["notes"]),
            f"invalidation must be recorded: {row['notes']}",
        )
        self.assertTrue(
            any("status gate refused closure" in n for n in row["notes"]),
            f"closure refusal reason must be recorded: {row['notes']}",
        )
        self.assertEqual(row["attempts"][1]["outcome"], "timeout")
        self.assertIsNone(row["acceptedReceipt"])
        # Mutation repaired: the classifier validates the fresh evidence, the
        # row re-earns closure with a new attempt (never inherited).
        self.scratch.clear_status_control(fid)
        proc = self.run_driver("--resume", "--rows", fid)
        self.assert_exit(proc, 0, "resume after repair must re-close the row")
        row = self.scratch.row(fid)
        self.assertEqual(row["status"], "closed")
        self.assertEqual([a["n"] for a in row["attempts"]], [1, 2, 3])

    def test_resume_does_not_inherit_closure_without_validation(self):
        # A closed ledger row whose receipt vanished must be downgraded to
        # open and re-executed, never skipped on ledger say-so.
        fid = "bank-11-cheques"
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        (self.scratch.repo / f"test/blaster_evidence/{fid}.json").unlink()
        proc = self.run_driver("--resume", "--rows", fid)
        self.assert_exit(proc, 0, "re-run after invalidation")
        row = self.scratch.row(fid)
        self.assertEqual([a["n"] for a in row["attempts"]], [1, 2])
        self.assertTrue(
            any("invalid" in n.lower() or "missing" in n.lower() for n in row["notes"]),
            f"invalidation recorded: {row['notes']}",
        )

    # -- 8. ledger integrity --------------------------------------------------

    def test_ledger_append_only_and_top_level_preserved(self):
        fid = "bank-12-free-pass"
        before = self.scratch.ledger()
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        after = self.scratch.ledger()
        for key in ("campaign", "proofRevision", "gates", "tasks"):
            self.assertEqual(after[key], before[key], f"top-level {key} preserved")
        other = [r for r in after["rows"] if r["row"] != fid]
        self.assertEqual(len(other), 23)
        for row in other:
            self.assertEqual(row["status"], "open", row["row"])
        # Atomicity marker: no tmp residue next to the ledger.
        residue = [
            p.name
            for p in (self.scratch.repo / LEDGER_REL).parent.iterdir()
            if p.name != "ledger.json"
        ]
        self.assertEqual(residue, [])

    def test_row_shape_matches_frozen_section5(self):
        fid = "bank-13-almost-there"
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        row = self.scratch.row(fid)
        self.assertEqual(
            set(row.keys()),
            {
                "row",
                "path",
                "status",
                "baseRevision",
                "attempts",
                "acceptedReceipt",
                "evidenceDigest",
                "axiomLog",
                "notes",
            },
            "frozen §5 row shape",
        )
        attempt = row["attempts"][0]
        self.assertEqual(
            set(attempt.keys()),
            {
                "n",
                "startedAt",
                "command",
                "profile",
                "capSeconds",
                "exitCode",
                "outcome",
                "logPath",
                "receiptPath",
            },
            "frozen §5 attempt shape",
        )
        self.assertEqual(row["path"], "direct")
        self.assertEqual(attempt["capSeconds"], 3600)

    # -- 9. heavy commands always bounded --------------------------------------

    def test_every_heavy_command_routed_through_run_lake_timeout(self):
        fid = "bank-00-core-invariant"
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        rlt = self.scratch.record_lines("rlt.tsv")
        # Every heavy command the driver launches — make target and C3
        # live-check alike — is routed through run_lake_timeout.sh with
        # the TSV cap (G4 P2-1).
        self.assertEqual(len(rlt), 2)
        self.assertEqual(rlt[0].split("\t")[0], "3600")
        self.assertEqual(rlt[1].split("\t")[0], "3600")
        self.assertIn("print_blaster_product_axioms.sh", rlt[1])
        make = self.scratch.record_lines("make.tsv")
        self.assertEqual(len(make), 1)
        self.assertEqual(make[0].split("\t")[1], "3600")
        # The make invocation itself is the rlt-exec'd command.
        self.assertIn(make_target(fid), rlt[0])

    def test_writer_failure_leaves_row_open(self):
        fid = "ctf-07-multisig-treasury-v2"
        proc = self.run_driver("--rows", fid, env_extra={"FAKE_WRITER_RC": "1"})
        self.assert_exit(proc, 1, fid)
        row = self.scratch.row(fid)
        self.assertNotEqual(row["status"], "closed")
        self.assertIsNone(row["attempts"][0]["receiptPath"])
        self.assertIsNone(row["acceptedReceipt"])

    def test_make_targets_exist_in_real_makefile(self):
        # P3-9: pin make_target()'s first-two-segments derivation
        # ("ctf-01-sell-nft" -> "test-blaster-ctf-01-nix") against the real
        # committed Makefile — read-only, no execution, no make invocation.
        makefile = (REAL_REPO / "Makefile").read_text(encoding="utf-8")
        for fid in ALL_ROWS:
            self.assertIn(f"{make_target(fid)}:", makefile, fid)

    # -- 10. G2 corrective guards (WO-G2FIX-B: P1-4 / P2-2 / P2-3) ------------

    def test_durable_workspace_lives_inside_attempt_dir_and_survives_row(self):
        # P1-4 / freeze §5 amendment: the generated project and proof
        # workspace are created INSIDE the attempt dir (per-attempt project
        # root) and are never deleted after the attempt — sealed absolute
        # paths must keep resolving inside the retained attempt tree.
        fid = "bank-06-free-mint"
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        attempt_dir = self.scratch.repo / CAMPAIGN_ROOT_REL / fid / "attempt-1"
        make = self.scratch.record_lines("make.tsv")
        self.assertEqual(len(make), 1)
        workdir = make[0].split("\t")[4]
        # resolve(): macOS /tmp is a symlink (/var -> /private/var); compare
        # the real locations, not the spelling.
        self.assertEqual(
            Path(workdir).resolve(),
            (attempt_dir / "workspace").resolve(),
            "BLASTER_CTF_WORKDIR must be the per-attempt project root INSIDE "
            f"the attempt dir, got {workdir}",
        )
        project = attempt_dir / "workspace" / f"{fid}.blaster"
        self.assertTrue(
            (project / "manifest.json").is_file(),
            f"generated project must survive the row (no post-attempt rmtree): {project}",
        )
        # The C3 live-check ran against that same in-attempt project, so the
        # retained axiom evidence references the durable tree.
        axioms = self.scratch.record_lines("axioms.tsv")
        self.assertEqual(len(axioms), 1)
        self.assertEqual(
            Path(axioms[0].split("\t")[0]).resolve(), project.resolve()
        )

    def test_writer_valid_but_status_open_does_not_close(self):
        # P2-2: writer-Valid is necessary, never sufficient. When the status
        # classifier reports the freshly written receipt open (e.g. stale),
        # the row must NOT close and the verdict + reason must be recorded.
        fid = "ctf-02-vesting"
        self.scratch.set_status_control(fid, {"result": "stale"})
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 1, fid)
        row = self.scratch.row(fid)
        self.assertNotEqual(row["status"], "closed")
        self.assertIsNone(row["acceptedReceipt"])
        self.assertIsNone(row["evidenceDigest"])
        attempt = row["attempts"][0]
        self.assertEqual(attempt["outcome"], "stale", "classifier verdict recorded on the attempt")
        self.assertEqual(attempt["receiptPath"], f"test/blaster_evidence/{fid}.json")
        notes = "\n".join(row["notes"])
        self.assertIn("status gate refused closure", notes)
        self.assertIn("stale", notes)
        # The receipt itself WAS published by the writer; only closure was refused.
        receipt = json.loads(
            (self.scratch.repo / f"test/blaster_evidence/{fid}.json").read_text(
                encoding="utf-8"
            )
        )
        self.assertEqual(receipt["result"], "Valid")

    def test_writer_valid_but_product_open_records_open_verdict(self):
        # P3-3: simulate result=Valid with productClosed=false on a DIRECT
        # row (forceProductClosed control applied after the derive) — the
        # driver's "open" verdict branch: closure refused, verdict recorded.
        fid = "bank-08-self-collision"
        self.scratch.set_status_control(fid, {"forceProductClosed": False})
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 1, fid)
        row = self.scratch.row(fid)
        self.assertNotEqual(row["status"], "closed")
        self.assertIsNone(row["acceptedReceipt"])
        attempt = row["attempts"][0]
        self.assertEqual(
            attempt["outcome"], "open", "open verdict recorded on the attempt"
        )
        self.assertEqual(attempt["receiptPath"], f"test/blaster_evidence/{fid}.json")
        notes = "\n".join(row["notes"])
        self.assertIn("status gate refused closure", notes)
        self.assertIn("product-closed", notes)

    def test_stale_shaped_ul_receipt_is_rebuilt_not_skipped(self):
        # P2-3: a v2-SHAPED UL receipt earns no skip on shape alone. When the
        # status classifier live-validation refuses it, the driver must run
        # the rebuild; and because the classifier keeps refusing, the row
        # must not close either (P2-2 refinement leg).
        fid = "bank-05-misconfiguration"
        ul_receipt = self.scratch.repo / f"test/blaster_evidence/{fid}-universallift.json"
        ul_receipt.parent.mkdir(parents=True, exist_ok=True)
        ul_receipt.write_text(
            json.dumps(
                {
                    "schemaVersion": 2,
                    "evidenceFormat": "universallift-rebuild-v2",
                    "theoremRole": "universal-lift",
                    "id": fid,
                    "recordedAt": "2026-09-30T00:00:00Z",
                    "formalMethodsOnly": True,
                },
                indent=2,
                sort_keys=True,
            )
            + "\n",
            encoding="utf-8",
        )
        self.scratch.set_status_control(fid, {"universalLiftReceipt": "stale"})
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 1, "classifier keeps refusing the UL receipt")
        banks = self.scratch.record_lines("ul-banks.txt")
        self.assertEqual(
            banks,
            ["05"],
            "stale-shaped UL receipt must NOT skip the rebuild",
        )
        row = self.scratch.row(fid)
        self.assertNotEqual(row["status"], "closed")
        notes = "\n".join(row["notes"])
        self.assertIn("failed live validation", notes)
        self.assertIn("status gate refused closure", notes)
        # The rebuilt UL workspace is durable inside the attempt dir (P1-4).
        marker = (
            self.scratch.repo
            / CAMPAIGN_ROOT_REL
            / fid
            / "attempt-1"
            / "workspace"
            / "ul"
            / "deep-pin-workspace.marker"
        )
        self.assertTrue(marker.is_file(), f"UL workspace must survive the row: {marker}")

    def test_eligible_ul_receipt_skips_rebuild_after_live_validation(self):
        # P2-3 positive leg: when the status classifier live-validates the
        # existing sealed receipt, the rebuild is skipped and the row closes.
        fid = "bank-07-no-mint-no-problem"
        ul_receipt = self.scratch.repo / f"test/blaster_evidence/{fid}-universallift.json"
        ul_receipt.parent.mkdir(parents=True, exist_ok=True)
        ul_receipt.write_text(
            json.dumps(
                {
                    "schemaVersion": 2,
                    "evidenceFormat": "universallift-rebuild-v2",
                    "theoremRole": "universal-lift",
                    "id": fid,
                    "recordedAt": "2026-09-30T00:00:00Z",
                    "formalMethodsOnly": True,
                },
                indent=2,
                sort_keys=True,
            )
            + "\n",
            encoding="utf-8",
        )
        proc = self.run_driver("--rows", fid)
        self.assert_exit(proc, 0, fid)
        self.assertEqual(
            self.scratch.record_lines("ul-banks.txt"),
            [],
            "live-validated UL receipt must skip the rebuild",
        )
        row = self.scratch.row(fid)
        self.assertEqual(row["status"], "closed", proc.stdout)
        notes = "\n".join(row["notes"])
        self.assertIn("skip", notes.lower())
        self.assertIn("live-valid", notes.lower())


if __name__ == "__main__":
    unittest.main(verbosity=2)
