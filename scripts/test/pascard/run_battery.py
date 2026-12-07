#!/usr/bin/env python3
"""Value battery runner for the PasCard r27 corpus ledger (ADDENDUM 13(3)).

Usage:
  run_battery.py BATT.json --cli BIN --pluc PLUC --work DIR --out LOG

BATT.json schema:
  {"unit": "CU-001-...", "corpus_row": "CC-0001",
   "oracle": {"repo": "...", "commit": "...", "path": "...", "note": "..."},
   "expect_compiles": true|false,
   "refusal_re": "<regex the check/compile diagnostic must match>" (if not compiles),
   "rows": [{"name": ..., "expect": "accept|reject",
              "why": "source verdict + source lines",
              "arg": "(con data (...))"}],
   "claim": "FAITHFUL|PARTIAL|RECORDED-GAP",
   "disclosure": "header/LIMITATIONS pointer (PARTIAL)",
   "reason": "one-line classification reason"}

Checks performed:
  - parse exits 0 (route-sweep compatibility: pascard rows sweep via parse).
  - if expect_compiles is false: check and compile (default and -O1) all exit
    nonzero with a located diagnostic matching refusal_re, and no artifact is
    written. rows must be empty.
  - else: compile at default and -O1 must exit 0; every row's arg is run
    through the pinned pluc on BOTH artifacts; each must equal expect.
    FAITHFUL additionally requires >=1 accept row and >=1 reject row.
    PARTIAL additionally requires a disclosure pointer.
  - compiler debug env vars (CABOL_*) are scrubbed (ADDENDUM 13(5)).

Exit 0 iff the claimed classification is verified. The LOG is self-contained
evidence: commands, exit codes, diagnostics, per-row table.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys

PLUC_TIMEOUT = 25


def scrub_env() -> dict:
    env = {k: v for k, v in os.environ.items() if not k.startswith("CABOL_")}
    env["DUNE_CACHE"] = "disabled"
    return env


def run(cmd, env, timeout):
    try:
        p = subprocess.run(cmd, capture_output=True, text=True,
                           timeout=timeout, env=env)
        return p.returncode, (p.stdout or "") + (p.stderr or "")
    except subprocess.TimeoutExpired as e:
        out = ""
        if e.stdout:
            out += e.stdout.decode() if isinstance(e.stdout, bytes) else e.stdout
        if e.stderr:
            out += e.stderr.decode() if isinstance(e.stderr, bytes) else e.stderr
        return 124, out + "\n[TIMEOUT after %ss]" % timeout


def pluc_verdict(pluc, uplc, arg, env):
    code, blob = run([pluc, "--costs-stdout", "--timeout", str(PLUC_TIMEOUT),
                      uplc, "--arg", arg], env, PLUC_TIMEOUT + 10)
    if code == 0 and "(con unit ())" in blob:
        return "accept", code, blob
    if ("error term" in blob or "Encountered error" in blob
            or "Type mismatch:" in blob or "Evaluation error:" in blob):
        return "reject", code, blob
    return "OPERATIONAL-ERROR", code, blob


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("battery")
    ap.add_argument("--cli", required=True)
    ap.add_argument("--pluc", required=True)
    ap.add_argument("--work", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--repo-root", default=".")
    a = ap.parse_args()
    env = scrub_env()
    batt = json.load(open(a.battery))
    os.makedirs(a.work, exist_ok=True)
    log = []
    failures = []

    def emit(s=""):
        log.append(s)

    unit = batt.get("unit", "?")
    artifact = batt["artifact"]
    if not os.path.isabs(artifact):
        artifact = os.path.join(a.repo_root, artifact)
    emit("battery: %s" % a.battery)
    emit("unit: %s  corpus-row: %s" % (unit, batt.get("corpus_row", "?")))
    emit("oracle: %s" % json.dumps(batt.get("oracle", {})))
    emit("claim: %s" % batt.get("claim"))
    emit("cli: %s" % a.cli)
    emit("pluc: %s" % a.pluc)
    if any(k.startswith("CABOL_") for k in env):
        failures.append("CABOL_* debug var leaked into compiler env")

    code, out = run([a.cli, "parse", artifact], env, 120)
    emit("parse exit=%d" % code)
    emit(out.strip().splitlines()[0] if out.strip() else "(no output)")
    if code != 0:
        failures.append("parse must exit 0 (route-sweep compatibility)")

    expect_bin = bool(batt.get("expect_compiles", True))
    code, out = run([a.cli, "check", artifact], env, 120)
    emit("check exit=%d" % code)
    for ln in out.strip().splitlines()[:6]:
        emit("  " + ln)
    art_default = os.path.join(a.work, "prog-default.uplc")
    art_o1 = os.path.join(a.work, "prog-o1.uplc")
    for p in (art_default, art_o1):
        try:
            os.remove(p)
        except OSError:
            pass
    # r31: typed script parameters (PAS-26). A battery may name a
    # deployment sidecar repo-relative in "params"; its values ride
    # --params into both compiles and are logged (path, sha256, body).
    params_flag: list[str] = []
    params_rel = batt.get("params", "")
    if params_rel:
        params_path = params_rel
        if not os.path.isabs(params_path):
            params_path = os.path.join(a.repo_root, params_rel)
        if not os.path.exists(params_path):
            failures.append("params sidecar missing: %s" % params_rel)
        else:
            with open(params_path, "rb") as fh:
                sidecar_bytes = fh.read()
            import hashlib as _hashlib
            emit("params: %s" % params_rel)
            emit("params sha256: %s"
                 % _hashlib.sha256(sidecar_bytes).hexdigest())
            emit("params body: %s" % sidecar_bytes.decode("utf-8").strip())
            params_flag = ["--params", params_path]
    c0, o0 = run([a.cli, "compile", artifact, "-o", art_default] + params_flag,
                 env, 300)
    emit("compile default exit=%d" % c0)
    for ln in o0.strip().splitlines()[:4]:
        emit("  " + ln)
    c1, o1 = run([a.cli, "compile", artifact, "-O", "1", "-o", art_o1]
                 + params_flag, env, 300)
    emit("compile -O1 exit=%d" % c1)
    for ln in o1.strip().splitlines()[:4]:
        emit("  " + ln)

    if not expect_bin:
        if not batt.get("refusal_re"):
            failures.append("RECORDED-GAP refusal needs refusal_re")
        else:
            rx = re.compile(batt["refusal_re"])
            blob = o0 + "\n" + o1
            if c0 == 0 or c1 == 0:
                failures.append("refusal unit compiled (default=%d o1=%d)" % (c0, c1))
            if code == 0:
                failures.append("refusal unit passed check")
            if not rx.search(blob):
                failures.append("diagnostic does not match refusal_re")
        if batt.get("rows"):
            failures.append("refusal battery must have no rows")
        if os.path.exists(art_default) or os.path.exists(art_o1):
            failures.append("refusal unit wrote an artifact")
        emit("rows_tested=0 accepts_matched=0 rejects_matched=0")
    else:
        if c0 != 0 or c1 != 0:
            failures.append("compile failed (default=%d o1=%d)" % (c0, c1))
        rows = batt.get("rows", [])
        if not rows:
            failures.append("compiling battery needs rows")
        n_acc = n_rej = 0
        for r in rows:
            name, expect, arg = r["name"], r["expect"], r["arg"]
            if expect == "accept":
                n_acc += 1
            elif expect == "reject":
                n_rej += 1
            else:
                failures.append("row %s: bad expect %r" % (name, expect))
                continue
            got_d, cd, bd = pluc_verdict(a.pluc, art_default, arg, env)
            got_o, co, bo = pluc_verdict(a.pluc, art_o1, arg, env)
            ok = (got_d == expect and got_o == expect
                  and not got_d.startswith("OPERATIONAL"))
            emit("row %-42s expect=%-6s default=%-6s o1=%-6s %s" %
                 (name, expect, got_d, got_o, "OK" if ok else "MISMATCH"))
            emit("  why: %s" % r.get("why", "?"))
            if not ok:
                failures.append("row %s mismatch (default=%s o1=%s)" % (name, got_d, got_o))
                for tag, cc, bb in (("default", cd, bd), ("o1", co, bo)):
                    emit("  %s exit=%d tail: %s" %
                         (tag, cc, (bb.strip().splitlines() or [""])[-1][:300]))
        m_acc, m_rej = n_acc, n_rej
        if rows and all(r.get("original_verdict") and r.get("artifact_verdict")
                        for r in rows):
            # Wave 3A: tallies count agreement with the ORIGINAL's verdict
            # (what the records checker recomputes), not the artifact expect.
            m_acc = sum(1 for r in rows if r["original_verdict"] == "accept"
                        and r["artifact_verdict"] == "accept")
            m_rej = sum(1 for r in rows if r["original_verdict"] == "reject"
                        and r["artifact_verdict"] == "reject")
        emit("rows_tested=%d accepts_matched=%d rejects_matched=%d" %
             (len(rows), m_acc if not failures else -1, m_rej if not failures else -1))
        claim = batt.get("claim")
        if claim == "FAITHFUL" and (n_acc < 1 or n_rej < 1):
            if not (batt.get("vacuous_source") is True and n_rej >= 2 and n_acc == 0):
                failures.append("FAITHFUL needs >=1 accept and >=1 reject row")
            elif "unconditional" not in (batt.get("reason", "") + batt.get("disclosure", "")).lower():
                failures.append("vacuous_source FAITHFUL must document the unconditionally-failing source arm")
        if claim == "PARTIAL" and not batt.get("disclosure"):
            failures.append("PARTIAL needs a disclosure pointer")
        if claim not in ("FAITHFUL", "PARTIAL"):
            failures.append("compiling unit claims %r" % claim)

    emit("")
    if failures:
        emit("RESULT: CLAIM-NOT-VERIFIED")
        for f in failures:
            emit("  - " + f)
    else:
        emit("RESULT: CLAIM-VERIFIED %s" % batt.get("claim"))
    open(a.out, "w").write("\n".join(log) + "\n")
    print("\n".join(log[-12:]))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
