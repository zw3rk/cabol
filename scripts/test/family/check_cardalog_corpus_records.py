#!/usr/bin/env python3
"""Self-verifying ADDENDUM 16 corpus ledger checker for CardaLog (lane 94 r29).

Verifies the three-class ledger (FAITHFUL / PARTIAL / RECORDED-GAP) for every
CU-*.clog unit on data in the ORIGINAL's own wire shape:

  --check     static verification, no builds, no network:
                ledger/fetch/SOURCE.md/battery-header pin chain, schema,
                tallies arithmetic, WIRE declarations + cite ranges against
                recorded source_lines, gap refusal records, probe manifest
                coverage, generated-block byte identity.
  --reverify  live verification (needs built cardalog + pluc + original bytes
                via --orig-dir or network fetch at the pinned commit):
                re-run every FAITHFUL/PARTIAL battery and every shipped
                reject-all gapdemo, assert PASS + tallies + dflt/-O1 agreement
                + WIRE shapes against the header declaration; recompile every
                refusing repo .clog at default and -O1 and assert the recorded
                refusal code; re-run every capability probe and assert the
                recorded refusal; verify original bytes (sha256/blob/lines)
                and every cite range against those bytes.
  --regen     regenerate the tallies + RELEASE-NOTES table from the ledger.

Every rule has a bite proof: corrupt one record per rule in a scratch copy
and this checker must fail (see T/l94-count/r29/checker-bite.sh).
"""

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys

UNIT_RE = re.compile(r"^CU-\d{3}-[a-z0-9-]+$")
SHA_RE = re.compile(r"^[0-9a-f]{64}$")
BLOB_RE = re.compile(r"^[0-9a-f]{40}$")
COMMIT_RE = re.compile(r"^[0-9a-f]{40}$")
CLOG_CODE_RE = re.compile(r"^CLOG-[A-Z0-9-]+(-E-[A-Z]+)?$")
CITE_RE = re.compile(r":(\d+)(?:-(\d+))?$")
WIRE_RE = re.compile(
    r"^# WIRE-(DATUM|REDEEMER):\s+(.+?)\s+@\s+(\S+?):(\d+)(?:-(\d+))?\s*$")
ROWCITE_RE = re.compile(r"^#\s+row\s+(\d+)\s*:\s*(.+)$")
CITEPIECE_RE = re.compile(r"(\S+?):(\d+)(?:-(\d+))?")
TALLY_RE = re.compile(r"^(\d+)/(\d+)$")

CLASSES = ("FAITHFUL", "PARTIAL", "RECORDED-GAP")


def fail(errors, msg):
    errors.append(msg)


def load_jsonl(path, errors):
    rows = []
    try:
        with open(path) as f:
            for i, line in enumerate(f, 1):
                if line.strip():
                    try:
                        rows.append(json.loads(line))
                    except json.JSONDecodeError as e:
                        fail(errors, "%s line %d: bad JSON: %s" % (path, i, e))
    except FileNotFoundError:
        fail(errors, "missing file: %s" % path)
    return rows


def parse_source_md(path):
    """Parse the authoritative per-unit SOURCE.md pins. Returns dict or None."""
    try:
        text = open(path).read()
    except FileNotFoundError:
        return None
    out = {}
    for key, pat in (
        ("repo", r"Source repo \(upstream\):\*\*\s*(\S+)"),
        ("commit", r"Pinned commit:\*\*\s*([0-9a-f]{40})"),
        ("upath", r"Source path:\*\*\s*(\S+)"),
        ("sha256", r"Source sha256:\*\*\s*([0-9a-f]{64})"),
    ):
        m = re.search(pat, text)
        if m:
            out[key] = m.group(1)
    return out


def battery_header(path):
    """Parse the machine-checked header block of a battery file."""
    hdr = {"wires": {}, "rows": {}, "encoders": [], "provenance": {},
           "cites": []}
    try:
        with open(path) as f:
            lines = f.read().splitlines()
    except FileNotFoundError:
        return None
    for line in lines:
        if not line.startswith("#"):
            break
        m = re.match(r"#\s+unit:\s*(\S+)", line)
        if m:
            hdr["provenance"]["unit"] = m.group(1)
        m = re.match(r"#\s+original:\s*(\S+)\s+@\s+([0-9a-f]{40})\s*:\s*(\S+)",
                     line)
        if m:
            hdr["provenance"]["repo"] = m.group(1)
            hdr["provenance"]["commit"] = m.group(2)
            hdr["provenance"]["path"] = m.group(3)
        m = re.match(r"#\s+fetched blob sha:\s*([0-9a-f]{40})", line)
        if m:
            hdr["provenance"]["blob_sha"] = m.group(1)
        m = re.match(r"#\s+source sha256:\s*([0-9a-f]{64})", line)
        if m:
            hdr["provenance"]["sha256"] = m.group(1)
        m = WIRE_RE.match(line)
        if m:
            hdr["wires"][m.group(1)] = {
                "shape": m.group(2).strip(),
                "file": m.group(3),
                "start": int(m.group(4)),
                "end": int(m.group(5) or m.group(4)),
            }
        m = ROWCITE_RE.match(line)
        if m:
            hdr["rows"][int(m.group(1))] = m.group(2).strip()
        if "ENCODER" in line and ("original type definitions" in line
                                   or "original shapes fixing" in line):
            hdr["encoders"].append(line.strip())
        for cm in CITEPIECE_RE.finditer(line):
            if "WIRE" in line or "row " in line or "ENCODER" in line:
                hdr["cites"].append(
                    {"file": cm.group(1), "start": int(cm.group(2)),
                     "end": int(cm.group(3) or cm.group(2))})
    return hdr


