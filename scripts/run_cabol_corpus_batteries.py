#!/usr/bin/env python3
"""Execute CABOL corpus wire-shape batteries (ADDENDUM 16 value evidence).

For each unit in scripts/cabol_corpus_batteries.py: compile the unit's
.cabol artifact at default and -O1 with the CABOL CLI, apply every battery
row's ScriptContext with the approved pluc, and compare the observed
verdict (rc 0 = ACCEPT, rc 6 = REJECT) with the recorded expect_cabol.
Units declaring SCRIPT-PARAMETERS carry their deployment instance in
<uid>.params.json, passed as --params (same sidecar the checker uses).

Writes <workdir>/battery_results.jsonl, one row per (unit, level, battery):
  {unit_id, level, battery, kind, expect_original, expect_cabol,
   verdict, match, uplc_sha256}

Exit 0 when every row matches; exit 1 otherwise (compile failure,
verdict mismatch, or pluc error all fail).

Usage:
  python3 scripts/run_cabol_corpus_batteries.py --cabol EXE [--pluc PLUC]
      [--unit CU-...] [--levels default,O1] [--workdir DIR]
"""

import argparse
import hashlib
import json
import os
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO, "scripts"))
sys.path.insert(0, os.path.join(REPO, "scripts", "cost"))
import contexts as C  # noqa: E402
import cabol_corpus_batteries as B  # noqa: E402

APPROVED_PLUC = \
    "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
CORPUS = os.path.join(REPO, "examples", "corpus-idiomatic",
                      "cardano-2026-08-29")


def params_sidecar(uid):
    """Deployment sidecar for a unit's SCRIPT-PARAMETERS (Wave 3e-1).

    Units whose contract declares SCRIPT-PARAMETERS carry their
    deployment instance in <uid>.params.json (Plutus Data CBOR hex per
    entry, declaration order). Returns the path, else None. The
    compiled UPLC bakes the instance in, so the recorded uplc sha
    pins it; the files list pins its presence.
    """
    p = os.path.join(CORPUS, uid, uid + ".params.json")
    return p if os.path.isfile(p) else None


def run(cmd, timeout=300, **kw):
    return subprocess.run(cmd, capture_output=True, text=True,
                          timeout=timeout, **kw)


