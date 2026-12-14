#!/usr/bin/env python3
"""v3-bench runner: compile, size, and evaluate every contract under pinned pluc.

For each (language, workload) it
  1. compiles the contract (wall time measured over --runs runs, reported
     in its own table, never mixed with on-chain metrics),
  2. normalises the result to textual UPLC and measures the Flat size and
     the double-CBOR witness size with pluc's encoder,
  3. evaluates every accept/reject ScriptContext from vectors.py through
     `pluc --costs-stdout` and checks the verdict against the expectation,
  4. writes results/results.json and (with --report) RESULTS.md.

Only values measured by this script are published. A contract that cannot
be built or that disagrees with the battery is reported as such; no number
is estimated or copied from another tool.

Usage (from the repo root, inside `nix develop path:comparison/v3-bench`):
  python3 comparison/v3-bench/run_bench.py --report
  python3 comparison/v3-bench/run_bench.py --lang aiken --workload vesting
  python3 comparison/v3-bench/run_bench.py --opt-level 1 --lang cabol --workload auction

Exit status: by default (strict) the runner exits 1 if any *selected*
cell is not built/measured (missing compiler, missing source, compile
error, not-built prebuilt UPLC, not-expressible) or any measured vector
verdict disagrees with vectors.py, and 2 on setup failure (missing or
unpinned pluc or mismatched compiler version). `--allow-partial` is the explicit opt-out for missing
cells only: unbuilt cells are still reported, but missing cells do not
fail the run. Wrong verdicts, empty denominators, measurement errors,
and setup failures fail in both modes.
"""

from __future__ import annotations

import argparse
import concurrent.futures as cf
import hashlib
import json
import os
import platform
import shutil
import statistics
import subprocess
import sys
import tempfile
import time
from dataclasses import dataclass, field
from pathlib import Path
from typing import Optional

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(REPO / "scripts"))

import vectors  # noqa: E402
from cost import evaluate as ev  # noqa: E402
from cost import fee  # noqa: E402

# The pluc whose store path the repo pins (root flake.lock input `pluc`,
# rev d35af1cca52894ca70a53b5a095fe9a1ded8cabd). The ambient PATH of a login
# shell can find a defective older pluc; refuse to publish numbers from it.
PINNED_PLUC_STORE = "yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0"
PINNED_PLUC_REV = "d35af1cca52894ca70a53b5a095fe9a1ded8cabd"

WORKLOADS = ["auction", "vesting", "escrow", "minting"]
TITLES = {
    "auction": "CU-005 English Auction",
    "vesting": "Vesting",
    "escrow": "Escrow",
    "minting": "Minting policy",
}


@dataclass(frozen=True)
class Lang:
    key: str
    label: str
    ext: str = ""
    exe_subdir: str = ""  # relative to _build/default/src
    exe_name: str = ""  # dune executable, and the static release binary name
    release_name: str = ""


AIKEN_VERSION = "1.1.24"
PEBBLE_VERSION = "0.7.1"

LANGS = [
    Lang("aiken", f"Aiken {AIKEN_VERSION}"),
    Lang("plinth", "Plinth (SOP + asData)"),
    Lang("cabol", "CABOL", ".cabol", "", "cabol.exe", "cabol"),
    Lang("pascard", "PasCard", ".pascard", "pascard", "pascard_main.exe", "pascard"),
    Lang("adabasic", "AdaBasic", ".abas", "adabasic", "adabasic_main.exe", "adabasic"),
    Lang("karda", "Karda", ".karda", "karda", "karda_main.exe", "karda"),
    Lang("cardalog", "CardaLog", ".clog", "cardalog", "cardalog_main.exe", "cardalog"),
    Lang("pebble", f"Pebble {PEBBLE_VERSION}"),
    Lang("moist", "Moist (Lean)"),
    Lang("scalus", "Scalus (Scala 3)"),
    Lang("plutarch", "Plutarch"),
    Lang("opshin", "OpShin (Python)"),
]

# Languages whose textual UPLC is produced by a build script under
# contracts/<key>/ (out/<workload>.uplc + .compile_seconds) and read here,
# like Plinth. (Damp targets Midnight ZKIR and is tracked under
# comparison/midnight-bench/, not here.)
PREBUILT_LANGS = ("moist", "scalus", "plutarch", "opshin")
LANG_BY_KEY = {lang.key: lang for lang in LANGS}

# CABOL-family languages compiled directly by compile_sibling. --opt-level
# applies only to these; every other language is unaffected.
CABOL_FAMILY_KEYS = ("cabol", "pascard", "adabasic", "karda", "cardalog")
OPT_LEVELS = (1, 3)

# Dual-track check policy for the CABOL family. `checked` is the historical
# default (no flag); `unchecked` passes the full nine-class list to every
# family compiler. Bare `--unchecked` / `--unchecked=all` are rejected by
# the compilers themselves (see test/test_check_policy.ml), so the named
# list is spelled out in full.
CHECK_MODES = ("checked", "unchecked")
UNCHECKED_CLASSES = (
    "ledger-context", "fault-guards", "purpose", "payload-shape",
    "purpose-tag", "scriptinfo-payload", "txinfo-arity", "txoutref-walk",
    "field-kinds",
)
UNCHECKED_FLAG = "--unchecked=" + ",".join(UNCHECKED_CLASSES)