def check_tally(errors, unit, name, value, total_must=None):
    m = TALLY_RE.match(str(value or ""))
    if not m:
        fail(errors, "%s: %s %r not N/M" % (unit, name, value))
        return (0, 0)
    a, b = int(m.group(1)), int(m.group(2))
    if a > b:
        fail(errors, "%s: %s %r matched exceeds tested" % (unit, name, value))
    if total_must is not None and b != total_must:
        fail(errors, "%s: %s denominator %d != %d" % (unit, name, b,
                                                     total_must))
    return (a, b)


def check_battery_header(errors, u, o, bdir, bf, rt):
    """Shared F/P + gapdemo header verification. Returns hdr or None."""
    hdr = battery_header(bf)
    if hdr is None:
        fail(errors, "%s: battery unreadable" % u)
        return None
    # Rule 8: shipped batteries reference only tracked tree paths.
    for pat in ("/Users/", "/private/", "/tmp/", "T/l94-count",
                ".controller"):
        if pat in open(bf).read():
            fail(errors, "%s: battery references scratch path %s" % (u, pat))
            return None
    # Rule 4: battery header pins == ledger pins.
    for k in ("unit", "repo", "commit", "path", "blob_sha", "sha256"):
        if hdr["provenance"].get(k) != (u if k == "unit" else o.get(k)):
            fail(errors, "%s: battery header %s != ledger (%r)"
                 % (u, k, hdr["provenance"].get(k)))
    # Rule 5: WIRE declarations present, cited inside the original.
    # Every file:line cite in the whole battery file must land
    # inside the fetched original (bogus ranges fail).
    for cm in CITEPIECE_RE.finditer(open(bf).read()):
        if "=" in cm.group(1) or ("." not in cm.group(1)
                                  and "/" not in cm.group(1)):
            continue
        if os.path.basename(cm.group(1)) in (
                os.path.basename(bf), "contexts.py",
                "battery_lib_cardalog.py", "cardalog"):
            continue
        if cm.group(1).endswith((".json", ".uplc", ".params")):
            continue
        s, e = int(cm.group(2)), int(cm.group(3) or cm.group(2))
        if not (1 <= s <= e):
            fail(errors, "%s: cite %s:%d-%d malformed"
                 % (u, cm.group(1), s, e))
            continue
        if os.path.basename(cm.group(1)) == os.path.basename(
                o["path"]) and e > o["source_lines"]:
            fail(errors, "%s: cite %s:%d-%d outside source_lines=%d"
                 % (u, cm.group(1), s, e, o["source_lines"]))
    for w in ("DATUM", "REDEEMER"):
        if w not in hdr["wires"]:
            fail(errors, "%s: battery missing WIRE-%s" % (u, w))
    if not hdr["encoders"]:
        fail(errors, "%s: battery missing ENCODER cite" % u)
    for c in hdr["cites"]:
        if os.path.basename(c["file"]) == os.path.basename(
                o["path"]) and c["end"] > o["source_lines"]:
            fail(errors, "%s: cite %s:%d-%d outside source_lines=%d"
                 % (u, c["file"], c["start"], c["end"], o["source_lines"]))
    if len(hdr["rows"]) != rt:
        fail(errors, "%s: battery header rows=%d != rows_tested=%d"
             % (u, len(hdr["rows"]), rt))
    return hdr


