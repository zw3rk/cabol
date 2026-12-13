#!/usr/bin/env python3
"""Regenerate Karda corpus battery logs from their specs (lane 90 r38).

For every FAITHFUL/PARTIAL battery under r31/r34/r36-batteries with rows:
recompile the unit artifact (default and -O1) with the built karda exe,
re-run every spec row arg under the approved pluc at both levels, and
rewrite the .log in canonical form (claim, compile exits + first diag,
per-row expect/artifact/why/verdicts/arg-sha/encode, tally, RESULT).
A pluc verdict differing from the spec `artifact` fails loudly: the log
is evidence, never edited by hand. Tallies count ORIGINAL verdicts
(spec expects).

Usage: regen_karda_battery_logs.py [UNIT...] (default: all batteries)
"""
import hashlib
import json
import glob
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))))
BATTERY_DIRS = ("r31-batteries", "r34-batteries", "r36-batteries")
CAMP = "corpus-idiomatic/cardano-2026-08-29"
KARDA = os.environ.get("KARDA_BIN") or os.path.join(
    ROOT, "_build/install/default/bin/karda")
# Compile bound in seconds; raise it on a loaded host (vault-sized units).
COMPILE_TIMEOUT = int(os.environ.get("KARDA_COMPILE_TIMEOUT", "300"))
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"


def run(cmd, timeout):
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
    return p.returncode, (p.stdout + p.stderr)


def pluc_verdict(uplc, arg):
    # Returns (verdict, fault-diag): the diag is non-empty only for
    # deterministic builtin faults ("Type mismatch ...", no temp paths);
    # plain script failures ("Evaluation error" with a temp uplc path)
    # carry no note.
    p = subprocess.run([PLUC, uplc, "--arg", arg], capture_output=True,
                       text=True, timeout=120)
    if (p.returncode == 6 and not p.stdout
            and p.stderr == "Case out of bounds: Invalid case on builtin constant\n"):
        return "reject", ""
    rc, out = p.returncode, p.stdout + p.stderr
    if rc == 0:
        return "accept", ""
    low = out.lower()
    first = out.strip().splitlines()[0][:160] if out.strip() else ""
    if "type mismatch" in low:
        return "reject", first
    if "evaluation error" in low or "evaluation failure" in low:
        return "reject", ""
    return "ERROR", "rc=%d %s" % (rc, first)


def note_of(diag):
    # Canonical reject-reason line: the pluc builtin-fault note with
    # spaces underscored (matches the r36 log convention).
    return "note-" + "_".join(diag.split())


def first_diag(log):
    # Stable one-line summary: backend warnings carry fresh-name numeric
    # suffixes that vary run to run, so record count + codes, not text.
    codes = []
    for line in log.splitlines():
        if "KARD-" in line:
            return line.strip()[:300]
        m = __import__("re").search(r"\[(BE-[A-Z-]+|KARD-[A-Z0-9-]+)\]", line)
        if m and "warning" in line.lower():
            codes.append(m.group(1))
    if codes:
        uniq = sorted(set(codes))
        return "%d backend warnings [%s]" % (len(codes), " ".join(uniq))
    for line in log.splitlines():
        if "CPS optimizations" in line or "substitutions" in line:
            return line.strip()[:300]
    return "clean"


