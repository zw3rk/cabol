#!/usr/bin/env python3
"""Executable CABOL legacy-CPS vs --backend=cardano-ir parity gate (review #10).

The OCaml compile-level sweep (test/equivalence/test_cabol_cir_diff.ml)
cannot by itself prove the two generated validators agree: it never
runs them. This gate compiles every program through the public CLI on
BOTH routes, executes the generated UPLC with the pinned pluc on the
existing wire batteries, and compares verdicts three ways per case:

  * legacy-CPS verdict vs the recorded oracle (battery expect_cabol,
    or the v3-bench vector's accept flag),
  * cardano-ir verdict vs the recorded oracle,
  * cardano-ir verdict vs legacy-CPS verdict.

Outcome categories are kept distinct and none is silently absorbed:

  compare            both routes compiled; verdicts compared
  compile_fallback   cardano-ir refused with CBL-CIR-FALLBACK only
                     (excluded from the runtime denominator, counted)
  compile_error      any other compile failure (incl. a fallback
                     diagnostic wrapping an internal CIR-E-* validation
                     failure) -- gate failure
  evaluator_error    pluc exit other than 0 (accept) / 6 (reject)
                     on a compiled script -- gate failure
  timeout            compile or evaluation timeout -- gate failure
  gap_absent         corpus unit with no registered battery, or a
                     missing source/params artifact -- reported by
                     unit id, never counted as compared coverage
  mismatch           a verdict disagreement above -- gate failure,
                     reported with unit, level, battery/case id

Exit status is nonzero on any mismatch, compile_error,
evaluator_error or timeout, and on an empty comparison denominator.
Known wrong accepts in the opt-in backend therefore fail this gate
loudly instead of passing silently; a clean run means zero
divergences over the compared denominator, not "no failures seen".

Usage (full corpus verdict gate; separate from `dune runtest` because
some corpus units compile slowly, e.g. CU-132):

  timeout 3600 python3 scripts/test/test_cabol_cir_parity.py \
      --cabol _build/default/src/cabol.exe

Focused runs:

  python3 scripts/test/test_cabol_cir_parity.py --section bench
  python3 scripts/test/test_cabol_cir_parity.py --section corpus \
      --unit CU-154-plutus-apps-use-case-vesting
  python3 scripts/test/test_cabol_cir_parity.py --section contracts
  python3 scripts/test/test_cabol_cir_parity.py --self-test
"""

from __future__ import annotations

import argparse
import collections
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts"))
sys.path.insert(0, str(REPO / "scripts" / "cost"))
sys.path.insert(0, str(REPO / "comparison" / "v3-bench"))

import contexts as C  # noqa: E402
import cabol_corpus_batteries as B  # noqa: E402
import run_cabol_corpus_batteries as R  # noqa: E402

CORPUS = Path(R.CORPUS)
BENCH_DIR = REPO / "comparison" / "v3-bench" / "contracts" / "cabol"
CONTRACTS_DIR = REPO / "test" / "contracts"
COPYBOOKS = REPO / "copybooks"
FALLBACK_CODE = "CBL-CIR-FALLBACK"
WRAPPED_VALIDATION = "lowered IR failed Cardano_ir validation"


def resolve_pluc(explicit):
    for cand in (explicit, os.environ.get("CABOL_PLUC"),
                 shutil.which("pluc"), R.APPROVED_PLUC):
        if cand and Path(cand).is_file():
            return str(cand)
    return None


def resolve_cli(explicit):
    for cand in (explicit, os.environ.get("CABOL_CIR_CLI"),
                 REPO / "_build" / "default" / "src" / "cabol.exe"):
        if cand and Path(cand).is_file():
            return str(cand)
    return None


def run(cmd, timeout):
    try:
        p = subprocess.run(cmd, capture_output=True, text=True,
                           timeout=timeout)
        return p.returncode, p.stdout or "", p.stderr or ""
    except subprocess.TimeoutExpired as e:
        return None, "", f"timeout after {timeout}s: {e}"


def classify_compile(rc, stderr, uplc):
    """-> ok | compile_fallback | compile_error | timeout"""
    if rc is None:
        return "timeout"
    if rc != 0:
        # A fallback is explicit only: the fallback code appears and
        # the diagnostic does not wrap an internal validation failure
        # (review #10: CIR-E-TYPE wrapped as CBL-CIR-FALLBACK is a
        # compile error of the gate's subject, not a clean refusal).
        if FALLBACK_CODE in stderr and WRAPPED_VALIDATION not in stderr:
            return "compile_fallback"
        return "compile_error"
    if not (uplc.is_file() and uplc.stat().st_size > 0):
        return "compile_error"
    return "ok"