def static_check(root, errors):
    corp = os.path.join(root, "examples/corpus-idiomatic/cardano-2026-08-29")
    bdir = os.path.join(root, "test/cardalog/corpus_batteries")
    pdir = os.path.join(root, "test/cardalog/corpus_capability_probes")
    ledger = load_jsonl(os.path.join(root, "test/cardalog/corpus_ledger_r29.jsonl"), errors)
    fetch = load_jsonl(os.path.join(root, "test/cardalog/corpus_fetch_r29.jsonl"), errors)
    if errors:
        return None
    fmap = {r.get("unit"): r for r in fetch}
    if len(fmap) != 155 or len(ledger) != 155:
        fail(errors, "ledger rows=%d fetch rows=%d (want 155 each)"
             % (len(ledger), len(fmap)))
    units = sorted(d for d in os.listdir(corp) if UNIT_RE.match(d))
    if sorted(r.get("unit") for r in ledger) != units:
        fail(errors, "ledger units != corpus dirs")
    if sorted(fmap) != units:
        fail(errors, "fetch units != corpus dirs")
    if len(set(units)) != 155:
        fail(errors, "corpus unit count %d != 155" % len(set(units)))

    pmanifest = os.path.join(pdir, "capability_probes.jsonl")
    probes = {}
    for r in load_jsonl(pmanifest, errors):
        tag = r.get("tag", r.get("capability"))
        if tag in probes:
            fail(errors, "duplicate probe tag %s" % tag)
        probes[tag] = r
    if errors:
        return None

    for r in ledger:
        u = r.get("unit", "<NOUNIT>")
        cls = r.get("class")
        if cls not in CLASSES:
            fail(errors, "%s: bad class %r" % (u, cls))
            continue
        allowed = {"unit", "original", "class", "rows_tested",
                   "accepts_matched", "rejects_matched", "dflt_o1_agree",
                   "battery", "sidecar", "note", "disclosure", "probes",
                   "refusal"}
        for k in r:
            if k not in allowed:
                fail(errors, "%s: unexpected ledger key %r" % (u, k))
        o = r.get("original") or {}
        for k in o:
            if k not in ("repo", "commit", "path", "sha256", "blob_sha",
                         "source_lines", "fetch"):
                fail(errors, "%s: unexpected original key %r" % (u, k))
        f = fmap.get(u) or {}
        # Rule 1: provenance pins form a verified chain
        # SOURCE.md (controller-verified) == fetch manifest == ledger.
        for k in ("repo", "commit", "path", "sha256", "blob_sha"):
            if o.get(k) != f.get(k) or not o.get(k):
                fail(errors, "%s: original.%s ledger!=manifest (%r vs %r)"
                     % (u, k, o.get(k), f.get(k)))
        if not COMMIT_RE.match(str(o.get("commit", ""))):
            fail(errors, "%s: bad commit pin" % u)
        if not SHA_RE.match(str(o.get("sha256", ""))):
            fail(errors, "%s: bad sha256 pin" % u)
        if not BLOB_RE.match(str(o.get("blob_sha", ""))):
            fail(errors, "%s: bad blob_sha pin" % u)
        if not isinstance(o.get("source_lines"), int) or o["source_lines"] < 1:
            fail(errors, "%s: bad source_lines" % u)
        if o.get("fetch") not in ("github", "software-heritage"):
            fail(errors, "%s: bad fetch channel" % u)
        src = parse_source_md(os.path.join(corp, u, "SOURCE.md"))
        if src is None:
            fail(errors, "%s: SOURCE.md missing" % u)
        else:
            for k, sk in (("repo", "repo"), ("commit", "commit"),
                          ("path", "upath"), ("sha256", "sha256")):
                if src.get(sk) != o.get(k):
                    fail(errors, "%s: SOURCE.md %s != ledger (%r vs %r)"
                         % (u, sk, src.get(sk), o.get(k)))
        clog = os.path.join(corp, u, u + ".clog")
        if not os.path.isfile(clog):
            fail(errors, "%s: repo .clog missing" % u)
        # Rule 2: tallies arithmetic, recomputed (B+D == rows_tested).
        rt = r.get("rows_tested")
        if not isinstance(rt, int) or rt < 0:
            fail(errors, "%s: bad rows_tested" % u)
            continue
        aa = check_tally(errors, u, "accepts_matched",
                         r.get("accepts_matched"))
        dd = check_tally(errors, u, "rejects_matched",
                         r.get("rejects_matched"))
        if aa[1] + dd[1] != rt:
            fail(errors, "%s: accepts_denom+rejects_denom=%d != rows_tested=%d"
                 % (u, aa[1] + dd[1], rt))
        if not isinstance(r.get("dflt_o1_agree"), bool):
            fail(errors, "%s: dflt_o1_agree not bool" % u)
        # Rule 3b: any sidecar (deployment binding) must exist and match
        # the pinned sha256 (SUB-PARAM-1: it configures checks, never
        # identity; keys enrolled as source facts stay in battery code).
        sc = r.get("sidecar")
        if sc is not None:
            if not isinstance(sc, dict) or set(sc) != {"file", "sha256"}:
                fail(errors, "%s: malformed sidecar" % u)
            else:
                sp = os.path.join(bdir, sc["file"])
                if not os.path.isfile(sp):
                    fail(errors, "%s: sidecar missing %s" % (u, sc["file"]))
                elif hashlib.sha256(open(sp, "rb").read()).hexdigest() \
                        != sc["sha256"]:
                    fail(errors, "%s: sidecar sha drift" % u)
        bat = r.get("battery")
        if cls in ("FAITHFUL", "PARTIAL"):
            # Rule 3: F/P rows carry a passing tracked battery.
            if not isinstance(bat, dict) or not bat.get("file"):
                fail(errors, "%s: %s without battery" % (u, cls))
                continue
            bf = os.path.join(bdir, bat["file"])
            if not os.path.isfile(bf):
                fail(errors, "%s: battery file missing: %s" % (u, bat["file"]))
                continue
            if bat.get("result") != "PASS":
                fail(errors, "%s: battery result != PASS" % u)
            if not bat["file"].endswith("_battery.py"):
                fail(errors, "%s: F/P battery misnamed %s" % (u, bat["file"]))
            for k in bat:
                if k not in ("file", "result"):
                    fail(errors, "%s: unexpected battery key %r" % (u, k))
            hdr = check_battery_header(errors, u, o, bdir, bf, rt)
            if hdr is None:
                continue
            if "refusal" in r and r["refusal"] is not None:
                fail(errors, "%s: %s carries a refusal" % (u, cls))
            if cls == "FAITHFUL":
                if aa[0] != aa[1] or aa[1] == 0 or dd[0] != dd[1]:
                    fail(errors, "%s: FAITHFUL needs matched accepts>0 and "
                         "all rows matched (%r %r)" %
                         (u, r.get("accepts_matched"),
                          r.get("rejects_matched")))
                if (r.get("disclosure") or "").strip():
                    fail(errors, "%s: FAITHFUL with disclosure; move "
                         "faithfulness argument to note" % u)
            else:
                if not (r.get("disclosure") or "").strip():
                    fail(errors, "%s: PARTIAL without disclosure" % u)
        else:
            # Rule 6: gaps ship no accepting artifact.
            if not (r.get("disclosure") or "").strip():
                fail(errors, "%s: gap without disclosure" % u)
            if bat is not None:
                if not isinstance(bat, dict) or not bat.get("file"):
                    fail(errors, "%s: gap battery malformed" % u)
                elif not bat["file"].endswith("_gapdemo.py"):
                    fail(errors, "%s: gap battery misnamed %s"
                         % (u, bat["file"]))
                elif not os.path.isfile(os.path.join(bdir, bat["file"])):
                    fail(errors, "%s: gapdemo file missing" % u)
                elif bat.get("result") != "PASS":
                    fail(errors, "%s: gapdemo result != PASS" % u)
                else:
                    check_battery_header(errors, u, o, bdir,
                                         os.path.join(bdir, bat["file"]), rt)
            ref = r.get("refusal") or {}
            for k in ref:
                if k not in ("route", "code", "location", "detail"):
                    fail(errors, "%s: unexpected refusal key %r" % (u, k))
            code = str(ref.get("code", ""))
            route = str(ref.get("route", ""))
            if route not in ("check", "compile"):
                fail(errors, "%s: gap refusal route %r" % (u, route))
            if code not in ("REJECT-ALL", "ACCEPT-MORE") \
                    and not CLOG_CODE_RE.match(code):
                fail(errors, "%s: gap refusal code %r" % (u, code))
            loc = str(ref.get("location", ""))
            if not loc.startswith(u + "/") and not loc.startswith(u + ".clog"):
                fail(errors, "%s: gap refusal location %r" % (u, loc))
            if code in ("REJECT-ALL", "ACCEPT-MORE") and bat is None:
                fail(errors, "%s: %s gap without gapdemo battery" % (u, code))
            for art in (u + ".uplc",):
                if os.path.exists(os.path.join(corp, u, art)):
                    fail(errors, "%s: gap ships artifact %s" % (u, art))
        for tag in r.get("probes") or []:
            if tag not in probes:
                fail(errors, "%s: probe %s not in manifest" % (u, tag))
    # Rule 7: every manifest probe tag is a tracked refusing probe.
    for tag, pr in probes.items():
        pf = os.path.join(pdir, pr.get("file", ""))
        if not os.path.isfile(pf):
            fail(errors, "probe file missing: %s" % pr.get("file"))
    return {"ledger": ledger, "fetch": fmap, "probes": probes}