def validate_check_mode(check_mode):
    """`checked` (default, no flag) or `unchecked` (full nine-class list)."""
    if check_mode is None:
        return "checked"
    if check_mode not in CHECK_MODES:
        raise ValueError(f"check_mode must be one of {CHECK_MODES}, got {check_mode!r}")
    return check_mode


def validate_opt_level(opt_level):
    """None (unset: pass no -O flag, compiler default) or an allowed level."""
    if opt_level is None:
        return None
    if opt_level not in OPT_LEVELS:
        raise ValueError(f"opt_level must be one of {OPT_LEVELS} or None, got {opt_level!r}")
    return int(opt_level)


def sibling_compile_argv(exe, src, out, opt_level=None, check_mode="checked"):
    """Compile argv for a CABOL-family compiler. Unset opt_level leaves the
    historical command untouched (no -O flag); an explicit level inserts
    `-O LEVEL` before `-o OUT` (accepted in that position by all five).
    check_mode='unchecked' inserts the full nine-class `--unchecked=…`
    flag; 'checked' (default) passes no flag."""
    level = validate_opt_level(opt_level)
    mode = validate_check_mode(check_mode)
    argv = [str(exe), "compile", str(src)]
    if mode == "unchecked":
        argv += [UNCHECKED_FLAG]
    if level is not None:
        argv += ["-O", str(level)]
    argv += ["-o", str(out)]
    return argv


def cabol_family_compile_command(opt_level, check_mode="checked") -> str:
    """Template of the family compile command for env/report metadata."""
    level = validate_opt_level(opt_level)
    mode = validate_check_mode(check_mode)
    parts = "<exe> compile SRC"
    if mode == "unchecked":
        parts += f" {UNCHECKED_FLAG}"
    if level is not None:
        parts += f" -O{level}"
    return parts + " -o OUT.uplc"


@dataclass
class Cell:
    lang: str
    workload: str
    status: str = "ok"  # ok | not-built | compile-error | missing-source | measure-error | not-expressible
    note: str = ""
    compile_s: list = field(default_factory=list)
    flat_bytes: Optional[int] = None
    witness_bytes: Optional[int] = None
    native_witness_bytes: Optional[int] = None
    uplc: Optional[str] = None
    uplc_sha256: Optional[str] = None
    results: list = field(default_factory=list)


# ------------------------------------------------------------------ compile
def sibling_exe(lang: Lang, bin_dir: Optional[Path]) -> Path:
    if bin_dir is not None:
        return ev.resolve_compiler(lang.release_name, bin_dir)
    return REPO / "_build" / "default" / "src" / lang.exe_subdir / lang.exe_name


@dataclass
class _Proc:
    returncode: int
    stdout: bytes = b""
    stderr: bytes = b""


def timed(argv, cwd, timeout=300):
    """Run with a timeout; a missing tool or timeout is a failed proc
    (returncode 127), never an exception escaping as a bare traceback."""
    start = time.perf_counter()
    try:
        proc = subprocess.run(argv, cwd=cwd, capture_output=True, timeout=timeout, check=False)
    except FileNotFoundError as e:
        proc = _Proc(127, b"", f"tool not found: {argv[0]} ({e})".encode())
    except subprocess.TimeoutExpired:
        proc = _Proc(127, b"", f"timed out after {timeout}s: {argv[0]}".encode())
    return proc, time.perf_counter() - start


def run_quiet(argv, timeout=300):
    proc, _ = timed(argv, Path.cwd(), timeout=timeout)
    return proc


def missing_source(cell: Cell, src: Path) -> Cell:
    """A `<contract>.blocked` file records why a workload cannot be expressed
    on the shared wire ABI; it is published verbatim. No file means nobody
    wrote the contract yet."""
    blocked = src.with_name(src.name + ".blocked")
    if blocked.is_file():
        cell.status, cell.note = "not-expressible", blocked.read_text().strip()
    else:
        cell.status, cell.note = "missing-source", f"no {src.relative_to(HERE)}"
    return cell


def compile_sibling(lang: Lang, workload: str, out: Path, runs: int, bin_dir, opt_level=None,
                    check_mode="checked") -> Cell:
    level = validate_opt_level(opt_level)
    mode = validate_check_mode(check_mode)
    cell = Cell(lang.key, workload)
    src = HERE / "contracts" / lang.key / f"{workload}{lang.ext}"
    if not src.is_file():
        return missing_source(cell, src)
    try:
        exe = sibling_exe(lang, bin_dir)
    except (FileNotFoundError, OSError) as e:
        cell.status = "not-built"
        cell.note = f"compiler not found: {e} (build the sibling compilers or pass --bin-dir)"
        return cell
    if not Path(exe).is_file():
        cell.status = "not-built"
        cell.note = (f"compiler not found: {exe} "
                     "(run `dune build` at the repo root or pass --bin-dir)")
        return cell
    uplc = out / f"{lang.key}-{workload}.uplc"
    argv = sibling_compile_argv(exe, src, uplc, level, check_mode=mode)
    if level is not None or mode == "unchecked":
        # Recorded only when explicitly selected, so default cells carry
        # exactly the historical fields.
        cell.compile_command = argv
    if mode == "unchecked":
        cell.check_mode = mode
    for _ in range(runs):
        uplc.unlink(missing_ok=True)
        proc, secs = timed(argv, REPO)
        if proc.returncode != 0 or not uplc.is_file():
            cell.status = "compile-error"
            cell.note = (proc.stderr or proc.stdout).decode("utf-8", "replace")[-600:]
            return cell
        cell.compile_s.append(secs)
    cell.uplc = str(uplc)
    return cell


