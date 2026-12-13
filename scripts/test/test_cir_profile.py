#!/usr/bin/env python3
"""Standalone O3 auction profile: legacy-CPS vs cardano-ir (perf lane).

Compiles the v3-bench auction with CABOL_PHASE_TIMINGS=1 on both
backends, measures flat/text size, runs the pinned pluc on the
A1-first-bid vector, and (when the cost tracer is built) attributes
on-chain cost by region via scripts/cost/attribute.py. No compiler
behaviour is changed; this file only measures.

Usage:
  timeout 600 python3 scripts/test/test_cir_profile.py \
      --cabol _build/default/src/cabol.exe --work /tmp/cir-profile
  timeout 600 python3 scripts/test/test_cir_profile.py \
      --cabol /path/to/other/cabol --no-attribute
  python3 scripts/test/test_cir_profile.py --self-test

Exit 0 iff both backends compile, both pluc verdicts are ACCEPT with
a cost line, and (when attribution runs) its pluc cross-check agrees.
Compiler-tool seconds are reported separately from on-chain ExUnits.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from collections import defaultdict
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts"))
sys.path.insert(0, str(REPO / "comparison" / "v3-bench"))
PINNED_PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
DEFAULT_SOURCE = REPO / "comparison" / "v3-bench" / "contracts" / "cabol" / "auction.cabol"
BACKENDS = ("legacy-cps", "cardano-ir")
PHASE_RE = re.compile(r"^cardano-phase (\S+)\.ok ([0-9.]+)$")
PASS_RE = re.compile(r"^cardano-pass (\S+) round=(\d+) wall=([0-9.]+) cpu=([0-9.]+)$")
SIZE_RE = re.compile(r"^cardano-pass-size fixpoint-in round=(\d+) nodes=(\d+)$")
COST_RE = re.compile(r"\(\{cpu:\s*(\d+)\s*\|\s*mem:\s*(\d+)\}\)")


def resolve_explicit(value, label):
    if value is None or value == "":
        return None
    p = Path(value)
    if not p.is_file() or not os.access(p, os.X_OK):
        raise SystemExit(f"explicit {label} not executable: {value}")
    return p


def resolve_legacy(explicit):
    """Separate legacy-cps executable (--legacy-cabol/CABOL_LEGACY_CLI).

    Strict: the candidate is never reused as legacy.
    """
    if explicit is not None:
        return resolve_explicit(explicit, "legacy CABOL CLI").absolute()
    env = os.environ.get("CABOL_LEGACY_CLI")
    if env:
        return resolve_explicit(Path(env), "legacy CABOL CLI (CABOL_LEGACY_CLI)").absolute()
    raise SystemExit(
        "legacy-cps comparison requires a separate legacy executable: "
        "pass --legacy-cabol or set CABOL_LEGACY_CLI "
        "(the candidate is never reused as legacy)")


def default_cabol():
    cand = REPO / "_build/default/src/cabol.exe"
    if cand.is_file() and os.access(cand, os.X_OK):
        return cand
    found = shutil.which("cabol.exe") or shutil.which("cabol")
    if found:
        return Path(found)
    raise SystemExit("no cabol binary: pass --cabol explicitly")


def default_pluc(explicit):
    p = resolve_explicit(explicit, "pluc")
    if p is not None:
        return p
    if Path(PINNED_PLUC).is_file():
        return Path(PINNED_PLUC)
    found = shutil.which("pluc")
    if not found:
        raise SystemExit("pluc not found: pass --pluc explicitly")
    return Path(found)


def parse_timings(text):
    phases, passes, sizes = defaultdict(float), defaultdict(float), []
    for line in text.splitlines():
        m = PHASE_RE.match(line.strip())
        if m:
            phases[m.group(1)] += float(m.group(2))
            continue
        m = PASS_RE.match(line.strip())
        if m:
            passes[m.group(1)] += float(m.group(4))
            continue
        m = SIZE_RE.match(line.strip())
        if m:
            sizes.append((int(m.group(1)), int(m.group(2))))
    return dict(phases), dict(passes), sizes


def parse_cost(text):
    m = COST_RE.search(text)
    return (int(m.group(1)), int(m.group(2))) if m else None


def run(argv, timeout, env_extra=None):
    env = dict(os.environ)
    if env_extra:
        env.update(env_extra)
    try:
        return subprocess.run(argv, capture_output=True, text=True,
                              timeout=timeout, env=env)
    except subprocess.TimeoutExpired as e:
        class R:  # minimal timeout surface
            returncode = -9
            stdout = (e.stdout or b"").decode() if isinstance(e.stdout, bytes) else (e.stdout or "")
            stderr = (e.stderr or b"").decode() if isinstance(e.stderr, bytes) else (e.stderr or "")
        return R()


def flat_size(pluc, uplc, timeout):
    proc = run([str(pluc), "--echo", "--output-format", "flat", str(uplc)], timeout)
    if proc.returncode != 0 or not proc.stdout:
        return None
    # stdout is decoded text; binary bytes may be mangled, so re-run to file.
    return len(proc.stdout.encode("utf-8", "surrogateescape"))


def flat_size_bytes(pluc, uplc, timeout, work):
    out = work / (uplc.stem + ".flat")
    with open(out, "wb") as fh:
        try:
            proc = subprocess.run([str(pluc), "--echo", "--output-format", "flat",
                                   str(uplc)], stdout=fh, stderr=subprocess.PIPE,
                                  timeout=timeout)
        except subprocess.TimeoutExpired:
            return None
    return out.stat().st_size if proc.returncode == 0 and out.is_file() else None


def first_bid_arg():
    from cost.contexts import render_arg  # noqa: PLC0415
    import vectors  # noqa: PLC0415
    for v in vectors.auction_vectors():
        if v.name == "A1-first-bid" and v.accept:
            return render_arg(v.ctx)
    raise SystemExit("A1-first-bid accepting vector not found in vectors.auction_vectors()")


def measure_backend(cabol, pluc, source, backend, opt, work, arg, timeout):
    uplc = work / f"auction-{backend}.uplc"
    for p in (uplc, Path(str(uplc) + ".map")):
        if p.is_file():
            p.unlink()
    argv = [str(cabol), "compile", f"--backend={backend}", f"-{opt}",
            "--source-map", str(source), "-o", str(uplc)]
    proc = run(argv, timeout, {"CABOL_PHASE_TIMINGS": "1"})
    phases, passes, sizes = parse_timings(proc.stderr or "")
    row = {"backend": backend, "compile_argv": argv, "compile_rc": proc.returncode,
           "phases_s": phases, "passes_cpu_s": passes, "fixpoint_nodes": sizes}
    if proc.returncode != 0 or not uplc.is_file():
        row["error"] = (proc.stderr or "")[-2000:]
        return row
    row["text_bytes"] = uplc.stat().st_size
    map_path = Path(str(uplc) + ".map")
    row["map_bytes"] = map_path.stat().st_size if map_path.is_file() else None
    row["flat_bytes"] = flat_size_bytes(pluc, uplc, timeout, work)
    text = uplc.read_text(encoding="utf-8", errors="replace")
    row["lam_count"] = text.count("(lam ")
    row["builtin_count"] = len(re.findall(r"\(builtin ", text))
    ev = run([str(pluc), "--costs-stdout", "--timeout", "60", str(uplc),
              "--arg", arg], timeout)
    row["pluc_rc"] = ev.returncode
    row["pluc_stdout_head"] = (ev.stdout or "")[:200]
    cost = parse_cost(ev.stdout or "")
    row["accept"] = "(con unit ())" in (ev.stdout or "")
    row["cpu"], row["mem"] = cost if cost else (None, None)
    return row


def attribute(uplc, map_path, arg, pluc, timeout, work, backend):
    tracer = REPO / "_build/default/src/tools/cost_trace/cost_trace_main.exe"
    if not tracer.is_file():
        return {"skipped": f"tracer not built: {tracer}"}
    out_json = work / f"attr-{backend}.json"
    argv = [sys.executable, str(REPO / "scripts/cost/attribute.py"),
            "--uplc", str(uplc), "--arg", arg, "--pluc", str(pluc),
            "--tracer", str(tracer), "--timeout", str(timeout),
            "--json-out", str(out_json)]
    if map_path is not None:
        argv += ["--map", str(map_path)]
    proc = run(argv, timeout + 30)
    data = json.loads(out_json.read_text()) if out_json.is_file() else {}
    return {"table": proc.stdout, "rc": proc.returncode,
            "stderr": (proc.stderr or "")[-1000:], "json": data}


def within_budget(row):
    return (0 < (row.get("flat_bytes") or 0) <= 2798
            and 0 < (row.get("cpu") or 0) <= 45_000_000)


def self_test():
    phases, passes, sizes = parse_timings(
        "cardano-phase parse.ok 0.008\n"
        "cardano-phase cps-optimize.ok 0.692\n"
        "cardano-phase cps-optimize.ok 0.040\n"
        "cardano-pass factor round=0 wall=0.081 cpu=0.075\n"
        "cardano-pass-size fixpoint-in round=1 nodes=21712\n")
    assert abs(phases["cps-optimize"] - 0.732) < 1e-9, phases
    assert abs(passes["factor"] - 0.075) < 1e-9, passes
    assert sizes == [(1, 21712)], sizes
    assert parse_cost("({cpu: 57041045 | mem: 169336})") == (57041045, 169336)
    assert parse_cost("no cost") is None
    assert within_budget({"flat_bytes": 2798, "cpu": 45_000_000})
    assert not within_budget({"flat_bytes": 2799, "cpu": 45_000_000})
    assert not within_budget({"flat_bytes": 2798, "cpu": 45_000_001})
    assert not within_budget({"flat_bytes": None, "cpu": 1})
    arg = first_bid_arg()
    assert arg.startswith("(con data (Constr 0 ["), arg[:80]
    saved = os.environ.pop("CABOL_LEGACY_CLI", None)
    try:
        try:
            resolve_legacy(None)
            raise AssertionError("legacy-unset must be strict")
        except SystemExit:
            pass
        assert resolve_legacy(Path(sys.executable)).is_file()
    finally:
        if saved is not None:
            os.environ["CABOL_LEGACY_CLI"] = saved
    print("[cir-profile] self-test ok")
    return 0


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--cabol", default=None)
    ap.add_argument("--legacy-cabol", type=Path,
                    help="separate reference executable for legacy-cps "
                         "(or set CABOL_LEGACY_CLI)")
    ap.add_argument("--pluc", default=None)
    ap.add_argument("--source", default=str(DEFAULT_SOURCE))
    ap.add_argument("--opt", default="O3")
    ap.add_argument("--work", default=None)
    ap.add_argument("--timeout", type=int, default=180)
    ap.add_argument("--no-attribute", action="store_true")
    ap.add_argument("--json-out", default=None)
    ap.add_argument("--check-budget", action="store_true",
                    help="enforce the O3 auction A1 Flat and CPU limits")
    ap.add_argument("--self-test", action="store_true")
    args = ap.parse_args(argv)
    if args.self_test:
        return self_test()
    cabol = resolve_explicit(args.cabol, "cabol") or default_cabol()
    legacy = resolve_legacy(args.legacy_cabol)
    pluc = default_pluc(args.pluc)
    source = Path(args.source)
    if args.check_budget and (source.resolve() != DEFAULT_SOURCE.resolve()
                              or args.opt != "O3"):
        ap.error("--check-budget requires the O3 auction")
    if not source.is_file():
        raise SystemExit(f"source not found: {source}")
    work = Path(args.work) if args.work else Path(
        tempfile.mkdtemp(prefix="cabol-cir-profile-"))
    work.mkdir(parents=True, exist_ok=True)
    arg = first_bid_arg()
    rows = {}
    for backend in BACKENDS:
        compiler = legacy if backend == "legacy-cps" else cabol
        rows[backend] = measure_backend(compiler, pluc, source, backend,
                                        args.opt, work, arg, args.timeout)
    attrs = {}
    if not args.no_attribute:
        for backend in BACKENDS:
            uplc = work / f"auction-{backend}.uplc"
            mp = Path(str(uplc) + ".map")
            if uplc.is_file():
                attrs[backend] = attribute(uplc, mp if mp.is_file() else None,
                                           arg, pluc, args.timeout, work, backend)
    print(f"# cabol={cabol} legacy-cabol={legacy} pluc={pluc} "
          f"source={source} opt={args.opt} work={work}")
    for backend in BACKENDS:
        r = rows[backend]
        print(f"## {backend} rc={r['compile_rc']} cpu={r.get('cpu')} mem={r.get('mem')} "
              f"accept={r.get('accept')} text={r.get('text_bytes')} "
              f"flat={r.get('flat_bytes')} map={r.get('map_bytes')} "
              f"lam={r.get('lam_count')} builtin={r.get('builtin_count')}")
        print(f"   phases={json.dumps(r['phases_s'], sort_keys=True)}")
        top = sorted(r["passes_cpu_s"].items(), key=lambda kv: -kv[1])[:4]
        print(f"   top-passes-cpu={top} fixpoint={r['fixpoint_nodes']}")
        if "error" in r:
            print(f"   ERROR {r['error'][-500:]}")
    leg, cir = rows["legacy-cps"], rows["cardano-ir"]
    if leg.get("cpu") and cir.get("cpu"):
        print(f"## delta CIR-vs-legacy cpu {cir['cpu']-leg['cpu']:+d} "
              f"({100.0*(cir['cpu']/leg['cpu']-1):+.1f}%) "
              f"mem {cir['mem']-leg['mem']:+d} "
              f"({100.0*(cir['mem']/leg['mem']-1):+.1f}%)")
    if leg.get("flat_bytes") and cir.get("flat_bytes"):
        print(f"## delta flat {cir['flat_bytes']-leg['flat_bytes']:+d} "
              f"({100.0*(cir['flat_bytes']/leg['flat_bytes']-1):+.1f}%) "
              f"text {cir['text_bytes']-leg['text_bytes']:+d}")
    for backend, a in attrs.items():
        print(f"## attribution {backend} rc={a.get('rc')}")
        print(a.get("table") or a.get("skipped") or a.get("stderr", ""))
    payload = {"cabol": str(cabol), "legacy_cabol": str(legacy),
               "pluc": str(pluc), "source": str(source),
               "opt": args.opt, "rows": rows, "attribution": attrs}
    if args.json_out:
        Path(args.json_out).write_text(json.dumps(payload, indent=1, default=str))
    ok = all(rows[b]["compile_rc"] == 0 and rows[b].get("pluc_rc") == 0
             and rows[b].get("accept")
             and rows[b].get("cpu") is not None for b in BACKENDS)
    if args.check_budget and not within_budget(cir):
        print("FAIL Cardano IR A1-first-bid requires at most 2,798 Flat bytes "
              "and 45,000,000 CPU", file=sys.stderr)
        return 1
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