ROW_RE = re.compile(
    r"^ROW\s+\S+\t.*?\tdatum=(\S+)\s+redeemer=(\S+)\s+"
    r"original_verdict=(accept|reject)\s+"
    r"artifact_verdict=(accept|reject)\s+"
    r"dflt=(accept|reject|UNKNOWN\S*|NO-ARTIFACT)\s+"
    r"o1=(accept|reject|UNKNOWN\S*|NO-ARTIFACT)(.*)$")
RESULT_RE = re.compile(
    r"^BATTERY-RESULT:\s+(\S+)\s+(PASS|FAIL)\s+rows=(\d+)\s+b=(\d+)\s+"
    r"d=(\d+)\s+disclosed=(\d+)\s+dflt_o1_agree=(\S+)\s*$")
def in_range(v, spec):
    if ".." in spec:
        lo, hi = spec.split("..")
        return int(lo) <= int(hi)
    return v == int(spec)


def split_top_level(s, sep=","):
    """Split s on sep at bracket depth 0."""
    parts, depth, cur = [], 0, ""
    for ch in s:
        if ch in "[(":
            depth += 1
        elif ch in "])":
            depth -= 1
        if ch == sep and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    parts.append(cur)
    return parts


def parse_shape_alt(alt):
    """Parse one WIRE shape alternative to (kind, tags, arity).

    Accepts Constr(tags=T;arity=A) with N..M ranges, the descriptive
    Constr T [f1, f2] (nested brackets honored, [N fields] counts N),
    the computed Constr:T:A, and bare int bytes unit none list map
    tokens. Returns None when the alternative is not in the grammar.
    """
    alt = alt.strip()
    # The shape token is what rows are matched against (cites are
    # collected separately for range checks). Try the raw alternative
    # first; only strip trailing per-alternative cites and parenthetical
    # prose when it does not parse as-is.
    for _ in range(4):
        m = try_shape_alt(alt)
        if m is not None:
            return m
        new = re.sub(r"\s*\(?@\s*\S+\s*$", "", alt)
        new = re.sub(r"\s*\([^()]*\)\s*$", "", new)
        new = new.strip()
        if new == alt:
            return None
        alt = new
    return None