def compile_aiken(workload: str, out: Path, runs: int) -> Cell:
    """One throw-away project per workload so the timing covers that
    validator alone. Dependencies are cached by the first build."""
    cell = Cell("aiken", workload)
    src = HERE / "contracts" / "aiken"
    validator = src / "validators" / f"{workload}.ak"
    if not validator.is_file():
        return missing_source(cell, validator)
    project = out / f"aiken-{workload}"
    for _ in range(runs):
        if project.exists():
            shutil.rmtree(project)
        (project / "validators").mkdir(parents=True)
        for name in ("aiken.toml", "aiken.lock"):
            shutil.copy(src / name, project / name)
        shutil.copy(validator, project / "validators" / validator.name)
        cache = out / "aiken-packages"
        if cache.is_dir():
            shutil.copytree(cache, project / "build" / "packages")
        proc, secs = timed(["aiken", "build", "-t", "silent", str(project)], project)
        if proc.returncode != 0:
            cell.status = "compile-error"
            cell.note = (proc.stderr or proc.stdout).decode("utf-8", "replace")[-600:]
            return cell
        if not cache.is_dir() and (project / "build" / "packages").is_dir():
            shutil.copytree(project / "build" / "packages", cache)
        cell.compile_s.append(secs)
    blueprint = json.loads((project / "plutus.json").read_text())
    entries = [v for v in blueprint["validators"] if v["title"].endswith((".spend", ".mint"))]
    if len(entries) != 1:
        cell.status, cell.note = "compile-error", f"expected one handler, got {len(entries)}"
        return cell
    code = entries[0]["compiledCode"]
    cell.native_witness_bytes = len(code) // 2
    hexfile = out / f"aiken-{workload}.cbor.hex"
    hexfile.write_text(code)
    uplc = out / f"aiken-{workload}.uplc"
    dec = run_quiet(["aiken", "uplc", "decode", "--cbor", "--hex", str(hexfile)])
    if dec.returncode != 0:
        cell.status, cell.note = "compile-error", dec.stderr.decode("utf-8", "replace")[-400:]
        return cell
    uplc.write_bytes(dec.stdout)
    cell.uplc = str(uplc)
    return cell


def pebble_bin() -> Optional[str]:
    env = os.environ.get("PEBBLE_BIN")
    if env:
        return env
    local = HERE / "contracts" / "pebble" / "node_modules" / ".bin" / "pebble"
    if local.is_file():
        return str(local)
    return shutil.which("pebble")


def compile_pebble(workload: str, out: Path, runs: int) -> Cell:
    """Pebble export-function validators: `pebble export` a one-file project,
    then `pebble uplc pretty --canonical` the Flat output to textual UPLC."""
    cell = Cell("pebble", workload)
    src = HERE / "contracts" / "pebble" / f"{workload}.pebble"
    if not src.is_file():
        return missing_source(cell, src)
    exe = pebble_bin()
    if not exe:
        cell.status = "not-built"
        cell.note = ("pebble CLI not found: run `npm ci` in contracts/pebble "
                     f"(pinned @harmoniclabs/pebble-cli {PEBBLE_VERSION}) or put `pebble` on PATH")
        return cell
    uplc = out / f"pebble-{workload}.uplc"
    for _ in range(runs):
        project = out / f"pebble-{workload}-project"
        if project.exists():
            shutil.rmtree(project)
        (project / "src").mkdir(parents=True)
        shutil.copy(src, project / "src" / "index.pebble")
        (project / "pebble.config.json").write_text(
            json.dumps({"compilerVersion": PEBBLE_VERSION, "entry": "./src/index.pebble",
                        "outDir": "./out", "removeTraces": True}))
        start = time.perf_counter()
        proc, _secs = timed([exe, "export", "--function-name", f"{workload}_validator"],
                            project)
        flat = project / "out" / "out.flat"
        if proc.returncode != 0 or not flat.is_file():
            cell.status = "compile-error"
            cell.note = (proc.stderr or proc.stdout).decode("utf-8", "replace")[-600:]
            return cell
        dec = run_quiet([exe, "uplc", "pretty", "--canonical", "-i", str(flat)])
        cell.compile_s.append(time.perf_counter() - start)
        if dec.returncode != 0:
            cell.status, cell.note = "compile-error", dec.stderr.decode("utf-8", "replace")[-400:]
            return cell
        uplc.write_bytes(dec.stdout)
    cell.uplc = str(uplc)
    return cell


