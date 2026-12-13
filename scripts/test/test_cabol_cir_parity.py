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
                     on a compiled script, or rc 0 without an actual
                     unit program on stdout -- gate failure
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
import concurrent.futures
import hashlib
import json
import os
import re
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


VALID_LEVELS = ("default", "O0", "O1", "O2", "O3")
RUNTIME_SECTIONS = ("bench", "corpus")


def parse_levels(raw):
    """Canonicalize a level list; reject empty, wrong or duplicate."""
    parts = [p.strip() for p in str(raw).split(",")] if raw is not None else []
    parts = [p for p in parts if p]
    if not parts:
        raise ValueError("empty level list (want e.g. default,O1)")
    out = []
    for p in parts:
        u = p.upper()
        if u == "DEFAULT":
            canon = "default"
        elif u in ("O0", "O1", "O2", "O3"):
            canon = u
        elif u in ("0", "1", "2", "3"):
            canon = "O" + u
        else:
            raise ValueError(
                f"bad optimization level {p!r} (want default,O0,O1,O2,O3)")
        if canon in out:
            raise ValueError(f"duplicate optimization level {canon}")
        out.append(canon)
    return out


def _explicit_candidate(value, label):
    """An explicitly named executable must exist; never fall back."""
    if value is None or value == "":
        return None
    p = Path(value)
    if not p.is_file():
        raise ValueError(f"explicit {label} not found: {value}")
    if not os.access(p, os.X_OK):
        raise ValueError(f"explicit {label} not executable: {value}")
    return str(value)


def resolve_pluc(explicit=None):
    """Approved pluc (run_cabol_corpus_batteries.APPROVED_PLUC) first.

    An explicit --pluc or CABOL_PLUC naming a missing/non-executable
    file is a hard error (ValueError), never a silent default: the
    summary prints the resolved identity so the run is auditable.
    """
    got = _explicit_candidate(explicit, "pluc")
    if got is not None:
        return got
    env = os.environ.get("CABOL_PLUC")
    if env:
        return _explicit_candidate(env, "pluc (CABOL_PLUC)")
    for cand in (R.APPROVED_PLUC, shutil.which("pluc")):
        if cand and Path(cand).is_file():
            return str(cand)
    return None


def resolve_cli(explicit=None):
    got = _explicit_candidate(explicit, "cabol CLI")
    if got is not None:
        return got
    env = os.environ.get("CABOL_CIR_CLI")
    if env:
        return _explicit_candidate(env, "cabol CLI (CABOL_CIR_CLI)")
    cand = REPO / "_build" / "default" / "src" / "cabol.exe"
    return str(cand) if cand.is_file() else None


def resolve_legacy_cli(explicit=None):
    """Separate legacy-cps reference executable; never the candidate.

    Resolution order: explicit --legacy-cabol, then CABOL_LEGACY_CLI.
    An explicitly named file must exist and be executable. With
    neither source set this is a hard error (ValueError): reusing the
    candidate -- which may no longer have a legacy-cps backend --
    would silently invalidate every legacy comparison.
    """
    if explicit is not None:
        if not explicit:
            raise ValueError("empty legacy CABOL CLI (--legacy-cabol)")
        return _explicit_candidate(
            str(Path(explicit).absolute()), "legacy CABOL CLI")
    env = os.environ.get("CABOL_LEGACY_CLI")
    if env:
        return _explicit_candidate(env, "legacy CABOL CLI (CABOL_LEGACY_CLI)")
    raise ValueError(
        "legacy-cps comparisons require a separate legacy executable: "
        "pass --legacy-cabol or set CABOL_LEGACY_CLI "
        "(the candidate is never reused as legacy)")


def exe_for_backend(candidate, legacy, backend):
    """Executable for a route: legacy only from the legacy reference."""
    if backend == "legacy-cps":
        if not legacy:
            raise ValueError(
                "legacy-cps route requires a separate legacy executable "
                "(--legacy-cabol or CABOL_LEGACY_CLI)")
        return legacy
    return candidate


def add_legacy_argument(parser):
    """Add the shared --legacy-cabol option to an argument parser."""
    parser.add_argument(
        "--legacy-cabol", default=None,
        help="separate reference executable for legacy-cps "
             "(or set CABOL_LEGACY_CLI)")
    return parser