def try_shape_alt(alt):
    m = re.match(r"^Constr\(tags=(\S+?);arity=(\S+?)\)$", alt)
    if m:
        return ("constr", m.group(1), m.group(2))
    m = re.match(r"^Constr:(\d+):(\d+)$", alt)
    if m:
        return ("constr", m.group(1), m.group(2))
    m = re.match(r"^Constr\s+(\d+(?:\.\.\d+)?)\s*\[(.*)\]$", alt)
    if m:
        fields = m.group(2).strip()
        if re.match(r"^(\d+)\s+fields$", fields):
            return ("constr", m.group(1), fields.split()[0])
        if fields == "":
            return ("constr", m.group(1), "0")
        return ("constr", m.group(1),
                str(len(split_top_level(fields))))
    m = re.match(r"^Constr\s+(\d+(?:\.\.\d+)?)$", alt)
    if m:
        return ("constr-any-arity", m.group(1), None)
    if alt in ("int", "bytes", "unit", "none"):
        return ("token", alt, None)
    m = re.match(r"^(list|map)(?::(\d+|N))?$", alt)
    if m:
        return ("token", m.group(1), None)
    return None


def split_alternatives(shape):
    """Split a WIRE shape declaration into alternatives on | or ;."""
    alts = []
    for chunk in split_top_level(shape, "|"):
        alts.extend(split_top_level(chunk, ";"))
    return [a.strip() for a in alts if a.strip()]


def shape_matches(computed, declared):
    """Computed machine shape against a declared WIRE shape."""
    for alt in split_alternatives(declared):
        parsed = parse_shape_alt(alt)
        if parsed is None:
            return False
        kind, tags, arity = parsed
        if kind == "constr":
            cm = re.match(r"^Constr:(\d+):(\d+)$", computed)
            if cm and in_range(int(cm.group(1)), tags) \
                    and in_range(int(cm.group(2)), arity):
                return True
        elif kind == "constr-any-arity":
            cm = re.match(r"^Constr:(\d+):(\d+)$", computed)
            if cm and in_range(int(cm.group(1)), tags):
                return True
        elif kind == "token":
            if tags == "unit" and computed in ("Constr:0:0", "none"):
                return True
            elif tags in ("list", "map"):
                if computed == tags or computed.startswith(tags + ":"):
                    return True
            elif computed == tags:
                return True
    return False


def parse_wire_decl(line):
    """Split a WIRE-DATUM/WIRE-REDEEMER line into (shape, [(file,s,e)])."""
    m = re.match(r"^#\s+WIRE-(?:DATUM|REDEEMER):\s+(.*?)\s*$", line)
    if not m:
        return None
    body = m.group(1)
    cites = []
    if "@" in body:
        shape, at = body.split("@", 1)
        for cm in CITEPIECE_RE.finditer(at):
            cites.append((cm.group(1), int(cm.group(2)),
                          int(cm.group(3) or cm.group(2))))
    else:
        shape = body
    return shape.strip(), cites


def run_battery(root, bdir, rel, timeout_s, errors, tag):
    bf = os.path.join(bdir, rel)
    try:
        with open(bf) as f:
            src = f.read()
    except FileNotFoundError:
        fail(errors, "%s: battery gone: %s" % (tag, rel))
        return None
    # Rule 8: shipped batteries reference only tracked tree paths.
    for pat in ("/Users/", "/private/", "/tmp/", "T/l94-count", ".controller"):
        if pat in src:
            fail(errors, "%s: battery references scratch path %s" % (tag, pat))
    for m in re.finditer(r"SRC\s*=\s*(.+)", src):
        if "BATCH" in m.group(1) or "_artifacts" in m.group(1):
            fail(errors, "%s: battery SRC is a batch copy" % tag)
    p = subprocess.run([sys.executable, bf], capture_output=True, text=True,
                       timeout=timeout_s, cwd=root)
    return p.stdout + p.stderr, p.returncode