def load_prebuilt(key: str, workload: str) -> Cell:
    """Moist / Scalus / Plutarch: read textual UPLC built by
    contracts/<key>/build.sh into out/ (override with <KEY>_OUT). A
    contracts/<key>/<workload>.blocked file records not-expressible."""
    cell = Cell(key, workload)
    blocked = HERE / "contracts" / key / f"{workload}.blocked"
    if blocked.is_file():
        cell.status, cell.note = "not-expressible", blocked.read_text().strip()
        return cell
    outdir = Path(os.environ.get(f"{key.upper()}_OUT",
                                 HERE / "contracts" / key / "out"))
    uplc = outdir / f"{workload}.uplc"
    if not uplc.is_file():
        status = HERE / "contracts" / key / "BUILD_STATUS.txt"
        cell.status = "not-built"
        cell.note = status.read_text().strip() if status.is_file() else f"no prebuilt UPLC in {outdir}"
        return cell
    timing = outdir / f"{workload}.compile_seconds"
    if timing.is_file():
        cell.compile_s = [float(x) for x in timing.read_text().split()]
    cell.uplc = str(uplc)
    return cell


def load_plinth(workload: str, out: Path) -> Cell:
    """Plinth is built by contracts/plinth (see its README and the sub-flake).
    Its textual UPLC is read from PLINTH_OUT (default contracts/plinth/out)."""
    cell = Cell("plinth", workload)
    outdir = Path(os.environ.get("PLINTH_OUT", HERE / "contracts" / "plinth" / "out"))
    uplc = outdir / f"{workload}.uplc"
    if not uplc.is_file():
        status = HERE / "contracts" / "plinth" / "BUILD_STATUS.txt"
        cell.status = "not-built"
        cell.note = status.read_text().strip() if status.is_file() else "no Plinth build output"
        return cell
    timing = outdir / f"{workload}.compile_seconds"
    if timing.is_file():
        cell.compile_s = [float(x) for x in timing.read_text().split()]
    cell.uplc = str(uplc)
    return cell


# ------------------------------------------------------------------ measure
def measure(cell: Cell, pluc: str, workers: int) -> None:
    uplc = Path(cell.uplc)
    cell.uplc_sha256 = ev.sha256_bytes(uplc.read_bytes())
    sizes = ev.script_sizes(uplc, pluc=pluc)
    cell.flat_bytes, cell.witness_bytes = sizes["flat_bytes"], sizes["witness_bytes"]
    vecs = vectors.WORKLOADS[cell.workload]()

    def one(vec):
        arg = vectors.C.render_arg(vec.ctx)
        r = ev.evaluate_arg(uplc, arg, pluc=pluc, timeout=120)
        return {
            "name": vec.name,
            "expected": "accept" if vec.accept else "reject",
            "verdict": r["verdict"],
            "reject_kind": r["reject_kind"],
            "cpu": r["cpu"],
            "memory": r["memory"],
            "diagnostic": r["diagnostic"][:200],
            "ok": r["verdict"] == ("accept" if vec.accept else "reject"),
        }

    with cf.ThreadPoolExecutor(max_workers=workers) as pool:
        cell.results = list(pool.map(one, vecs))


# ------------------------------------------------------------------- report
def _probe_version(argv) -> str:
    try:
        proc = subprocess.run(argv, capture_output=True, text=True, timeout=30, check=False)
    except (FileNotFoundError, subprocess.TimeoutExpired, OSError):
        return ""
    return proc.stdout.strip() if proc.returncode == 0 else ""


def verify_compilers(langs, env):
    """Prevent a PATH or PEBBLE_BIN override from mislabelling scored results."""
    if "aiken" in langs and shutil.which("aiken"):
        if env["aiken"].split("+", 1)[0] != f"aiken v{AIKEN_VERSION}":
            raise ValueError(f"expected Aiken {AIKEN_VERSION}, got {env['aiken']!r}")
    if "pebble" in langs and (exe := pebble_bin()):
        version = _probe_version([exe, "--version"])
        fields = dict(line.split(":", 1) for line in version.splitlines() if ":" in line)
        for key in ("pebble-cli version", "pebble language version"):
            if fields.get(key, "").strip() != PEBBLE_VERSION:
                raise ValueError(f"expected {key} {PEBBLE_VERSION}, got {version!r}")
        env["pebble"] = version


def env_info(pluc: str, opt_level=None, check_mode="checked") -> dict:
    level = validate_opt_level(opt_level)
    mode = validate_check_mode(check_mode)
    path = shutil.which(pluc) or pluc
    real = str(Path(path).resolve())
    version = _probe_version([pluc, "--version"])
    aiken = _probe_version(["aiken", "--version"])
    params = fee.load_parameters(HERE / "protocol-parameters.json")
    pluc_exists = Path(real).is_file()
    git_head = _probe_version(["git", "-C", str(REPO), "rev-parse", "HEAD"])
    env = {
        "pluc_path": real,
        "pluc_exists": pluc_exists,
        "pluc_version": version.splitlines()[0] if version else "",
        "pluc_sha256": ev.sha256_file(Path(real)) if pluc_exists else "",
        "pluc_pinned_store": PINNED_PLUC_STORE in real,
        "pluc_rev": PINNED_PLUC_REV,
        "aiken": aiken,
        "host": f"{platform.system()} {platform.machine()} {platform.release()}",
        "cpus": os.cpu_count(),
        "loadavg_start": [round(x, 1) for x in os.getloadavg()],
        "git_head": git_head.splitlines()[0] if git_head else "",
        "params": {k: (str(v) if not isinstance(v, str) else v) for k, v in params.items()},
    }
    if level is not None:
        # Only when explicitly selected: default env is unchanged.
        env["opt_level"] = level
        env["opt_level_applies_to"] = list(CABOL_FAMILY_KEYS)
    if level is not None or mode == "unchecked":
        env["cabol_family_compile_command"] = cabol_family_compile_command(level, mode)
    if mode == "unchecked":
        # Only when explicitly selected: checked env is unchanged.
        env["check_mode"] = mode
        env["check_mode_applies_to"] = list(CABOL_FAMILY_KEYS)
        env["unchecked_classes"] = list(UNCHECKED_CLASSES)
        env["unchecked_flag"] = UNCHECKED_FLAG
    return env