def unique_work_subdir(base, label):
    """Fresh per-run/per-unit directory: no stale UPLC can be reused."""
    base = Path(base)
    base.mkdir(parents=True, exist_ok=True)
    safe = re.sub(r"[^A-Za-z0-9_.-]+", "-", label).strip("-") or "unit"
    return Path(tempfile.mkdtemp(prefix=safe + "-", dir=str(base)))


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


def has_unit_output(stdout):
    """True iff stdout carries an actual `(con unit ())` program."""
    return "(con unit ())" in " ".join((stdout or "").split())


def classify_eval(rc, stdout=""):
    """-> ACCEPT | REJECT | evaluator_error | timeout

    Acceptance requires rc 0 AND an actual unit program on stdout;
    rc 0 alone (empty or non-unit output) is an evaluator error.
    """
    if rc is None:
        return "timeout"
    if rc == 0:
        return "ACCEPT" if has_unit_output(stdout) else "evaluator_error"
    if rc == 6:
        return "REJECT"
    return "evaluator_error"


def compile_route(cli, route, level, source, uplc, params, timeout):
    # Never let a pre-existing file masquerade as this compile's output.
    try:
        Path(uplc).unlink(missing_ok=True)
    except TypeError:  # very old Python without missing_ok
        if Path(uplc).exists():
            Path(uplc).unlink()
    cmd = [cli, "compile", "-I", str(COPYBOOKS), "--backend=" + route]
    if level not in (None, "default"):
        cmd.append("-O" + level.lstrip("O"))
    cmd += [str(source), "-o", str(uplc)]
    if params is not None:
        cmd += ["--params", str(params)]
    rc, _out, err = run(cmd, timeout)
    lines = err.strip().splitlines()
    diagnostics = [line for line in lines if ": error:" in line]
    return classify_compile(rc, err, uplc), diagnostics[:1] or lines[-1:]


class Gate:
    def __init__(self):
        self.counts = collections.Counter()
        self.failures = []          # (category, where, detail)
        self.absent = []            # gap_absent unit ids
        self.compared = 0
        self.fallback_units = []    # cardano-ir fallback identities

    def fail(self, category, where, detail):
        self.failures.append((category, where, detail))

    def record_fallback(self, where):
        if where not in self.fallback_units:
            self.fallback_units.append(where)

    def merge(self, other):
        self.counts.update(other.counts)
        self.failures.extend(other.failures)
        self.absent.extend(other.absent)
        self.compared += other.compared
        for uid in other.fallback_units:
            self.record_fallback(uid)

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
        for uid in self.fallback_units:
            lines.append(f"[cabol-cir-parity] CIR-FALLBACK {uid}")
        for uid in self.absent:
            lines.append(f"[cabol-cir-parity] GAP-ABSENT {uid}")
        for cat, where, detail in self.failures:
            lines.append(f"[cabol-cir-parity] FAIL {cat} {where} :: {detail}")
        return "\n".join(lines)


def corpus_fallback_units(gate):
    return [u for u in gate.fallback_units if u.startswith("corpus:")]


def check_runtime_denominators(section_compared, sections):
    """Selected runtime sections (bench/corpus) with no comparisons.

    Contracts is compile-only: it never satisfies a runtime
    denominator, even when selected alongside bench/corpus.
    """
    return [s for s in sections
            if s in RUNTIME_SECTIONS and section_compared.get(s, 0) <= 0]


def eval_script(pluc, uplc, arg, timeout):
    rc, out, err = run([pluc, "--timeout", "60", str(uplc), "--arg", arg],
                       timeout)
    return classify_eval(rc, out), (err.strip().splitlines() or [""])[:1]