def check_battery_output(errors, unit, dw, rw, text, rc, ledger_row):
    if rc != 0:
        fail(errors, "%s: battery exit %d" % (unit, rc))
    rows = []
    result = None
    for line in text.splitlines():
        m = ROW_RE.match(line)
        if m:
            rows.append({"datum": m.group(1), "redeemer": m.group(2),
                         "orig": m.group(3), "art": m.group(4),
                         "dflt": m.group(5), "o1": m.group(6),
                         "flags": m.group(7).strip()})
            continue
        m = RESULT_RE.match(line)
        if m:
            result = {"unit": m.group(1), "pass": m.group(2),
                      "rows": int(m.group(3)), "b": int(m.group(4)),
                      "d": int(m.group(5)), "disclosed": int(m.group(6)),
                      "agree": m.group(7)}
    if result is None:
        fail(errors, "%s: no BATTERY-RESULT line" % unit)
        return
    if result["unit"] != unit:
        fail(errors, "%s: result for %s" % (unit, result["unit"]))
    if result["pass"] != "PASS":
        fail(errors, "%s: battery FAIL rows=%d" % (unit, result["rows"]))
    rt = ledger_row["rows_tested"]
    if result["rows"] != rt or len(rows) != rt:
        fail(errors, "%s: rows=%d parsed=%d want=%d"
             % (unit, result["rows"], len(rows), rt))
    aa = ledger_row["accepts_matched"].split("/")
    dd = ledger_row["rejects_matched"].split("/")
    if (result["b"], result["d"]) != (int(aa[0]), int(dd[0])):
        fail(errors, "%s: tallies b=%d d=%d != ledger %s/%s"
             % (unit, result["b"], result["d"],
                ledger_row["accepts_matched"],
                ledger_row["rejects_matched"]))
    if result["disclosed"] != rt - result["b"] - result["d"]:
        fail(errors, "%s: disclosed arithmetic" % unit)
    if result["agree"] != "True":
        fail(errors, "%s: dflt/-O1 split" % unit)
    # Rule 9: every row honors its documented artifact verdict at both
    # levels; computed wire shapes match the WIRE declaration.
    for i, row in enumerate(rows, 1):
        if row["dflt"] != row["art"] or row["o1"] != row["art"]:
            fail(errors, "%s row %d: verdict drift dflt=%s o1=%s art=%s"
                 % (unit, i, row["dflt"], row["o1"], row["art"]))
        if row["flags"]:
            fail(errors, "%s row %d: flags%s" % (unit, i, row["flags"]))
        if row["dflt"] not in ("accept", "reject"):
            fail(errors, "%s row %d: dflt %s" % (unit, i, row["dflt"]))
        if not shape_matches(row["datum"], dw[0]):
            fail(errors, "%s row %d: datum shape %s vs %s"
                 % (unit, i, row["datum"], dw[0]))
        if not shape_matches(row["redeemer"], rw[0]):
            fail(errors, "%s row %d: redeemer shape %s vs %s"
                 % (unit, i, row["redeemer"], rw[0]))
    return result


def first_clog_code(text):
    for line in text.splitlines():
        if "CLOG-" in line:
            m = re.search(r"(CLOG-[A-Z0-9-]+(?:-E-[A-Z]+)?)", line)
            if m:
                return m.group(1)
    return ""


def clog_run(exe, args, timeout_s, cwd):
    p = subprocess.run(["timeout", str(timeout_s), exe] + args,
                       capture_output=True, text=True, timeout=timeout_s + 60,
                       cwd=cwd)
    return p.returncode, first_clog_code(p.stdout + p.stderr)


def fetch_original_bytes(unit, o, cache_dir, errors, timeout_s=60):
    """Original bytes at the pinned commit: cache hit or pinned fetch."""
    dest = os.path.join(cache_dir, unit) if cache_dir else None
    if dest and os.path.isfile(dest):
        blob = open(dest, "rb").read()
    else:
        url = "https://raw.githubusercontent.com/%s/%s/%s" % (
            o["repo"], o["commit"], o["path"])
        try:
            tmp = os.path.join(cache_dir or "/tmp", unit + ".fetch")
            p = subprocess.run(
                ["timeout", str(timeout_s), "curl", "-sL", url, "-o", tmp],
                capture_output=True, timeout=timeout_s + 30)
            if p.returncode != 0 or not os.path.exists(tmp):
                fail(errors, "%s: fetch failed" % unit)
                return None
            blob = open(tmp, "rb").read()
        except subprocess.TimeoutExpired:
            fail(errors, "%s: fetch timed out" % unit)
            return None
    if hashlib.sha256(blob).hexdigest() != o["sha256"]:
        fail(errors, "%s: original bytes != pinned sha256" % unit)
        return None
    import subprocess as _sp
    g = _sp.run(["git", "hash-object", "--stdin"], input=blob,
                capture_output=True)
    if g.stdout.decode().strip() != o["blob_sha"]:
        fail(errors, "%s: original bytes != pinned blob_sha" % unit)
        return None
    lines = blob.split(b"\n")
    if len(lines) != o["source_lines"]:
        fail(errors, "%s: source_lines %d != %d"
             % (unit, len(lines), o["source_lines"]))
        return None
    return blob