def fmt(n) -> str:
    return "-" if n is None else f"{n:,}"


def conformance(cell: Cell) -> tuple[int, int]:
    return sum(r["ok"] for r in cell.results), len(cell.results)


# Statuses --allow-partial tolerates: the cell was not measured, but the
# run is explicitly partial. Wrong verdicts and measure-errors are never
# tolerated, in either mode.
PARTIAL_OK_STATUSES = frozenset(
    {"not-built", "missing-source", "compile-error", "not-expressible"})


def cell_failures(cells: list, allow_partial: bool = False) -> list:
    """Human-readable reasons this run must fail ([] = pass).

    Strict (default): every selected cell must be `ok` with a nonempty,
    fully matching battery. Partial: missing/unbuilt cells are tolerated
    (they are still reported), but wrong verdicts, an empty battery, and
    measurement/setup errors still fail.
    """
    reasons = []
    for c in cells:
        where = f"{c.lang}/{c.workload}"
        if c.status == "measure-error":
            reasons.append(f"{where}: measure-error — {c.note[:200]}")
        elif c.status != "ok":
            if not (allow_partial and c.status in PARTIAL_OK_STATUSES):
                reasons.append(f"{where}: {c.status}" + (f" — {c.note[:200]}" if c.note else ""))
        else:
            ok, tot = conformance(c)
            if tot == 0:
                reasons.append(f"{where}: no vectors measured (empty denominator)")
            elif ok != tot:
                bad = ", ".join(r["name"] for r in c.results if not r["ok"])
                reasons.append(f"{where}: wrong verdicts ({ok}/{tot}): {bad}")
    return reasons


def exit_code(cells: list, allow_partial: bool = False) -> int:
    return 1 if cell_failures(cells, allow_partial=allow_partial) else 0