def regen(jsonp, tmpdir):
    j = json.load(open(jsonp))
    if not j.get("rows"):
        return None
    u = j.get("unit")
    art_src = os.path.join(ROOT, j["artifact"])
    # Script-parameter units: spec-level `params` sidecar, optional per-row
    # override; every distinct instance is compiled (default and -O1).
    sides = [j.get("params")]
    for r in j["rows"]:
        if r.get("params") not in sides:
            sides.append(r.get("params"))
    uplcs = {}
    diags = {}
    for k, side in enumerate(sides):
        for lvl, flag in (("d", []), ("o", ["-O", "1"])):
            out = os.path.join(tmpdir, "%s.%d.%s.uplc" % (u, k, lvl))
            pflag = [] if side is None else ["--params", os.path.join(ROOT, side)]
            rc, log = run([KARDA, "compile", art_src, "-o", out] + flag + pflag,
                          COMPILE_TIMEOUT)
            if rc != 0:
                raise SystemExit("FAIL %s: %s compile exit=%d\n%s"
                                 % (u, lvl, rc, log[:800]))
            uplcs[(side, lvl)] = out
            diags[(side, lvl)] = first_diag(log)
    diag_d = diags[(j.get("params"), "d")]
    diag_o = diags[(j.get("params"), "o")]
    lines = []
    lines.append("battery: %s/%s/%s.log" % (CAMP, os.path.basename(
        os.path.dirname(jsonp)), os.path.basename(jsonp)[:-5]))
    lines.append("unit: %s  corpus-row: %s" % (u, j.get("corpus_row")))
    lines.append("oracle: %s" % json.dumps(j.get("oracle")))
    lines.append("claim: %s" % j.get("claim"))
    if j.get("params"):
        lines.append("params: %s" % j["params"])
    lines.append("compile default exit=0")
    lines.append("  diag: %s" % diag_d)
    lines.append("compile o1 exit=0")
    lines.append("  diag: %s" % diag_o)
    am = rm = 0
    for r in j["rows"]:
        name, want = r["name"], r["artifact"]
        arg = r.get("arg", "")
        side = r.get("params", j.get("params"))
        vd, ed = pluc_verdict(uplcs[(side, "d")], arg)
        vo, eo = pluc_verdict(uplcs[(side, "o")], arg)
        if vd != want or vo != want:
            raise SystemExit(
                "FAIL %s row %s: pluc default=%s o1=%s != artifact %s\n  %s %s"
                % (u, name, vd, vo, want, ed, eo))
        if vd.startswith("ERROR") or vo.startswith("ERROR"):
            raise SystemExit("FAIL %s row %s: evaluator error" % (u, name))
        ok = "OK"
        lines.append("row %s  expect=%s artifact=%s"
                     % (name, r["expect"], want))
        lines.append("  why: %s" % r.get("why", ""))
        lines.append("  arg-sha: %s" % hashlib.sha256(
            arg.encode()).hexdigest())
        lines.append("  default=%s o1=%s %s" % (vd, vo, ok))
        if vd == "reject" and (ed or eo):
            lines.append("  note: %s" % note_of(ed or eo))
        lines.append("  encode: %s" % r.get("encoder", ""))
        if r["expect"] == "accept":
            am += 1
        else:
            rm += 1
    lines.append("rows_tested=%d accepts_matched=%d rejects_matched=%d"
                 % (len(j["rows"]), am, rm))
    lines.append("")
    lines.append("RESULT: CLAIM-VERIFIED")
    lines.append("")
    return "\n".join(lines), (am, rm)


def ledger_batteries():
    """(jsonp, row) for every ledger FAITHFUL/PARTIAL row with a battery."""
    out = []
    for line in open(os.path.join(ROOT, CAMP, "karda-r31-ledger.jsonl")):
        line = line.strip()
        if not line:
            continue
        row = json.loads(line)
        if row.get("class") not in ("FAITHFUL", "PARTIAL"):
            continue
        bat = row.get("battery") or ""
        if not bat.endswith(".log"):
            continue
        jsonp = os.path.join(ROOT, CAMP, bat[:-4] + ".json")
        out.append((jsonp, row))
    return out


def main(argv):
    units = set(argv[1:])
    import tempfile
    fails = 0
    for jsonp, _row in sorted(ledger_batteries()):
        j = json.load(open(jsonp))
        if not j.get("rows"):
            continue
        if units and j.get("unit") not in units:
            continue
        with tempfile.TemporaryDirectory() as tmpdir:
            try:
                out = regen(jsonp, tmpdir)
            except SystemExit as e:
                print(e)
                fails += 1
                continue
            text, (am, rm) = out
            logp = jsonp[:-5] + ".log"
            old = open(logp).read() if os.path.exists(logp) else None
            if old != text:
                open(logp, "w").write(text)
                print("REGEN %s am=%d rm=%d" % (j.get("unit"), am, rm))
            else:
                print("same %s am=%d rm=%d" % (j.get("unit"), am, rm))
    if fails:
        print("%d FAILURES" % fails)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