def classify_eval(rc):
    """-> ACCEPT | REJECT | evaluator_error | timeout"""
    if rc is None:
        return "timeout"
    if rc == 0:
        return "ACCEPT"
    if rc == 6:
        return "REJECT"
    return "evaluator_error"


def compile_route(cli, route, level, source, uplc, params, timeout):
    cmd = [cli, "compile", "-I", str(COPYBOOKS), "--backend=" + route]
    if level not in (None, "default"):
        cmd.append("-O" + level.lstrip("O"))
    cmd += [str(source), "-o", str(uplc)]
    if params is not None:
        cmd += ["--params", str(params)]
    rc, _out, err = run(cmd, timeout)
    return classify_compile(rc, err, uplc), err.strip().splitlines()[:1]


class Gate:
    def __init__(self):
        self.counts = collections.Counter()
        self.failures = []          # (category, where, detail)
        self.absent = []            # gap_absent unit ids
        self.compared = 0

    def fail(self, category, where, detail):
        self.failures.append((category, where, detail))

    def verdict_case(self, where, oracle, legacy, cir):
        """Record one compared case; oracle/legacy/cir in ACCEPT|REJECT."""
        self.compared += 1
        if legacy != oracle:
            self.fail("mismatch", where,
                      f"legacy={legacy} oracle={oracle}")
        if cir != oracle:
            self.fail("mismatch", where, f"cardano-ir={cir} oracle={oracle}")
        if cir != legacy:
            self.fail("mismatch", where, f"cardano-ir={cir} legacy={legacy}")

    def summary(self):
        lines = [f"[cabol-cir-parity] compared={self.compared} "
                 f"failures={len(self.failures)} "
                 f"gap_absent_units={len(self.absent)}"]
        for cat, n in sorted(self.counts.items()):
            lines.append(f"[cabol-cir-parity] {cat}={n}")
        for uid in self.absent:
            lines.append(f"[cabol-cir-parity] GAP-ABSENT {uid}")
        for cat, where, detail in self.failures:
            lines.append(f"[cabol-cir-parity] FAIL {cat} {where} :: {detail}")
        return "\n".join(lines)


def eval_script(pluc, uplc, arg, timeout):
    rc, _out, err = run([pluc, "--timeout", "60", str(uplc), "--arg", arg],
                        timeout)
    return classify_eval(rc), (err.strip().splitlines() or [""])[:1]


def compare_program(gate, cli, pluc, workdir, tag, source, cases, levels,
                    params, compile_timeout, eval_timeout):
    """cases: list of (case_id, arg, oracle_verdict)."""
    for level in levels:
        where0 = f"{tag}@{level}"
        compiled = {}
        for route in ("legacy-cps", "cardano-ir"):
            uplc = Path(workdir) / f"{where0}.{route}.uplc"
            uplc.parent.mkdir(parents=True, exist_ok=True)
            cls, first = compile_route(cli, route, level, source, uplc,
                                       params, compile_timeout)
            compiled[route] = (cls, uplc, first)
            if cls == "compile_fallback":
                gate.counts[f"compile_fallback:{route}"] += 1
            elif cls != "ok":
                gate.counts[f"{cls}:{route}"] += 1
                gate.fail(cls, where0,
                          f"{route}: {(first or [''])[0][:200]}")
        leg_cls, leg_uplc, _ = compiled["legacy-cps"]
        cir_cls, cir_uplc, _ = compiled["cardano-ir"]
        if leg_cls == "ok" and cir_cls == "compile_fallback":
            gate.counts["cir_fallback_excluded"] += len(cases)
            continue  # explicit refusal: excluded, counted, not compared
        if leg_cls != "ok" or cir_cls != "ok":
            # A route that should have produced a script did not.
            # (legacy compile_fallback never happens; counted above.)
            if leg_cls == "compile_fallback":
                gate.fail("compile_error", where0,
                          "legacy-cps produced CBL-CIR-FALLBACK")
            continue
        for case_id, arg, oracle in cases:
            where = f"{where0}/{case_id}"
            leg_v, _ = eval_script(pluc, leg_uplc, arg, eval_timeout)
            cir_v, _ = eval_script(pluc, cir_uplc, arg, eval_timeout)
            bad = False
            for route, v in (("legacy-cps", leg_v), ("cardano-ir", cir_v)):
                if v in ("evaluator_error", "timeout"):
                    gate.counts[f"{v}:{route}"] += 1
                    gate.fail(v, where, f"{route} verdict={v}")
                    bad = True
            if bad:
                continue
            gate.counts["compared"] += 1
            gate.verdict_case(where, oracle, leg_v, cir_v)