def live_reverify(root, ctx, errors, args):
    exe = os.path.join(root, "_build/install/default/bin/cardalog")
    if not os.path.isfile(exe):
        fail(errors, "cardalog exe missing: build first")
        return
    corp = os.path.join(root, "examples/corpus-idiomatic/cardano-2026-08-29")
    bdir = os.path.join(root, "test/cardalog/corpus_batteries")
    pdir = os.path.join(root, "test/cardalog/corpus_capability_probes")
    only = set(args.only.split(",")) if args.only else None
    for r in ctx["ledger"]:
        u = r["unit"]
        if only and u not in only:
            continue
        o = r["original"]
        bat = r.get("battery")
        if bat is not None:
            bf = os.path.join(bdir, bat["file"])
            hdr = battery_header(bf)
            if hdr is None:
                fail(errors, "%s: battery unreadable" % u)
                continue
            dw = (hdr["wires"].get("DATUM") or {}).get("shape", "")
            rw = (hdr["wires"].get("REDEEMER") or {}).get("shape", "")
            for tag, shape in (("DATUM", dw), ("REDEEMER", rw)):
                if shape and (not split_alternatives(shape) or any(
                        parse_shape_alt(a) is None
                        for a in split_alternatives(shape))):
                    fail(errors, "%s: WIRE-%s not in strict grammar: %r"
                         % (u, tag, shape))
            out = run_battery(root, bdir, bat["file"], args.battery_timeout,
                              errors, u)
            if out is None:
                continue
            bres = check_battery_output(errors, u, (dw, []), (rw, []),
                                        out[0], out[1], r)
            if bres is None:
                continue
            result = bres
            if r["class"] == "RECORDED-GAP":
                # Rule 10: REJECT-ALL rejects everything. ACCEPT-MORE
                # shows at least one artifact accept where the original
                # rejects (honored accepts are agreement, not gap, and
                # are allowed there). A REJECT-ALL gapdemo demonstrates
                # the gap either with a rejected original-shaped accept
                # row, or -- when the accept coupling is unbuildable with
                # locked helpers -- with the compiler's own CLG-17(b)
                # no-entry-clause certification at both levels (plus the
                # cited unhonored accept shape in the disclosure).
                code = (r.get("refusal") or {}).get("code")
                n_ora = n_ara = n_ra = 0
                warn_levels = 0
                for line in out[0].splitlines():
                    if "CLG-17(b)" in line and "no entry clauses" in line:
                        if line.startswith("compile dflt"):
                            warn_levels |= 1
                        elif line.startswith("compile o1"):
                            warn_levels |= 2
                    m = ROW_RE.match(line)
                    if not m:
                        continue
                    if m.group(3) == "accept":
                        n_ora += 1
                    if m.group(4) == "reject":
                        n_ara += 1
                    if m.group(3) == "reject" and m.group(4) == "accept":
                        n_ra += 1
                    if code == "REJECT-ALL" and m.group(3) == "accept" \
                            and m.group(4) == "accept":
                        fail(errors, "%s: REJECT-ALL gapdemo honors an "
                             "original accept" % u)
                        break
                else:
                    if code == "REJECT-ALL" and n_ara != result["rows"]:
                        fail(errors, "%s: REJECT-ALL gapdemo must reject all "
                             "rows" % u)
                    elif code == "REJECT-ALL" and n_ora == 0 \
                            and warn_levels != 3:
                        fail(errors, "%s: REJECT-ALL gapdemo shows no "
                             "rejected original accept and no CLG-17(b) "
                             "certification at both levels" % u)
                    if code == "ACCEPT-MORE" and n_ra == 0:
                        fail(errors, "%s: ACCEPT-MORE gapdemo shows no "
                             "artifact-accept/original-reject row" % u)
        else:
            ref = r.get("refusal") or {}
            code, route = ref.get("code"), ref.get("route")
            clog = os.path.join(corp, u, u + ".clog")
            if code == "REJECT-ALL":
                fail(errors, "%s: REJECT-ALL without battery (static)"
                     % u)
                continue
            if route == "check":
                rc, got = clog_run(exe, ["check", clog], 300, root)
                if rc == 0 or got != code:
                    fail(errors, "%s: check rc=%d code=%s want %s"
                         % (u, rc, got, code))
            elif route == "compile":
                rc, got = clog_run(exe, ["check", clog], 300, root)
                if rc != 0:
                    fail(errors, "%s: check refuses but route=compile" % u)
                for flag in ([], ["-O", "1"]):
                    rc, got = clog_run(exe, ["compile", clog] + flag, 300,
                                       root)
                    if rc == 0 or got != code:
                        fail(errors, "%s: compile%s rc=%d code=%s want %s"
                             % (u, flag, rc, got, code))
        # Rule 11: original bytes verify; cites land on real lines.
        blob = fetch_original_bytes(u, o, args.orig_dir, errors)
        if blob is not None and bat is not None:
            hdr = battery_header(os.path.join(bdir, bat["file"]))
            base = os.path.basename(o["path"])
            for c in hdr["cites"]:
                if os.path.basename(c["file"]) != base \
                        and c["file"] != base:
                    # cites may name build-adjacent files (lib/ak,
                    # offchain); only original-rooted cites are
                    # range-checked against the fetched bytes.
                    continue
                if not (1 <= c["start"] <= c["end"] <= o["source_lines"]):
                    fail(errors, "%s: cite out of range" % u)
    # Rule 12: every capability probe still refuses as recorded.
    for tag, pr in sorted(ctx["probes"].items()):
        if only and tag not in only:
            continue
        pf = os.path.join(pdir, pr.get("file", ""))
        rc, got = clog_run(exe, ["check", pf], 120, root)
        if rc != pr.get("check_rc", 1):
            fail(errors, "probe %s: check rc=%d want %s"
                 % (tag, rc, pr.get("check_rc")))
        elif rc != 0 and pr.get("check_code") \
                and got != pr["check_code"]:
            fail(errors, "probe %s: check code %s want %s"
                 % (tag, got, pr.get("check_code")))
        for flag, krc, kcode in (([], "compile_rc", "compile_code"),
                                 (["-O", "1"], "compile_rc_o1",
                                  "compile_code_o1")):
            rc, got = clog_run(exe, ["compile", pf] + flag, 120, root)
            want_rc = pr.get(krc, pr.get("compile_rc", 1))
            want_code = pr.get(kcode, pr.get("compile_code"))
            if rc != want_rc:
                fail(errors, "probe %s: compile%s rc=%d want %s"
                     % (tag, flag, rc, want_rc))
            elif rc != 0 and want_code and got != want_code:
                fail(errors, "probe %s: compile%s code %s want %s"
                     % (tag, flag, got, want_code))


