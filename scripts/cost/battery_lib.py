"""Shared dual-verdict corpus battery harness (lane 99 r30 B6 self-verifying gate).

Batteries build `cases` as 6-tuples::

    (name, data, datum_obj, redeemer_obj, orig, art)

`data` is the applied ScriptContext; `datum_obj`/`redeemer_obj` are the
exact Data objects fed (None when the row carries no datum / a datum-less
spend). `orig`/`art` are "accept"/"reject" verdicts: the ORIGINAL's own
verdict (its execution or a source-derived oracle with a file:line cite in
the trailing row comment) and the documented artifact verdict.

`run_battery` compiles the unit (default and -O1, approved pluc only),
runs every row, prints one machine-readable ROW line per row with the
ACTUAL fed wire shapes computed from the objects (never author-typed
strings), and prints the BATTERY-RESULT summary the checker parses.
The checker tallies rows independently and compares datum/redeemer shapes
against the battery's `# WIRE-DATUM:` / `# WIRE-REDEEMER:` header
declaration, so a battery that feeds the artifact's wire shape instead of
the original's fails the gate.
"""
import os
import subprocess

PLUC = ("/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-"
        "pluc-0.1.0/bin/pluc")


def wire_shape(v):
    """Machine wire shape of one fed Data value (computed, not declared)."""
    if v is None:
        return "none"
    cls = v.__class__.__name__
    if cls == "Constr":
        return "Constr:%d:%d" % (v.tag, len(v.fields))
    if cls == "Integer":
        return "int"
    if cls == "Bytes":
        return "bytes"
    if cls == "List":
        return "list:%d" % len(v.items)
    if cls == "Map":
        return "map:%d" % len(v.pairs)
    return "unknown"


def run(uplc, data, prefix=None):
    cmd = [PLUC, "--timeout", "25", uplc]
    if prefix is not None:
        cmd += ["--arg", prefix]
    cmd += ["--arg", _render(data)]
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout:
        return "accept"
    if p.returncode != 0 and ("error" in blob.lower()
                              or "fail" in blob.lower()):
        return "reject"
    return "UNKNOWN:" + blob[:160].replace(chr(10), " ")


def _render(data):
    import contexts as C
    return C.render_arg(data)


def firstline(p):
    return (p.stderr.strip().splitlines() or [""])[0][:200]


def compile_levels(exe, src, outdir, unit, tag, cwd, extra=()):
    """Compile default and -O1. `extra` appends CLI flags (e.g. --params sidecar)."""
    os.makedirs(outdir, exist_ok=True)
    ck = subprocess.run([exe, "check", src], capture_output=True,
                        text=True, timeout=300, cwd=cwd)
    print("check %s rc=%d %s" % (tag, ck.returncode, firstline(ck)),
          flush=True)
    arts = {}
    for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
        out = os.path.join(outdir, "%s.%s.uplc" % (unit, lvl))
        if os.path.exists(out):
            os.remove(out)
        p = subprocess.run([exe, "compile"] + flag + [src] + list(extra)
                           + ["-o", out],
                           capture_output=True, text=True, timeout=300,
                           cwd=cwd)
        arts[lvl] = out if os.path.exists(out) else None
        print("compile %s rc=%d %s" % (lvl, p.returncode, firstline(p)),
              flush=True)
    return arts


def run_cases(tag, unit, cases, arts, prefix=None):
    """Run dual-verdict cases, print ROW lines + BATTERY-RESULT. Returns rc.

    `prefix` is an extra pluc --arg rendered verbatim before the ScriptContext
    (factory-route parameter ABI: the applied instance argument).
    """
    b = d = disclosed = 0
    agree = True
    fails = 0
    for name, data, datum, redeemer, orig, art in cases:
        ds, rs = wire_shape(datum), wire_shape(redeemer)
        got = {lvl: (run(arts[lvl], data, prefix) if arts[lvl]
                     else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
        flag = ""
        if got["dflt"] != got["o1"]:
            agree = False
            flag += " DFLT-O1-SPLIT"
        if got["dflt"] != art or got["o1"] != art:
            fails += 1
            flag += " ART-MISMATCH"
        if orig == "accept" and art == "accept":
            b += 1
        elif orig == "reject" and art == "reject":
            d += 1
        else:
            disclosed += 1
        print("ROW %s\t%s\tdatum=%s redeemer=%s original_verdict=%s "
              "artifact_verdict=%s dflt=%s o1=%s%s"
              % (tag, name, ds, rs, orig, art, got["dflt"],
                 got["o1"], flag),
              flush=True)
    ok = (fails == 0 and agree)
    print("BATTERY-RESULT: %s %s rows=%d b=%d d=%d disclosed=%d "
          "dflt_o1_agree=%s" % (unit, "PASS" if ok else "FAIL",
                                len(cases), b, d, disclosed, agree),
          flush=True)
    return 0 if ok else 1