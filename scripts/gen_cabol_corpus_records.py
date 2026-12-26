#!/usr/bin/env python3
"""Generate the CABOL corpus ledger (ADDENDUM 16).

Reads the checked-in wire-shape audit (cabol-ledger/audit-inputs.jsonl),
the battery module (scripts/cabol_corpus_batteries.py), unit SOURCE.md
pins, and units.jsonl, and writes cabol-ledger/records.jsonl — one row per
unit with class FAITHFUL / PARTIAL / RECORDED GAP.

Class rule (from battery expects):
  FAITHFUL     every row agrees, >=1 preserved ACCEPT, >=1 preserved
               REJECT, no gap rows
  PARTIAL      >=1 preserved ACCEPT (source-accepting invocation agrees)
  RECORDED GAP otherwise (fail-closed / untranslatable / no artifact)

Recorded execution verdicts come from the runner output
(build/cabol-corpus-batteries/battery_results.jsonl) when present,
else null.

Usage: python3 scripts/gen_cabol_corpus_records.py [--check]
  --check: regenerate to a temp string and diff against records.jsonl.
"""

import argparse
import hashlib
import json
import os
import re
import sys
import tempfile

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO, "scripts"))
import cabol_corpus_batteries as B  # noqa: E402

CORPUS = os.path.join(REPO, "examples", "corpus-idiomatic",
                      "cardano-2026-08-29")
LEDGER = os.path.join(CORPUS, "cabol-ledger")
UNITS = os.path.join(REPO, "corpus-idiomatic", "cardano-2026-08-29",
                     "units.jsonl")
RESULTS = os.path.join(REPO, "_build", "cabol-corpus-batteries",
                       "battery_results.jsonl")
BASE_COMMIT = "bd9aa099f7"
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def _norm_key(k):
    k = k.strip().strip("*").strip().lower().rstrip(":").strip()
    return {
        "source repo (upstream)": "source-repo",
        "source repo": "source-repo",
        "pinned commit": "source-commit",
        "source path": "source-path",
        "source sha256": "source-sha256",
        "license": "license",
        "corpus row id": "corpus-row",
        "campaign base commit": "base-commit",
        "translation date": "date",
        "unit-id": "unit-id",
        "unit id": "unit-id",
    }.get(k, k)


def parse_source_md(path):
    pins = {}
    txt = open(path, errors="replace").read()
    import re as _re
    for m in _re.finditer(r"^- \*\*(.+?):\*\*\s*(.*?)\s*$", txt, _re.M):
        pins[_norm_key(m.group(1))] = m.group(2)
    for m in _re.finditer(r"^- ([a-z][\w-]*):\s*(.*?)\s*$", txt, _re.M):
        pins.setdefault(_norm_key(m.group(1)), m.group(2))
    return pins


def cabol_section(path):
    txt = open(path, errors="replace").read()
    m = re.search(r"## cabol\n(.*?)(?=\n## |\Z)", txt, re.S)
    if not m:
        return None
    start = txt[:m.start()].count("\n") + 2
    end = start + m.group(1).count("\n")
    return {"text": m.group(1), "start": start, "end": end}