def section_bench(gate, cli, pluc, workdir, args):
    import vectors  # comparison/v3-bench/vectors.py
    workloads = sorted(vectors.WORKLOADS)
    for wl in workloads:
        source = BENCH_DIR / f"{wl}.cabol"
        if not source.is_file():
            gate.absent.append(f"bench:{wl} (source missing)")
            gate.fail("gap_absent", f"bench:{wl}", "source missing")
            continue
        cases = [(v.name, vectors.C.render_arg(v.ctx),
                  "ACCEPT" if v.accept else "REJECT")
                 for v in getattr(vectors, f"{wl}_vectors")()]
        compare_program(gate, cli, pluc, workdir, f"bench:{wl}", source,
                        cases, args.levels_bench, None,
                        args.compile_timeout, args.eval_timeout)


def corpus_units(args):
    if args.unit:
        wanted = set()
        for u in args.unit:
            wanted.update(x.strip() for x in u.split(",") if x.strip())
        return sorted(wanted)
    return sorted(B.BATTERIES)


def section_corpus(gate, cli, pluc, workdir, args):
    registered = set(B.BATTERIES)
    on_disk = {p.parent.name for p in CORPUS.glob("*/*.cabol")} \
        if CORPUS.is_dir() else set()
    for uid in sorted(on_disk - registered):
        gate.absent.append(f"{uid} (corpus source without battery)")
    for uid in corpus_units(args):
        where = f"corpus:{uid}"
        if uid not in registered:
            gate.absent.append(f"{uid} (no registered battery)")
            gate.fail("gap_absent", where, "no battery registered")
            continue
        source = CORPUS / uid / f"{uid}.cabol"
        if not source.is_file():
            gate.absent.append(f"{uid} (source missing)")
            gate.fail("gap_absent", where, "source missing")
            continue
        cases = [(r["battery"], C.render_arg(r["ctx"]), r["expect_cabol"])
                 for r in B.BATTERIES[uid]]
        compare_program(gate, cli, pluc, workdir, where, source, cases,
                        args.levels_corpus, R.params_sidecar(uid),
                        args.compile_timeout, args.eval_timeout)


def section_contracts(gate, cli, pluc, workdir, args):
    """Compile-only sweep (no oracle): classification must stay clean.

    cardano-ir refusal is only acceptable as an explicit fallback;
    any other compile error, a legacy failure the CIR route accepts,
    or a timeout is a gate failure. pluc is unused here.
    """
    files = sorted(CONTRACTS_DIR.rglob("*.cabol"))
    gate.counts["contracts_files"] += len(files)
    if not files:
        gate.fail("gap_absent", "contracts", "no .cabol files swept")
        return
    for source in files:
        tag = f"contracts:{source.relative_to(REPO)}"
        for level in args.levels_contracts:
            res = {}
            for route in ("legacy-cps", "cardano-ir"):
                uplc = Path(workdir) / "contracts.uplc"
                cls, first = compile_route(cli, route, level, source, uplc,
                                           None, args.compile_timeout)
                res[route] = cls
                if cls == "compile_fallback":
                    gate.counts[f"compile_fallback:{route}"] += 1
                elif cls != "ok":
                    gate.counts[f"{cls}:{route}"] += 1
                    gate.fail(cls, f"{tag}@{level}",
                              f"{route}: {(first or [''])[0][:200]}")
            if res["legacy-cps"] == "ok":
                gate.counts["contracts_compared"] += 1
            if res["legacy-cps"] != "ok" and res["cardano-ir"] == "ok":
                gate.fail("mismatch", f"{tag}@{level}",
                          "cardano-ir compiled a legacy-rejected program")