def build_report(cells: list, env: dict, runs: int, bin_dir=None, opt_level=None,
                 check_mode="checked") -> str:
    level = validate_opt_level(opt_level)
    if level is None and env:
        level = validate_opt_level(env.get("opt_level"))
    mode = validate_check_mode(check_mode)
    if mode == "checked" and env and env.get("check_mode") == "unchecked":
        mode = "unchecked"
    by = {(c.lang, c.workload): c for c in cells}
    langs = [l for l in LANGS if any(c.lang == l.key for c in cells)]
    out = []
    w = out.append

    w("# v3-bench results\n")
    w("Generated by `comparison/v3-bench/run_bench.py --report`. Every number below was "
      "measured by that script in one run; nothing is estimated or copied from another tool.\n")
    w("## Environment\n")
    w(f"- Repo HEAD: `{env['git_head']}`")
    w(f"- Host: {env['host']}")
    w(f"- Evaluator: `{env['pluc_version']}` — `{env['pluc_path']}`")
    w(f"  - sha256 `{env['pluc_sha256']}`")
    w(f"  - pinned store path `{PINNED_PLUC_STORE}`: **{'yes' if env['pluc_pinned_store'] else 'NO'}** "
      f"(root `flake.lock` input `pluc` rev `{PINNED_PLUC_REV}`)")
    w(f"- Aiken: `{env['aiken']}` (`aiken build -t silent`: traces off)")
    if env.get("pebble"):
        w(f"- Pebble: `{' '.join(env['pebble'].split())}` (traces off)")
    w("- Cost model: pluc's built-in Plutus V3 model (the 350-entry V3 parameter array; "
      "see `scripts/cost/costmodel.py`). Invocation: `pluc --costs-stdout SCRIPT.uplc --arg '(con data (…))'` "
      "(one ScriptContext argument; budget = CPU + memory units pluc prints).")
    p = env["params"]
    w(f"- Fee score parameters: `{Path(p['path']).name}` sha256 `{p['sha256'][:16]}…` — "
      f"txFeePerByte {p['txFeePerByte']}, priceMemory {p['priceMemory']}, priceSteps {p['priceSteps']}")
    if level is not None:
        w(f"- Sibling compilers: explicitly selected `-O{level}` for the CABOL family "
          f"({', '.join(CABOL_FAMILY_KEYS)}; `--opt-level {level}`, "
          f"`{cabol_family_compile_command(level, mode)}`), other languages unaffected, "
          + (f"static release binaries from `{bin_dir}` (`nix build .#cabol-static`)."
             if bin_dir else "executables from the repo's `dune build`."))
    else:
        w("- Sibling compilers: default `-O3` "
          f"(`{cabol_family_compile_command(level, mode)}`), "
          + (f"static release binaries from `{bin_dir}` (`nix build .#cabol-static`)."
             if bin_dir else "executables from the repo's `dune build`."))
    if mode == "unchecked":
        w(f"- Check mode: **unchecked** for the CABOL family only "
          f"(`{UNCHECKED_FLAG}`, all nine classes); external compilers unchanged.\n")
    w(f"- Compiler wall time: {runs} runs per cell, cold process each run.")
    w(f"- Host load (1/5/15 min) at start: {env['loadavg_start']}, at end: {env.get('loadavg_end')}, "
      f"{env['cpus']} CPUs. Other jobs share this host; §5 timings are indicative only "
      "when the load exceeds the CPU count.\n")

    w("## 1. Verdict conformance (accept/reject battery)\n")
    w("Each cell is `matched / total` vectors from `vectors.py`. Costs are only comparable "
      "when every language agrees on the verdicts; a cell below its total is marked ✗ and "
      "its mismatching vectors are listed in §6.\n")
    w("| Workload | " + " | ".join(l.label for l in langs) + " |")
    w("|---|" + "---|" * len(langs))
    for wk in WORKLOADS:
        row = [TITLES[wk]]
        for l in langs:
            c = by.get((l.key, wk))
            if c is None:
                row.append("-")
            elif c.status != "ok":
                row.append(f"**{c.status}**")
            else:
                ok, tot = conformance(c)
                row.append(f"{ok}/{tot}" + ("" if ok == tot else " ✗"))
        w("| " + " | ".join(row) + " |")
    w("")

    w("## 2. Script size (on-chain bytes)\n")
    w("Flat = pluc `--output-format flat` of the compiled program; Witness = Flat wrapped "
      "twice in CBOR bytestrings (CIP-57 `compiledCode`). Both measured with pluc's encoder "
      "for every language, so the encoder is held constant.\n")
    w("| Workload | Metric | " + " | ".join(l.label for l in langs) + " |")
    w("|---|---|" + "---|" * len(langs))
    for wk in WORKLOADS:
        for metric, attr in (("Flat bytes", "flat_bytes"), ("Witness (double CBOR) bytes", "witness_bytes")):
            row = [TITLES[wk], metric]
            for l in langs:
                c = by.get((l.key, wk))
                row.append(fmt(getattr(c, attr)) if c and c.status == "ok" else "-")
            w("| " + " | ".join(row) + " |")
    aik = [by[("aiken", wk)] for wk in WORKLOADS if ("aiken", wk) in by and by[("aiken", wk)].status == "ok"]
    if aik:
        w("\nAiken's own `compiledCode` (its encoder, double CBOR): "
          + ", ".join(f"{TITLES[c.workload]} {c.native_witness_bytes:,} B" for c in aik) + ".\n")

    w("## 3. Execution cost per accept scenario (CPU / memory units)\n")
    w("Rejecting scripts end in an error term; pluc prints no budget for a failed run, so "
      "reject scenarios are verdict-only (§1). Cells show `cpu / mem`; ✗ = this language's "
      "verdict did not match the expectation for that vector (cost not comparable).\n")
    for wk in WORKLOADS:
        wcells = [by.get((l.key, wk)) for l in langs]
        names = [r["name"] for c in wcells if c and c.status == "ok" for r in c.results if r["expected"] == "accept"]
        names = list(dict.fromkeys(names))
        if not names:
            continue
        w(f"### {TITLES[wk]}\n")
        w("| Scenario | " + " | ".join(l.label for l in langs) + " |")
        w("|---|" + "---|" * len(langs))
        for nm in names:
            row = [nm]
            for l, c in zip(langs, wcells):
                if c is None or c.status != "ok":
                    row.append("-")
                    continue
                r = next((x for x in c.results if x["name"] == nm), None)
                if r is None:
                    row.append("-")
                elif not r["ok"]:
                    row.append("✗")
                else:
                    row.append(f"{fmt(r['cpu'])} / {fmt(r['memory'])}")
            w("| " + " | ".join(row) + " |")
        w("")

    w("## 4. Totals and derived fee score\n")
    w("Sum of CPU and memory over the accept scenarios (only for languages that match every "
      "vector), plus a derived per-script fee score "
      "`witness_bytes*txFeePerByte + mem*priceMemory + cpu*priceSteps` for the **first** "
      "accept scenario of each workload (a score, not a full transaction fee).\n")
    w("| Workload | Metric | " + " | ".join(l.label for l in langs) + " |")
    w("|---|---|" + "---|" * len(langs))
    for wk in WORKLOADS:
        rows = {"Σ CPU": [], "Σ memory": [], "Fee score (first accept), lovelace": []}
        for l in langs:
            c = by.get((l.key, wk))
            if c is None or c.status != "ok" or conformance(c)[0] != conformance(c)[1]:
                for k in rows:
                    rows[k].append("-")
                continue
            acc = [r for r in c.results if r["expected"] == "accept"]
            rows["Σ CPU"].append(fmt(sum(r["cpu"] for r in acc)))
            rows["Σ memory"].append(fmt(sum(r["memory"] for r in acc)))
            first = acc[0]
            rows["Fee score (first accept), lovelace"].append(
                fee.fee_lovelace(size_bytes=c.witness_bytes, memory=first["memory"], cpu=first["cpu"],
                                 per_byte=p["txFeePerByte"], price_memory=p["priceMemory"],
                                 price_steps=p["priceSteps"]))
        for k, vals in rows.items():
            w(f"| {TITLES[wk]} | {k} | " + " | ".join(vals) + " |")
    w("")

    w("## 5. Compiler wall-time latency (separate metric — not on-chain)\n")
    w(f"Median / min seconds over {runs} cold runs of the compile command. "
      "Aiken = `aiken build -t silent` of a one-validator project (stdlib type-check "
      f"included, dependencies pre-fetched). CABOL-family = `{cabol_family_compile_command(level, mode)}`. "
      "Pebble = `pebble export` + canonical pretty. Prebuilt-UPLC languages "
      "(Plinth/Moist/Scalus/Plutarch), when built, are their build-script compile times.\n")
    w("| Workload | " + " | ".join(l.label for l in langs) + " |")
    w("|---|" + "---|" * len(langs))
    for wk in WORKLOADS:
        row = [TITLES[wk]]
        for l in langs:
            c = by.get((l.key, wk))
            if c is None or not c.compile_s:
                row.append("-")
            else:
                row.append(f"{statistics.median(c.compile_s):.2f} / {min(c.compile_s):.2f}")
        w("| " + " | ".join(row) + " |")
    w("")

    w("## 6. Build status and verdict mismatches\n")
    problems = False
    seen: set = set()
    for c in cells:
        label = LANG_BY_KEY[c.lang].label
        if c.status == "not-built":
            problems = True
            if (c.lang, "not-built") in seen:
                continue
            seen.add((c.lang, "not-built"))
            names = ", ".join(TITLES[x.workload] for x in cells if x.lang == c.lang and x.status == c.status)
            w(f"- **{label}** ({names}): not-built. Status file, verbatim:\n")
            w("```text\n" + c.note + "\n```")
            continue
        if c.status != "ok":
            problems = True
            note = c.note.replace("\n", " ")[:700]
            w(f"- **{label} / {TITLES[c.workload]}**: {c.status} — {note}")
            continue
        bad = [r for r in c.results if not r["ok"]]
        if bad:
            problems = True
            w(f"- **{label} / {TITLES[c.workload]}**: {len(bad)} vector(s) disagree with the battery:")
            for r in bad:
                w(f"  - `{r['name']}` expected {r['expected']}, pluc {r['verdict']}"
                  + (f" ({r['reject_kind']})" if r["reject_kind"] else "")
                  + (f" — {r['diagnostic']}" if r["verdict"] == "error" else ""))
    if not problems:
        w("None: every built contract matched every vector.")
    w("")
    w("## 7. Reading these numbers (caveats)\n")
    w("- **Same verdicts, not same safety checks.** The battery pins the verdicts of the "
      "semantic rules in `vectors.py`. The CABOL-family frontends additionally enforce strict "
      "shape checks the Aiken contracts do not (e.g. exact Constr arity of datum/redeemer, "
      "28-byte key and policy lengths, `Maybe` datum handling). Those checks are not in the "
      "battery, so part of the size/CPU gap to Aiken buys stricter decoding, not extra rules "
      "measured here.")
    w("- **Idiomatic, not golfed.** Each contract was written the way a developer in that language "
      "would write it, by coding agents working from one brief (`vectors.py`); none was hand-tuned for size or CPU. A "
      "different author could move any single number.")
    w("- **Single evaluator.** Every language, Aiken included, is evaluated by the same pluc "
      "build. Aiken's own `aiken uplc eval` was not used, so differences between evaluators "
      "do not enter these tables.")
    w("- **Reject cost.** pluc prints no budget when a script fails, so rejecting paths "
      "(which cost real fees on chain only when the node pre-validates) are verdict-only.")
    w("- **Wall time** is a different metric from on-chain cost and is affected by host "
      "load (§Environment); Aiken's figure includes type-checking against its stdlib, the "
      "CABOL-family figure is one frontend process.")
    not_done = sorted({LANG_BY_KEY[c.lang].label for c in cells if c.status != "ok"})
    if not_done:
        w(f"- **Not measured:** {', '.join(not_done)} (see §6 for the exact reason). "
          "No number for them appears anywhere in this file.\n")
    w("## 8. Artifact hashes (sha256 of the textual UPLC measured)\n")
    w("| Language | Workload | sha256 |")
    w("|---|---|---|")
    for c in cells:
        if c.uplc_sha256:
            w(f"| {LANG_BY_KEY[c.lang].label} | {TITLES[c.workload]} | `{c.uplc_sha256[:16]}…` |")
    w("")
    return "\n".join(out)