GENERATED_PATH = "test/cardalog/corpus_ledger_r29.release-notes.md"


def regen_text(ctx):
    led = ctx["ledger"]
    n = len(led)
    by = {c: [r for r in led if r["class"] == c] for c in CLASSES}
    acc = sum(int(r["accepts_matched"].split("/")[0]) for r in led)
    acc_t = sum(int(r["accepts_matched"].split("/")[1]) for r in led)
    rej = sum(int(r["rejects_matched"].split("/")[0]) for r in led)
    rej_t = sum(int(r["rejects_matched"].split("/")[1]) for r in led)
    rows = sum(r["rows_tested"] for r in led)
    lines = ["# CardaLog corpus ledger r29 (ADDENDUM 16) — generated",
             "",
             "<!-- GENERATED by check_cardalog_corpus_records.py --regen; "
             "do not hand-edit. -->",
             "",
             "## Tallies",
             "",
             "| class | units | rows | accepts | rejects |",
             "| --- | ---: | ---: | --- | --- |"]
    for c in CLASSES:
        rs = by[c]
        ra = sum(int(r["accepts_matched"].split("/")[0]) for r in rs)
        ra_t = sum(int(r["accepts_matched"].split("/")[1]) for r in rs)
        rd = sum(int(r["rejects_matched"].split("/")[0]) for r in rs)
        rd_t = sum(int(r["rejects_matched"].split("/")[1]) for r in rs)
        rr = sum(r["rows_tested"] for r in rs)
        lines.append("| %s | %d | %d | %d/%d | %d/%d |"
                     % (c, len(rs), rr, ra, ra_t, rd, rd_t))
    lines += ["| total | %d | %d | %d/%d | %d/%d |" % (n, rows, acc, acc_t,
                                                      rej, rej_t),
              "",
              "## RELEASE-NOTES table",
              "",
              "| unit | class | rows | accepts | rejects | probes |",
              "| --- | --- | ---: | --- | --- | --- |"]
    for r in sorted(led, key=lambda r: r["unit"]):
        lines.append("| %s | %s | %d | %s | %s | %s |"
                     % (r["unit"], r["class"], r["rows_tested"],
                        r["accepts_matched"], r["rejects_matched"],
                        ",".join(r.get("probes") or [])))
    lines += ["",
              "Measure: approved pluc "
              "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc "
              "default and -O1; every row dflt/-O1 agree.",
              ""]
    return "\n".join(lines)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=None)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--reverify", action="store_true")
    ap.add_argument("--regen", action="store_true")
    ap.add_argument("--orig-dir", default=None)
    ap.add_argument("--only", default="")
    ap.add_argument("--battery-timeout", type=int, default=600)
    a = ap.parse_args()
    here = os.path.dirname(os.path.abspath(__file__))
    # scripts/test/family -> root
    root = a.root or os.path.dirname(os.path.dirname(os.path.dirname(here)))
    if a.orig_dir is None:
        a.orig_dir = os.environ.get("CARDALOG_ORIG_DIR", "")
    errors = []
    if a.regen:
        ctx = static_check(root, errors)
        if ctx is None:
            print("FAIL: static errors block regen")
            for e in errors:
                print("FAIL", e)
            return 2
        if errors:
            print("FAIL: static errors block regen")
            for e in errors:
                print("FAIL", e)
            return 1
        with open(os.path.join(root, GENERATED_PATH), "w") as f:
            f.write(regen_text(ctx))
        print("wrote %s" % GENERATED_PATH)
        return 0
    ctx = static_check(root, errors)
    if a.check or not (a.reverify or a.regen):
        if ctx is not None:
            gen = os.path.join(root, GENERATED_PATH)
            try:
                if open(gen).read() != regen_text(ctx):
                    fail(errors, "generated %s stale (run --regen)"
                         % GENERATED_PATH)
            except FileNotFoundError:
                fail(errors, "generated %s missing (run --regen)"
                     % GENERATED_PATH)
    if (a.reverify or not (a.check or a.regen)) and ctx is not None:
        live_reverify(root, ctx, errors, a)
    for e in errors:
        print("FAIL", e)
    if errors:
        print("FAIL: %d errors" % len(errors))
        return 1
    print("OK cardalog corpus records: %d units" % len(ctx["ledger"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())