def self_test():
    """Negative/positive unit checks of the pure classification core.

    No binaries involved: a wrong-accept verdict pair, a wrapped
    CIR-E-* diagnostic, an evaluator error and a timeout must each be
    caught as failures, and matching verdicts must pass.
    """
    failures = []

    def check(name, got, want):
        if got != want:
            failures.append(f"{name}: got {got!r} want {want!r}")

    tmp = Path(tempfile.mkdtemp(prefix="cir-parity-selftest-"))
    seeded = tmp / "x.uplc"
    seeded.write_text("(program 1.0.0 (con unit))")
    fb = "CBL-CIR-FALLBACK: ASSERT statement (construct not yet lowered)"
    wrapped = ("CBL-CIR-FALLBACK: lowered IR failed Cardano_ir validation "
               "(f.cabol:1:1: CIR-E-TYPE: mismatch)")
    check("fallback", classify_compile(1, fb, tmp / "absent.uplc"),
          "compile_fallback")
    check("wrapped-validation", classify_compile(1, wrapped, tmp / "a.uplc"),
          "compile_error")
    check("other-error", classify_compile(1, "CIR-E-TYPE: boom", seeded),
          "compile_error")
    check("timeout", classify_compile(None, "", seeded), "timeout")
    check("missing-output", classify_compile(0, "", tmp / "absent.uplc"),
          "compile_error")
    check("ok", classify_compile(0, "", seeded), "ok")
    check("eval-accept", classify_eval(0), "ACCEPT")
    check("eval-reject", classify_eval(6), "REJECT")
    check("eval-error", classify_eval(1), "evaluator_error")
    check("eval-timeout", classify_eval(None), "timeout")

    g = Gate()
    g.verdict_case("t/ok", "ACCEPT", "ACCEPT", "ACCEPT")
    g.verdict_case("t/cir-wrong-accept", "REJECT", "REJECT", "ACCEPT")
    g.verdict_case("t/cir-wrong-reject", "ACCEPT", "ACCEPT", "REJECT")
    g.verdict_case("t/legacy-diverges", "ACCEPT", "REJECT", "REJECT")
    check("verdict-failures", len(g.failures), 6)  # 0 + 2 + 2 + 2
    check("verdict-compared", g.compared, 4)
    if failures:
        for f in failures:
            print(f"[cabol-cir-parity] SELF-TEST FAIL {f}")
        return 1
    print("[cabol-cir-parity] self-test ok")
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--cabol", default=None, help="CABOL CLI executable")
    ap.add_argument("--pluc", default=None)
    ap.add_argument("--section", action="append",
                    choices=["bench", "corpus", "contracts"],
                    help="repeatable; default: bench,corpus")
    ap.add_argument("--unit", action="append",
                    help="corpus unit id(s), comma-separated ok")
    ap.add_argument("--levels-corpus", default="default,O1")
    ap.add_argument("--levels-bench", default="O3,O1")
    ap.add_argument("--levels-contracts", default="O3")
    ap.add_argument("--workdir", default=None)
    ap.add_argument("--compile-timeout", type=int, default=600)
    ap.add_argument("--eval-timeout", type=int, default=120)
    ap.add_argument("--require-batteries", action="store_true",
                    help="fail on corpus units without a battery")
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("--json-out", default=None)
    args = ap.parse_args()
    args.levels_corpus = [l.strip() for l in args.levels_corpus.split(",")
                          if l.strip()]
    args.levels_bench = [l.strip() for l in args.levels_bench.split(",")
                         if l.strip()]
    args.levels_contracts = [l.strip()
                             for l in args.levels_contracts.split(",")
                             if l.strip()]

    if args.self_test:
        return self_test()

    cli = resolve_cli(args.cabol)
    if cli is None:
        print("[cabol-cir-parity] FAIL need --cabol exe (build src/cabol.exe)")
        return 2
    sections = args.section or ["bench", "corpus"]
    pluc = resolve_pluc(args.pluc)
    if "contracts" not in sections and pluc is None:
        print("[cabol-cir-parity] FAIL need pinned pluc (--pluc/CABOL_PLUC/"
              "PATH)")
        return 2
    workdir = args.workdir or tempfile.mkdtemp(prefix="cabol-cir-parity-")
    Path(workdir).mkdir(parents=True, exist_ok=True)

    gate = Gate()
    if "bench" in sections:
        section_bench(gate, cli, pluc, workdir, args)
    if "corpus" in sections:
        section_corpus(gate, cli, pluc, workdir, args)
    if "contracts" in sections:
        section_contracts(gate, cli, pluc, workdir, args)

    print(gate.summary())
    print(f"[cabol-cir-parity] cli={cli} pluc={pluc} workdir={workdir}")
    if args.json_out:
        Path(args.json_out).write_text(json.dumps(
            {"compared": gate.compared, "counts": dict(gate.counts),
             "absent": gate.absent,
             "failures": [list(f) for f in gate.failures]}, indent=1))
    if gate.compared == 0 and "contracts" not in sections:
        print("[cabol-cir-parity] FAIL empty comparison denominator")
        return 1
    if args.require_batteries and gate.absent:
        print("[cabol-cir-parity] FAIL gap-absent units present "
              "(--require-batteries)")
        return 1
    return 1 if gate.failures else 0


if __name__ == "__main__":
    sys.exit(main())