def classify(rows):
    agree = all(r["expect_original"] == r["expect_cabol"] for r in rows)
    has_accept = any(r["expect_original"] == "ACCEPT" and
                     r["expect_cabol"] == "ACCEPT" and r["kind"] == "wire"
                     for r in rows)
    has_reject = any(r["expect_original"] == "REJECT" and
                     r["expect_cabol"] == "REJECT" for r in rows)
    has_gap = any(r["kind"] == "gap" for r in rows)
    if agree and has_accept and has_reject and not has_gap:
        return "FAITHFUL"
    if has_accept:
        return "PARTIAL"
    return "RECORDED GAP"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()

    units = {}
    with open(UNITS) as f:
        for line in f:
            line = line.strip()
            if line:
                u = json.loads(line)
                if u.get("unit_id"):
                    units[u["unit_id"]] = u
    audits = {}
    with open(os.path.join(LEDGER, "audit-inputs.jsonl")) as f:
        for line in f:
            line = line.strip()
            if line:
                a = json.loads(line)
                audits[a["unit_id"]] = a
    observed = {}
    if not os.path.isfile(RESULTS):
        print("FAIL no battery results: %s (run the batteries first; "
              "records must not ship null verdicts)" % RESULTS)
        return 1
    with open(RESULTS) as f:
        for line in f:
            line = line.strip()
            if line:
                r = json.loads(line)
                observed[(r["unit_id"], r["level"], r["battery"])] = r

    dirs = sorted(d for d in os.listdir(CORPUS)
                  if os.path.isdir(os.path.join(CORPUS, d))
                  and d.startswith("CU-"))
    missing = []
    records = []
    for uid in dirs:
        udir = os.path.join(CORPUS, uid)
        files = sorted(os.listdir(udir))
        artifact = os.path.join(udir, uid + ".cabol")
        pins = parse_source_md(os.path.join(udir, "SOURCE.md"))
        sec = cabol_section(os.path.join(udir, "LIMITATIONS.md"))
        urow = units.get(uid, {})
        usrc = urow.get("source", {})
        audit = audits.get(uid, {})
        rows = B.BATTERIES.get(uid, [])
        batteries = []
        for r in rows:
            o_d = observed.get((uid, "default", r["battery"]))
            o_o = observed.get((uid, "O1", r["battery"]))
            for level, o in (("default", o_d), ("O1", o_o)):
                if o is None:
                    missing.append("%s@%s/%s: no executed row" %
                                   (uid, level, r["battery"]))
                elif not o.get("verdict"):
                    missing.append("%s@%s/%s: null verdict" %
                                   (uid, level, r["battery"]))
                elif o.get("verdict") == "ERROR":
                    missing.append("%s@%s/%s: %s" %
                                   (uid, level, r["battery"],
                                    o.get("error", "verdict ERROR")))
            batteries.append({
                "battery": r["battery"],
                "expect_cabol": r["expect_cabol"],
                "expect_original": r["expect_original"],
                "kind": r["kind"],
                "note": r["note"],
                "verdict_default": (o_d or {}).get("verdict"),
                "verdict_o1": (o_o or {}).get("verdict"),
            })
        gaps = [{"battery": r["battery"], "note": r["note"]}
                for r in rows if r["kind"] == "gap"]
        uncomp = B.UNCOMPILABLE.get(uid)
        if uncomp is not None and rows:
            print("unit %s is UNCOMPILABLE but lists battery rows" % uid)
            return 1
        records.append({
            "uncompilable": uncomp,
            "artifact": ("examples/corpus-idiomatic/cardano-2026-08-29/" +
                         uid + "/" + uid + ".cabol"),
            "artifact_sha256": (sha256_file(artifact)
                                if os.path.isfile(artifact) else None),
            "batteries": batteries,
            "class": classify(rows) if rows else "RECORDED GAP",
            "compiler_base": BASE_COMMIT,
            "files": files,
            "gaps": gaps,
            "limitations_cabol_lines": ([sec["start"], sec["end"]]
                                        if sec else None),
            "placeholders": (audit.get("placeholders") or []),
            "pluc": PLUC,
            "purpose": audit.get("script_purpose"),
            "schema": "cabol.corpus-record.v1",
            "source_commit": pins.get("source-commit",
                                      usrc.get("commit")),
            "source_path": pins.get("source-path", usrc.get("path")),
            "source_repo": pins.get("source-repo", usrc.get("repo")),
            "source_sha256": pins.get(
                "source-sha256", urow.get("source_sha256")),
            "unit_id": uid,
            "units_jsonl_row": bool(uid in units),
        })
    if missing:
        print("FAIL %d batteries lack executed verdicts "
              "(records must not ship nulls):" % len(missing))
        for m in missing[:20]:
            print("FAIL " + m)
        return 1
    # units.jsonl rows without dirs: selected-but-untranslated
    for uid in sorted(units):
        if units[uid].get("disposition") != "selected":
            continue
        if uid in dirs:
            continue
        usrc = units[uid].get("source", {})
        records.append({
            "uncompilable": None,
            "artifact": None,
            "artifact_sha256": None,
            "batteries": [],
            "class": "RECORDED GAP",
            "compiler_base": BASE_COMMIT,
            "files": [],
            "gaps": [{"battery": None,
                      "note": "selected but never translated; no "
                              "translation artifact exists"}],
            "limitations_cabol_lines": None,
            "placeholders": [],
            "pluc": PLUC,
            "purpose": None,
            "schema": "cabol.corpus-record.v1",
            "source_commit": usrc.get("commit"),
            "source_path": usrc.get("path"),
            "source_repo": usrc.get("repo"),
            "source_sha256": units[uid].get("source_sha256"),
            "unit_id": uid,
            "units_jsonl_row": True,
        })
    records.sort(key=lambda r: r["unit_id"])
    text = "".join(json.dumps(r, sort_keys=True) + "\n" for r in records)
    if args.check:
        cur = open(os.path.join(LEDGER, "records.jsonl")).read()
        if cur != text:
            print("records.jsonl is STALE: regenerate with "
                  "scripts/gen_cabol_corpus_records.py")
            return 1
        print("records.jsonl is current (%d rows)" % len(records))
        return 0
    # Atomic write: unique temp in the same directory + fsync +
    # os.replace, so a crash mid-write never leaves a truncated
    # ledger that later checks could mistake for complete evidence.
    records_path = os.path.join(LEDGER, "records.jsonl")
    fd, tmp_path = tempfile.mkstemp(dir=LEDGER, prefix=".records-",
                                    suffix=".tmp")
    try:
        with os.fdopen(fd, "w") as f:
            f.write(text)
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp_path, records_path)
    except BaseException:
        try:
            os.unlink(tmp_path)
        except OSError:
            pass
        raise
    from collections import Counter
    print("wrote %d rows %s" % (len(records), dict(
        Counter(r["class"] for r in records))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