# --------------------------------------------------------------------- main
def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--lang", action="append", choices=[l.key for l in LANGS])
    ap.add_argument("--workload", action="append", choices=WORKLOADS)
    ap.add_argument("--runs", type=int, default=5, help="compile runs per cell (wall time)")
    ap.add_argument("--bin-dir", type=Path, help="directory of release binaries (cabol pascard …)")
    ap.add_argument("--opt-level", type=int, choices=[1, 3], default=None, metavar="{1,3}",
                    help="CABOL-family optimization level (cabol, pascard, adabasic, karda, "
                         "cardalog): passed as `-O LEVEL` to their compile commands only; "
                         "all other languages are unaffected. Default: unset, no `-O` flag "
                         "is passed (compiler default, currently O3). When set, the level, "
                         "the languages it applies to, and the family compile command are "
                         "recorded in results.json env and per-cell compile_command.")
    ap.add_argument("--check-mode", choices=["checked", "unchecked"], default="checked",
                    help="CABOL-family check policy: `checked` (default) passes no flag; "
                         "`unchecked` appends the full nine-class "
                         "`--unchecked=ledger-context,fault-guards,purpose,payload-shape,"
                         "purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds` "
                         "to every CABOL-family compile command only (all other languages "
                         "unaffected) and records check_mode plus the exact compile_command "
                         "in results.json env and per-cell.")
    ap.add_argument("--unchecked", action="store_const", const="unchecked",
                    dest="check_mode",
                    help="convenience flag: shorthand for --check-mode unchecked")
    ap.add_argument("--pluc", default="pluc")
    ap.add_argument("--allow-unpinned-pluc", action="store_true")
    ap.add_argument("--workers", type=int, default=4)
    ap.add_argument("--out", type=Path, default=HERE / "out")
    ap.add_argument("--report", action="store_true", help="write RESULTS.md")
    ap.add_argument("--allow-partial", action="store_true",
                    help="tolerate missing/unbuilt selected cells (still reported); "
                         "wrong verdicts and setup failures still exit nonzero. "
                         "Default is strict: any missing selected cell exits 1.")
    ap.add_argument("--results-json", type=Path, default=HERE / "results" / "results.json",
                    help="where to write results.json (default: results/results.json)")
    ap.add_argument("--report-out", type=Path, default=HERE / "RESULTS.md",
                    help="where to write the report with --report (default: RESULTS.md)")
    args = ap.parse_args()

    env = env_info(args.pluc, opt_level=args.opt_level, check_mode=args.check_mode)
    if not env.get("pluc_exists"):
        print(f"refusing: pluc {args.pluc} not found (resolved: {env['pluc_path']}); "
              "run inside `nix develop` so the pinned pluc is on PATH",
              file=sys.stderr)
        return 2
    if not env["pluc_pinned_store"] and not args.allow_unpinned_pluc:
        print(f"refusing: pluc {env['pluc_path']} is not the pinned {PINNED_PLUC_STORE}; "
              "run inside `nix develop` (root or comparison/v3-bench) or pass --allow-unpinned-pluc",
              file=sys.stderr)
        return 2
    args.out.mkdir(parents=True, exist_ok=True)

    langs = [LANG_BY_KEY[k] for k in (args.lang or [l.key for l in LANGS])]
    try:
        verify_compilers({lang.key for lang in langs}, env)
    except ValueError as err:
        print(f"refusing: {err}", file=sys.stderr)
        return 2
    workloads = args.workload or WORKLOADS
    cells = []
    for lang in langs:
        for wk in workloads:
            if lang.key == "aiken":
                cell = compile_aiken(wk, args.out, args.runs)
            elif lang.key == "pebble":
                cell = compile_pebble(wk, args.out, args.runs)
            elif lang.key == "plinth":
                cell = load_plinth(wk, args.out)
            elif lang.key in PREBUILT_LANGS:
                cell = load_prebuilt(lang.key, wk)
            else:
                cell = compile_sibling(lang, wk, args.out, args.runs, args.bin_dir,
                                       opt_level=args.opt_level
                                       if lang.key in CABOL_FAMILY_KEYS else None,
                                       check_mode=args.check_mode
                                       if lang.key in CABOL_FAMILY_KEYS else "checked")
            if cell.status == "ok":
                try:
                    measure(cell, args.pluc, args.workers)
                except Exception as e:  # evaluator/setup failure: fail, don't traceback past reporting
                    cell.status, cell.note = "measure-error", f"{type(e).__name__}: {e}"
                    cell.results = []
                else:
                    ok, tot = conformance(cell)
                    print(f"{lang.key:9} {wk:8} flat={cell.flat_bytes} verdicts={ok}/{tot}", flush=True)
            if cell.status != "ok":
                print(f"{lang.key:9} {wk:8} {cell.status}: {cell.note[:120]}", flush=True)
            cells.append(cell)

    env["loadavg_end"] = [round(x, 1) for x in os.getloadavg()]
    args.results_json.parent.mkdir(parents=True, exist_ok=True)
    args.results_json.write_text(json.dumps(
        {"env": env, "cells": [c.__dict__ for c in cells]}, indent=1, default=str))
    if args.report:
        args.report_out.write_text(build_report(cells, env, args.runs, args.bin_dir,
                                                opt_level=args.opt_level,
                                                check_mode=args.check_mode))
        print(f"wrote {args.report_out}")
    reasons = cell_failures(cells, allow_partial=args.allow_partial)
    for r in reasons:
        print(f"FAIL: {r}", file=sys.stderr)
    if reasons and args.allow_partial:
        print("note: --allow-partial tolerates missing cells only; the failures above are not tolerated",
              file=sys.stderr)
    return 1 if reasons else 0


if __name__ == "__main__":
    sys.exit(main())
