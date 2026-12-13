"""Shared dual-verdict corpus battery harness (lane 99 r30 B6 self-verifying gate).

Batteries build `cases` as 6-tuples::

    (name, data, datum_obj, redeemer_obj, orig, art)

`data` is the applied ScriptContext; `datum_obj`/`redeemer_obj` are the
exact Data objects fed (None when the row carries no datum / a datum-less
spend). `orig`/`art` are "accept"/"reject" verdicts: the ORIGINAL's own
verdict (its execution or a source-derived oracle with a file:line cite in
the trailing row comment) and the documented artifact verdict.

`run_cases` compiles the unit (default and -O1, approved pluc only),
runs every row, prints one machine-readable ROW line per row with the
ACTUAL fed wire shapes computed from the fed objects (never author-typed
strings), and prints the BATTERY-RESULT summary the checker parses.
The datum shape is read off the script-info datum of the CONTEXT
ACTUALLY FED (spending rows: the embedded datum or none; non-spending
rows: none); the tuple's datum_obj shape is printed separately as
datumobj so the checker requires agreement on spending rows.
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


def fed_datum_shape(data):
    """Wire shape of the datum in the fed ScriptContext's script-info.

    Spending (Constr 1 [ref, Maybe datum]): the embedded datum's shape,
    or "none" for a datum-less spend. Any non-spending purpose carries no
    datum in script-info, so "none". "unknown" on malformed input (the
    checker fails it: no WIRE list admits "unknown")."""
    try:
        if data.__class__.__name__ != "Constr" or len(data.fields) != 3:
            return "unknown"
        si = data.fields[2]
        if si.__class__.__name__ != "Constr":
            return "unknown"
        if si.tag != 1 or len(si.fields) != 2:
            return "none"
        maybe = si.fields[1]
        if maybe.__class__.__name__ != "Constr":
            return "unknown"
        if maybe.tag == 0 and len(maybe.fields) == 1:
            return wire_shape(maybe.fields[0])
        if maybe.tag == 1 and len(maybe.fields) == 0:
            return "none"
        return "unknown"
    except Exception:
        return "unknown"


def fed_redeemer_shape(data):
    """Wire shape of the redeemer in the fed ScriptContext (field 1).

    Lane 99 r32 B7: the tuple's declared redeemer must be the context's
    fed redeemer — a row whose context feeds Refund while the tuple
    declares Claim is a fed-vs-declared divergence, never an honest row.
    "unknown" on malformed input (the checker fails it)."""
    try:
        if data.__class__.__name__ != "Constr" or len(data.fields) != 3:
            return "unknown"
        return wire_shape(data.fields[1])
    except Exception:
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
    # PV11 integer Case traps on an out-of-range constructor tag.
    # The pinned evaluator emits this bare diagnostic without an error prefix.
    if (p.returncode == 6 and not p.stdout
            and p.stderr == "Case out of bounds: Invalid case on builtin constant\n"):
        return "reject"
    if p.returncode != 0 and ("error" in blob.lower()
                              or "fail" in blob.lower()):
        return "reject"
    return "UNKNOWN:" + blob[:160].replace(chr(10), " ")


def _render(data):
    import contexts as C
    return C.render_arg(data)


def firstline(p):
    return (p.stderr.strip().splitlines() or [""])[0][:200]


def _sha256_file(path):
    import hashlib
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def compile_levels(exe, src, outdir, unit, tag, cwd, extra=()):
    """Compile default and -O1. `extra` appends CLI flags (e.g. --params sidecar).

    Lane 99 r32 B7: the battery prints the release CLI identity it
    actually ran (path + sha256) and the unit source it compiled, so the
    checker ties the run to the real compiler and the real unit (a
    battery pointed at another source/compiler prints another identity
    and fails the pin)."""
    os.makedirs(outdir, exist_ok=True)
    try:
        cli_sha = _sha256_file(exe)
    except OSError:
        cli_sha = "missing"
    print("cli %s sha=%s" % (exe, cli_sha), flush=True)
    print("src %s" % src, flush=True)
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
        ds, do, rs = (fed_datum_shape(data), wire_shape(datum),
                      wire_shape(redeemer))
        # Lane 99 r32 B7: the fed redeemer is derived from the context
        # actually fed (field 1), never trusted from the tuple. A row
        # whose fed redeemer differs from the declared one fails here,
        # so a fed-vs-declared swap can never be an honored row.
        frs = fed_redeemer_shape(data)
        got = {lvl: (run(arts[lvl], data, prefix) if arts[lvl]
                     else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
        flag = ""
        if got["dflt"] != got["o1"]:
            agree = False
            flag += " DFLT-O1-SPLIT"
        if got["dflt"] != art or got["o1"] != art:
            fails += 1
            flag += " ART-MISMATCH"
        if frs != rs:
            fails += 1
            flag += " FED-REDEEMER-DIVERGENCE"
        if orig == "accept" and art == "accept":
            b += 1
        elif orig == "reject" and art == "reject":
            d += 1
        else:
            disclosed += 1
        print("ROW %s\t%s\tdatum=%s datumobj=%s redeemer=%s fedredeemer=%s "
              "original_verdict=%s artifact_verdict=%s dflt=%s o1=%s%s"
              % (tag, name, ds, do, rs, frs, orig, art, got["dflt"],
                 got["o1"], flag),
              flush=True)
    ok = (fails == 0 and agree)
    print("BATTERY-RESULT: %s %s rows=%d b=%d d=%d disclosed=%d "
          "dflt_o1_agree=%s" % (unit, "PASS" if ok else "FAIL",
                                len(cases), b, d, disclosed, agree),
          flush=True)
    return 0 if ok else 1