def resume_filter(lines, units, levels):
    """Filter existing battery_results lines for a --resume rewrite.

    Completion is tracked per (unit, level, battery) triple — NOT
    per (unit, level): a unit whose battery b1 succeeded but b2
    failed must re-run only b2, not silently skip the whole unit.

    Only rows inside the selected slice (units x levels) are
    rewritten: failed in-slice rows are dropped so they re-run;
    successful in-slice rows are kept and recorded in ``done``.
    Rows outside the slice are preserved verbatim (including failed
    rows of other units/levels) — a slice-scoped run must never
    delete unrelated evidence. Unparseable lines are dropped.
    Returns (kept_lines, done_triples).
    """
    scoped_units = set(units)
    scoped_levels = set(levels)
    kept = []
    done = set()
    for raw in lines:
        line = raw.strip()
        if not line:
            continue
        try:
            r = json.loads(line)
        except json.JSONDecodeError:
            continue
        if r.get("unit_id") in scoped_units and r.get("level") in scoped_levels:
            if r.get("match") is True:
                kept.append(line)
                done.add((r.get("unit_id"), r.get("level"),
                          r.get("battery")))
        else:
            kept.append(line)
    return kept, done


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cabol", default=os.environ.get("CABOL_RELEASE_CLI", ""))
    ap.add_argument("--pluc", default=os.environ.get("CABOL_PLUC",
                                                     APPROVED_PLUC))
    ap.add_argument("--unit", default=None)
    ap.add_argument("--levels", default="default,O1")
    ap.add_argument("--workdir", default=None)
    ap.add_argument("--resume", action="store_true",
                    help="keep existing rows in battery_results.jsonl and "
                    "re-run only failed (unit, level, battery) rows in "
                    "the selected slice; unrelated rows are preserved")
    ap.add_argument("--shard", default=None,
                    help="run only slice I/N of the unit list (e.g. 2/4); "
                    "shards partition the sorted units deterministically so "
                    "the Makefile can give each shard its own outer "
                    "timeout instead of one 3000s budget for all 153 units")
    ap.add_argument("--compile-timeout", type=int, default=1700,
                    help="per-unit compile timeout in seconds (CU-132 "
                    "needs ~1500s even at the base commit)")
    ap.add_argument("--pluc-timeout", type=int, default=300,
                    help="per-row pluc timeout in seconds")
    args = ap.parse_args()
    if args.shard is not None:
        try:
            idx, num = (int(x) for x in args.shard.split("/"))
        except ValueError:
            print("FAIL bad --shard (want I/N): " + args.shard)
            return 2
        if not 1 <= idx <= num:
            print("FAIL bad --shard (want 1 <= I <= N): " + args.shard)
            return 2
    if not args.cabol or not os.path.isfile(args.cabol):
        print("FAIL need --cabol exe (run make test-cabol-corpus-records)")
        return 2
    levels = [l.strip() for l in args.levels.split(",") if l.strip()]
    workdir = args.workdir or os.path.join(REPO, "_build",
                                           "cabol-corpus-batteries")
    os.makedirs(workdir, exist_ok=True)
    units = sorted(B.BATTERIES)
    if args.unit:
        if args.unit not in B.BATTERIES:
            print("unknown battery unit " + args.unit)
            return 2
        units = [args.unit]
    elif args.shard is not None:
        units = [u for i, u in enumerate(units) if i % num == idx - 1]
        print("shard %d/%d: %d units" % (idx, num, len(units)))

    out_path = os.path.join(workdir, "battery_results.jsonl")
    done = set()
    if args.resume and os.path.isfile(out_path):
        # R2: only *successful* rows (match=true) are retained/skipped,
        # tracked per (unit, level, battery). Previously failed rows
        # (match=false / verdict ERROR) were also marked done, so
        # --resume silently hid retained failures and reported green.
        # The rewrite is slice-scoped: only rows for the selected
        # units x levels are filtered; unrelated rows (other units,
        # shards, or levels) are preserved verbatim, failures
        # included — see resume_filter.
        with open(out_path) as f:
            kept, done = resume_filter(list(f), units, levels)
        tmp_path = out_path + ".tmp"
        with open(tmp_path, "w") as tmp:
            for line in kept:
                tmp.write(line + "\n")
            tmp.flush()
            os.fsync(tmp.fileno())
        os.replace(tmp_path, out_path)
    failures = []
    n_rows = 0
    mode = "a" if args.resume else "w"
    with open(out_path, mode) as out:
        for uid in units:
            artifact = os.path.join(CORPUS, uid, uid + ".cabol")
            if not os.path.isfile(artifact):
                for r in B.BATTERIES[uid]:
                    for level in levels:
                        if (uid, level, r["battery"]) in done:
                            continue
                        out.write(json.dumps(
                            {"battery": r["battery"], "error":
                             "artifact-missing", "expect_cabol":
                             r["expect_cabol"], "expect_original":
                             r["expect_original"], "kind": r["kind"],
                             "level": level, "match": False,
                             "unit_id": uid, "verdict": "ERROR"}) + "\n")
                        failures.append(uid + ": artifact missing")
                continue
            for level in levels:
                if all((uid, level, r["battery"]) in done
                       for r in B.BATTERIES[uid]):
                    continue
                uplc = os.path.join(workdir, uid + "." + level + ".uplc")
                cmd = [args.cabol, "compile", artifact, "-o", uplc]
                if level != "default":
                    cmd += ["-O", level.lstrip("O")]
                sidecar = params_sidecar(uid)
                if sidecar is not None:
                    cmd += ["--params", sidecar]
                try:
                    # Big validators need minutes under a contended
                    # host; a timeout is recorded evidence, not a crash.
                    p = run(cmd, timeout=args.compile_timeout)
                except subprocess.TimeoutExpired:
                    p = None
                if p is None or p.returncode != 0:
                    err = ("compile-timeout" if p is None
                           else "compile-rc=%d" % p.returncode)
                    serr = "" if p is None else (p.stderr or "")[:300]
                    for r in B.BATTERIES[uid]:
                        if (uid, level, r["battery"]) in done:
                            continue
                        out.write(json.dumps(
                            {"battery": r["battery"], "error": err,
                             "expect_cabol": r["expect_cabol"],
                             "expect_original": r["expect_original"],
                             "kind": r["kind"], "level": level, "match":
                             False, "stderr": serr,
                             "unit_id": uid, "verdict": "ERROR"}) + "\n")
                        failures.append(uid + "@" + level + ": " + err)
                    # Flush incrementally: a killed run (CU-131/CU-132)
                    # must keep every finished unit's rows on disk.
                    out.flush()
                    os.fsync(out.fileno())
                    continue
                sha = hashlib.sha256(open(uplc, "rb").read()).hexdigest()
                for r in B.BATTERIES[uid]:
                    if (uid, level, r["battery"]) in done:
                        continue
                    n_rows += 1
                    try:
                        q = run([args.pluc, "--timeout", "60", uplc,
                                 "--arg", C.render_arg(r["ctx"])],
                                timeout=args.pluc_timeout)
                    except subprocess.TimeoutExpired:
                        q = None
                    if q is not None and q.returncode == 0:
                        verdict = "ACCEPT"
                    elif q is not None and q.returncode == 6:
                        verdict = "REJECT"
                    else:
                        verdict = "ERROR"
                    match = (verdict == r["expect_cabol"])
                    if not match:
                        failures.append(
                            uid + "@" + level + "/" + r["battery"] +
                            ": want " + r["expect_cabol"] + " got " +
                            verdict)
                    out.write(json.dumps(
                        {"battery": r["battery"], "expect_cabol":
                         r["expect_cabol"], "expect_original":
                         r["expect_original"], "kind": r["kind"], "level":
                         level, "match": match, "unit_id": uid,
                         "uplc_sha256": sha, "verdict": verdict}) + "\n")
                # Flush incrementally after every unit: a killed run
                # keeps all finished rows (CU-131 data loss).
                out.flush()
                os.fsync(out.fileno())
    print("rows: %d failures: %d results: %s" % (n_rows, len(failures),
                                                out_path))
    for msg in failures[:40]:
        print("FAIL " + msg)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