def check_flat_size(gate, pluc, uplc, where, limit, timeout):
    """Serialize the same optimized program passed to the evaluator."""
    try:
        p = subprocess.run([pluc, "--echo", "--output-format", "flat", uplc],
                           capture_output=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        gate.fail("timeout", where, "Flat serialization timed out")
        return
    if p.returncode or not p.stdout:
        gate.fail("flat_error", where, p.stderr.decode(errors="replace")[-500:]
                  or "no Flat output")
        return
    gate.counts["cir_flat_checked"] += 1
    if len(p.stdout) > limit:
        gate.fail("flat_size", where, f"{len(p.stdout)} Flat bytes exceeds {limit}")


def compare_program(gate, cli, pluc, workdir, tag, source, cases, levels,
                    params, compile_timeout, eval_timeout,
                    fallback_is_error=False, supported_only=False, max_flat_bytes=None,
                    legacy_cli=None):
    """cases: list of (case_id, arg, oracle_verdict).

    fallback_is_error (bench): a cardano-ir fallback is a missing
    comparison and a hard gate failure, not an excluded unit. Corpus
    fallbacks stay distinct-counted unless --require-lowered.
    """
    if not cases:
        gate.fail("empty_cases", tag, "no cases to compare")
        return
    for level in levels:
        where0 = f"{tag}@{level}"
        compiled = {}
        for route in ("cardano-ir", "legacy-cps"):
            uplc = Path(workdir) / f"{where0}.{route}.uplc"
            uplc.parent.mkdir(parents=True, exist_ok=True)
            compiler = legacy_cli if route == "legacy-cps" and legacy_cli else cli
            cls, first = compile_route(compiler, route, level, source, uplc,
                                       params, compile_timeout)
            compiled[route] = (cls, uplc, first)
            if cls == "compile_fallback":
                gate.counts[f"compile_fallback:{route}"] += 1
                if route == "cardano-ir":
                    gate.record_fallback(where0)
                    if supported_only and not fallback_is_error:
                        gate.counts["legacy_skipped_for_fallback"] += 1
                        gate.counts["cir_fallback_excluded"] += len(cases)
                        break
                    if fallback_is_error:
                        gate.fail("compile_fallback", where0,
                                  "cardano-ir fallback: benchmark "
                                  "comparison missing")
            elif cls != "ok":
                gate.counts[f"{cls}:{route}"] += 1
                gate.fail(cls, where0,
                          f"{route}: {(first or [''])[0][-500:]}")
        if "legacy-cps" not in compiled:
            continue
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
        if max_flat_bytes is not None and level in ("default", "O3"):
            check_flat_size(gate, pluc, cir_uplc, where0, max_flat_bytes,
                            eval_timeout)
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


def _run_units(gate, items, process, jobs, label):
    """Run per-unit process(item)->Gate; merge in order, print progress."""
    total = len(items)
    if jobs and jobs > 1 and total > 1:
        with concurrent.futures.ThreadPoolExecutor(
                max_workers=jobs) as ex:
            results = ex.map(process, items)
            for i, (name, local) in enumerate(results, 1):
                gate.merge(local)
                print(f"[cabol-cir-parity] progress {label} {i}/{total} "
                      f"{name} compared={gate.compared} "
                      f"failures={len(gate.failures)}", flush=True)
    else:
        for i, item in enumerate(items, 1):
            name, local = process(item)
            gate.merge(local)
            print(f"[cabol-cir-parity] progress {label} {i}/{total} "
                  f"{name} compared={gate.compared} "
                  f"failures={len(gate.failures)}", flush=True)


def section_bench(gate, cli, pluc, workdir, args):
    import vectors  # comparison/v3-bench/vectors.py
    workloads = sorted(vectors.WORKLOADS)

    def process(wl):
        local = Gate()
        source = BENCH_DIR / f"{wl}.cabol"
        if not source.is_file():
            local.absent.append(f"bench:{wl} (source missing)")
            local.fail("gap_absent", f"bench:{wl}", "source missing")
            return wl, local
        cases = [(v.name, vectors.C.render_arg(v.ctx),
                  "ACCEPT" if v.accept else "REJECT")
                 for v in getattr(vectors, f"{wl}_vectors")()]
        unit_dir = unique_work_subdir(workdir, f"bench-{wl}")
        compare_program(local, cli, pluc, unit_dir, f"bench:{wl}", source,
                        cases, args.levels_bench, None,
                        args.compile_timeout, args.eval_timeout,
                        fallback_is_error=True, legacy_cli=args.legacy_cabol)
        return wl, local

    _run_units(gate, workloads, process, getattr(args, "jobs", 1), "bench")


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
    if not args.unit:
        for uid in sorted(on_disk - registered):
            gate.absent.append(f"{uid} (corpus source without battery)")

    def process(uid):
        local = Gate()
        where = f"corpus:{uid}"
        if uid not in registered:
            local.absent.append(f"{uid} (no registered battery)")
            local.fail("gap_absent", where, "no battery registered")
            return uid, local
        source = CORPUS / uid / f"{uid}.cabol"
        if not source.is_file():
            local.absent.append(f"{uid} (source missing)")
            local.fail("gap_absent", where, "source missing")
            return uid, local
        cases = [(r["battery"], C.render_arg(r["ctx"]), r["expect_cabol"])
                 for r in B.BATTERIES[uid]]
        unit_dir = unique_work_subdir(workdir, uid)
        compare_program(local, cli, pluc, unit_dir, where, source, cases,
                        args.levels_corpus, R.params_sidecar(uid),
                        args.compile_timeout, args.eval_timeout,
                        supported_only=args.supported_only,
                        max_flat_bytes=args.max_cir_flat_bytes,
                        legacy_cli=args.legacy_cabol)
        return uid, local

    _run_units(gate, corpus_units(args), process,
               getattr(args, "jobs", 1), "corpus")


def section_contracts(gate, cli, pluc, workdir, args):
    """Compile-only sweep (no oracle): classification must stay clean.

    Only an explicit fallback is allowed without --require-lowered.
    Any other compile error, a legacy failure the CIR route accepts,
    or a timeout is a gate failure. pluc is unused here.
    """
    files = sorted(CONTRACTS_DIR.rglob("*.cabol"))
    gate.counts["contracts_files"] += len(files)
    if len(files) < 356:
        gate.fail("gap_absent", "contracts", f"only {len(files)} of 356+ contract sources")
        return
    for idx, source in enumerate(files):
        tag = f"contracts:{source.relative_to(REPO)}"
        if idx == 0 or (idx + 1) % 25 == 0 or idx + 1 == len(files):
            print(f"[cabol-cir-parity] progress contracts {idx + 1}/"
                  f"{len(files)} {tag}", flush=True)
        for level in args.levels_contracts:
            res = {}
            for route in ("legacy-cps", "cardano-ir"):
                uplc = (Path(workdir) /
                        f"contracts-{idx}-{level}.{route}.uplc")
                compiler = args.legacy_cabol if route == "legacy-cps" else cli
                cls, first = compile_route(compiler, route, level, source, uplc,
                                           None, args.compile_timeout)
                res[route] = cls
                if cls == "compile_fallback":
                    gate.counts[f"compile_fallback:{route}"] += 1
                    gate.record_fallback(f"{tag}@{level}")
                    if args.require_lowered or route != "cardano-ir":
                        gate.fail(cls, f"{tag}@{level}", f"{route} refused")
                elif cls != "ok":
                    gate.counts[f"{cls}:{route}"] += 1
                    gate.fail(cls, f"{tag}@{level}",
                              f"{route}: {(first or [''])[0][-500:]}")
            if res["legacy-cps"] == res["cardano-ir"] == "ok":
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
    check("eval-accept", classify_eval(0, "(program 1.0.0 (con unit ()))"),
          "ACCEPT")
    check("eval-accept-multiline",
          classify_eval(0, "(program 1.0.0\n (con unit ()))"), "ACCEPT")
    check("eval-rc0-no-output", classify_eval(0, ""), "evaluator_error")
    check("eval-rc0-non-unit",
          classify_eval(0, "(program 1.0.0 (con integer 1))"),
          "evaluator_error")
    check("eval-reject", classify_eval(6, ""), "REJECT")
    check("eval-error", classify_eval(1, ""), "evaluator_error")
    check("eval-timeout", classify_eval(None, ""), "timeout")

    # Explicit missing executables are hard errors, never defaults.
    for name, fn in (("pluc-missing", resolve_pluc),
                     ("cli-missing", resolve_cli)):
        try:
            fn("/nonexistent/definitely-missing-binary-xyz")
            check(name, "no-error", "ValueError")
        except ValueError:
            pass
    # Legacy resolution is strict: no candidate reuse, explicit or
    # CABOL_LEGACY_CLI must name an existing executable.
    saved_legacy = os.environ.pop("CABOL_LEGACY_CLI", None)
    try:
        try:
            resolve_legacy_cli()
            check("legacy-unset-strict", "no-error", "ValueError")
        except ValueError:
            pass
        for name, fn in (("legacy-explicit-missing",
                          lambda: resolve_legacy_cli(
                              "/nonexistent/definitely-missing-binary-xyz")),
                         ("legacy-empty", lambda: resolve_legacy_cli(""))):
            try:
                fn()
                check(name, "no-error", "ValueError")
            except ValueError:
                pass
        os.environ["CABOL_LEGACY_CLI"] = "/nonexistent/definitely-missing-binary-xyz"
        try:
            resolve_legacy_cli()
            check("legacy-env-missing", "no-error", "ValueError")
        except ValueError:
            pass
        check("legacy-route-exe", exe_for_backend("cand", "leg", "legacy-cps"), "leg")
        check("legacy-route-cir", exe_for_backend("cand", "leg", "cardano-ir"), "cand")
        try:
            exe_for_backend("cand", None, "legacy-cps")
            check("legacy-route-none", "no-error", "ValueError")
        except ValueError:
            pass
    finally:
        os.environ.pop("CABOL_LEGACY_CLI", None)
        if saved_legacy is not None:
            os.environ["CABOL_LEGACY_CLI"] = saved_legacy
    # Approved pluc identity wins when nothing is explicit.
    if Path(R.APPROVED_PLUC).is_file():
        saved = os.environ.pop("CABOL_PLUC", None)
        try:
            check("approved-pluc", resolve_pluc(None), str(R.APPROVED_PLUC))
        finally:
            if saved is not None:
                os.environ["CABOL_PLUC"] = saved

    # Levels: empty / wrong / duplicate rejected, spellings normalized.
    check("levels-ok", parse_levels("default,O1"), ["default", "O1"])
    check("levels-digit", parse_levels("1,3"), ["O1", "O3"])
    for name, raw in (("levels-empty", ""), ("levels-wrong", "O9"),
                      ("levels-dup", "O1,O1"), ("levels-dup-norm", "1,O1")):
        try:
            parse_levels(raw)
            check(name, "no-error", "ValueError")
        except ValueError:
            pass

    # Per-section runtime denominators: contracts never masks bench.
    check("denom-bench-empty",
          check_runtime_denominators(
              {"bench": 0, "corpus": 5}, ["bench", "corpus", "contracts"]),
          ["bench"])
    check("denom-ok",
          check_runtime_denominators(
              {"bench": 1, "corpus": 5}, ["bench", "corpus"]), [])
    check("denom-contracts-only",
          check_runtime_denominators({}, ["contracts"]), [])

    # Unique per-unit dirs: successive calls never share a path.
    d1 = unique_work_subdir(tmp, "corpus:CU-X")
    d2 = unique_work_subdir(tmp, "corpus:CU-X")
    check("unique-subdirs-distinct", d1 != d2, True)
    check("unique-subdir-fresh", (d1 / "stale.uplc").exists(), False)

    # Fallback identities: corpus recorded, bench hard-fails.
    fake_cli = tmp / "fake_cabol.py"
    fake_cli.write_text(
        "#!/usr/bin/env python3\n"
        "import sys\n"
        "args = sys.argv[1:]\n"
        "src = ' '.join(args)\n"
        "out = args[args.index('-o') + 1] if '-o' in args else None\n"
        "route = [a for a in args if a.startswith('--backend=')]\n"
        "route = route[0] if route else ''\n"
        "if 'noout' in src:\n"
        "    sys.exit(0)\n"
        "if 'fallback' in src and 'cardano-ir' in route:\n"
        "    sys.stderr.write('CBL-CIR-FALLBACK: nope\\n')\n"
        "    sys.exit(1)\n"
        "open(out, 'w').write('(program 1.0.0 (con unit ()))')\n")
    fake_cli.chmod(0o755)
    fake_pluc = tmp / "fake_pluc.py"
    fake_pluc.write_text(
        "#!/usr/bin/env python3\n"
        "print('(program 1.0.0 (con unit ()))')\n")
    fake_pluc.chmod(0o755)
    # Neither executable can compile the other route. In particular a
    # future candidate without the legacy backend must still be testable.
    split = {}
    for route in ("cardano-ir", "legacy-cps"):
        exe = tmp / route
        exe.write_text(fake_cli.read_text().replace(
            "args = sys.argv[1:]", "args = sys.argv[1:]\n"
            f"if '--backend={route}' not in args: sys.exit(1)"))
        exe.chmod(0o755)
        split[route] = str(exe)
    split_gate = Gate()
    compare_program(split_gate, split["cardano-ir"], str(fake_pluc), tmp,
                    "bench:split", tmp / "example.cabol",
                    [("ok", "(con integer 1)", "ACCEPT")], ["O3"], None,
                    10, 10, legacy_cli=split["legacy-cps"])
    check("separate-compilers", (split_gate.compared, split_gate.failures), (1, []))

    fb_src = tmp / "fallback.cabol"
    fb_src.write_text("(source)")
    corpus_g = Gate()
    compare_program(corpus_g, str(fake_cli), str(fake_pluc), tmp,
                    "corpus:CU-X", fb_src, [("c1", "(con integer 1)",
                    "ACCEPT")], ["default"], None, 10, 10)
    check("corpus-fallback-default-pass", len(corpus_g.failures), 0)
    check("corpus-fallback-compared", corpus_g.compared, 0)
    check("corpus-fallback-identity",
          corpus_fallback_units(corpus_g), ["corpus:CU-X@default"])
    supported = Gate()
    compare_program(supported, str(fake_cli), str(fake_pluc), tmp,
                    "corpus:CU-X", fb_src, [("c1", "(con integer 1)",
                    "ACCEPT")], ["default"], None, 10, 10, supported_only=True)
    check("supported-only-skips-legacy",
          supported.counts["legacy_skipped_for_fallback"], 1)
    check("supported-only-never-counts-fallback", supported.compared, 0)
    check("supported-only-keeps-identity",
          corpus_fallback_units(supported), ["corpus:CU-X@default"])
    bench_g = Gate()
    compare_program(bench_g, str(fake_cli), str(fake_pluc), tmp,
                    "bench:auction", fb_src, [("c1", "(con integer 1)",
                    "ACCEPT")], ["default"], None, 10, 10,
                    fallback_is_error=True)
    check("bench-fallback-hard-fail", len(bench_g.failures) >= 1, True)
    empty_g = Gate()
    compare_program(empty_g, str(fake_cli), str(fake_pluc), tmp,
                    "corpus:CU-Y", fb_src, [], ["default"], None, 10, 10)
    check("empty-cases-fail", len(empty_g.failures), 1)
    # Stale UPLC must not rescue a compile that writes nothing.
    noout_src = tmp / "noout.cabol"
    noout_src.write_text("(source)")
    stale_dir = tmp / "stale-case"
    stale_dir.mkdir()
    stale = stale_dir / "corpus:CU-Z@default.legacy-cps.uplc"
    stale.write_text("(program 1.0.0 (con unit ()))")
    stale_g = Gate()
    compare_program(stale_g, str(fake_cli), str(fake_pluc), stale_dir,
                    "corpus:CU-Z", noout_src, [("c1", "(con integer 1)",
                    "ACCEPT")], ["default"], None, 10, 10)
    check("stale-uplc-not-reused", stale_g.compared, 0)
    check("stale-uplc-errors", len(stale_g.failures) >= 1, True)

    g = Gate()
    g.verdict_case("t/ok", "ACCEPT", "ACCEPT", "ACCEPT")
    g.verdict_case("t/cir-wrong-accept", "REJECT", "REJECT", "ACCEPT")
    g.verdict_case("t/cir-wrong-reject", "ACCEPT", "ACCEPT", "REJECT")
    g.verdict_case("t/legacy-diverges", "ACCEPT", "REJECT", "REJECT")
    check("verdict-failures", len(g.failures), 6)  # 0 + 2 + 2 + 2
    check("verdict-compared", g.compared, 4)
    shutil.rmtree(tmp, ignore_errors=True)
    if failures:
        for f in failures:
            print(f"[cabol-cir-parity] SELF-TEST FAIL {f}")
        return 1
    print("[cabol-cir-parity] self-test ok")
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--cabol", default=None, help="CABOL CLI executable")
    ap.add_argument("--legacy-cabol", help="separate reference executable for legacy-cps")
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
    ap.add_argument("--supported-only", action="store_true",
                    help="skip legacy compilation only on explicit corpus CIR fallback")
    ap.add_argument("--max-cir-flat-bytes", type=int,
                    help="check corpus Cardano IR Flat sizes at default/O3")
    ap.add_argument("--require-batteries", action="store_true",
                    help="fail on corpus units without a battery")
    ap.add_argument("--require-lowered", action="store_true",
                    help="fail on any corpus or contract cardano-ir fallback "
                    "(default: counted and excluded, identities printed)")
    ap.add_argument("--jobs", type=int, default=1,
                    help="parallel unit comparisons (default 1)")
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("--json-out", default=None)
    args = ap.parse_args()

    if args.self_test:
        return self_test()
    if args.jobs < 1:
        ap.error("--jobs must be >= 1")
    try:
        args.levels_corpus = parse_levels(args.levels_corpus)
        args.levels_bench = parse_levels(args.levels_bench)
        args.levels_contracts = parse_levels(args.levels_contracts)
    except ValueError as e:
        print(f"[cabol-cir-parity] FAIL {e}")
        return 2

    try:
        cli = resolve_cli(args.cabol)
        args.legacy_cabol = resolve_legacy_cli(args.legacy_cabol)
        pluc = resolve_pluc(args.pluc)
    except ValueError as e:
        print(f"[cabol-cir-parity] FAIL {e}")
        return 2
    if cli is None:
        print("[cabol-cir-parity] FAIL need --cabol exe (build src/cabol.exe)")
        return 2
    sections = args.section or ["bench", "corpus"]
    # An explicit --pluc was already validated above; contracts-only
    # runs may omit pluc entirely, runtime sections may not.
    if any(s in sections for s in RUNTIME_SECTIONS) and pluc is None:
        print("[cabol-cir-parity] FAIL need pinned pluc (--pluc/CABOL_PLUC/"
              "approved PATH)")
        return 2

    compilers = {}
    for route, exe in (("cardano-ir", cli), ("legacy-cps", args.legacy_cabol)):
        digest = hashlib.sha256(Path(exe).read_bytes()).hexdigest()
        compilers[route] = {"path": str(Path(exe).absolute()), "sha256": digest}
        print(f"[cabol-cir-parity] {route}={exe} sha256={digest}", flush=True)

    explicit_workdir = args.workdir is not None
    tmp_ctx = None
    if explicit_workdir:
        # Per-run unique subdirectory; artifacts stay for inspection.
        run_dir = unique_work_subdir(args.workdir, "run")
    else:
        # Default temp dir is auto-cleaned on exit.
        tmp_ctx = tempfile.TemporaryDirectory(
            prefix="cabol-cir-parity-")
        run_dir = unique_work_subdir(tmp_ctx.name, "run")

    try:
        gate = Gate()
        section_compared = {}
        for section, fn in (("bench", section_bench),
                            ("corpus", section_corpus),
                            ("contracts", section_contracts)):
            if section in sections:
                before = gate.compared
                fn(gate, cli, pluc, run_dir, args)
                section_compared[section] = gate.compared - before

        print(gate.summary())
        print(f"[cabol-cir-parity] cli={cli} pluc={pluc} "
              f"workdir={run_dir} jobs={args.jobs}")
        if args.json_out:
            Path(args.json_out).write_text(json.dumps(
                {"compilers": compilers, "compared": gate.compared,
                 "counts": dict(gate.counts),
                 "absent": gate.absent,
                 "fallback_units": gate.fallback_units,
                 "section_compared": section_compared,
                 "failures": [list(f) for f in gate.failures]}, indent=1))
        empty = check_runtime_denominators(section_compared, sections)
        if empty:
            print("[cabol-cir-parity] FAIL empty comparison denominator "
                  f"for section(s): {', '.join(empty)}")
            return 1
        if args.require_batteries and gate.absent:
            print("[cabol-cir-parity] FAIL gap-absent units present "
                  "(--require-batteries)")
            return 1
        lowered = corpus_fallback_units(gate)
        if args.require_lowered and lowered:
            print("[cabol-cir-parity] FAIL cardano-ir fallback unit(s) "
                  "(--require-lowered): " + ", ".join(lowered))
            return 1
        return 1 if gate.failures else 0
    finally:
        if tmp_ctx is not None:
            tmp_ctx.cleanup()


if __name__ == "__main__":
    sys.exit(main())
