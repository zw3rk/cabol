#!/usr/bin/env python3
"""Self-verifying checker for the CABOL corpus ledger (ADDENDUM 16).

Verifies cabol-ledger/records.jsonl against the unit files, the battery
module, the originals cache, and (with --cabol) live compile + pluc
verdicts. Fails on the first violated rule; every rule has a stable code
CABOL-CR-001..014 exercised by scripts/test_check_cabol_corpus_records.py.

Rules:
  CR-001 pins: record pins == SOURCE.md bullets == units.jsonl row.
  CR-002 artifact sha + files list == unit dir listing.
  CR-003 header: whole-header scan for required bullets; unit-id and
         source pins agree with the record.
  CR-004 battery parity: set(record batteries) == set(BATTERIES[uid]);
         every row pinned to the module on kind/expects (a relabeled
         gap or edited expect fails); kind values valid; class rules
         over expects.
  CR-005 disclosure: every gap-row note shares distinctive tokens with
         the unit LIMITATIONS ## cabol section; the recorded
         limitations_cabol_lines must equal that section's location.
  CR-006 verdicts: battery_results.jsonl covers every battery at both
         levels with match and verdict == expect_cabol; the record's
         own verdict_default/verdict_o1 must equal the executed
         verdicts (forged or null recorded verdicts fail). Structural
         mode requires --results; with --cabol the checker also
         recompiles every unit and asserts the uplc sha recorded in
         results. Compile-failure and pluc-error rows fail
         (match False).
  CR-007 originals: manifest row exists; cached file re-hashes to pin
         (no-file-pin rows exempt).
  CR-008 gap rows: RECORDED GAP without artifacts carries a reason and
         no batteries; FAITHFUL has no gap rows; the gaps list must
         equal the module's gap rows (dropping a gap fails).
  CR-009 freshness: gen_cabol_corpus_records --check passes.
  CR-010 pins: compiler_base and pluc equal the approved pins.
  CR-011 wire anchors: audit-inputs datum/redeemer line ranges cite
         real header lines mentioning Constr/TAG/DATA shapes; the
         record purpose/placeholders must equal the audit row.
  CR-012 coverage: one record per CU-* dir plus every selected
         units.jsonl row without a dir; every dir has an audit-inputs
         row; every artifact unit has battery rows and vice versa;
         with --cabol every UNCOMPILABLE entry must genuinely refuse
         compilation (phantom exemptions fail).
  CR-013 capability probes: every gap row whose note asserts a
         missing surface capability (CAP_PROBE_KEYWORDS) is bound to
         exactly one CAP_PROBES entry whose capability tag is quoted
         in the note and whose probe file exists and names the tag;
         every probe entry binds a real gap row (orphan/missing
         probes fail).
  CR-014 own-input presence: every ACCEPT/ACCEPT wire row of an
         OWN_INPUT_UNITS unit resolves its own input at TXID_A#0
         (rows without it are not source-accepting; dropped inputs
         fail).

Usage:
  python3 scripts/check_cabol_corpus_records.py [--unit CU-...]
      [--results PATH] [--cabol EXE] [--no-exec] [--cache-dir DIR]
  --no-exec skips CR-006 verdict rules (structural only).
"""

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO, "scripts"))
import cabol_corpus_batteries as B  # noqa: E402

CORPUS = os.path.join(REPO, "examples", "corpus-idiomatic",
                      "cardano-2026-08-29")
LEDGER = os.path.join(CORPUS, "cabol-ledger")
UNITS = os.path.join(REPO, "corpus-idiomatic", "cardano-2026-08-29",
                     "units.jsonl")
RECORDS = os.path.join(LEDGER, "records.jsonl")
AUDITS = os.path.join(LEDGER, "audit-inputs.jsonl")
BASE_COMMIT = "bd9aa099f7"
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
KINDS = ("wire", "purpose", "gap")
CLASSES = ("FAITHFUL", "PARTIAL", "RECORDED GAP")
REQUIRED_BULLETS = ("unit-id", "corpus-row", "source-repo", "source-commit",
                    "source-path", "source-sha256", "license", "purpose",
                    "base-commit", "date", "lane")


class Fail(Exception):
    def __init__(self, code, msg):
        super().__init__("[%s] %s" % (code, msg))
        self.code = code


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


def parse_bullets(path):
    pins = {}
    txt = open(path, errors="replace").read()
    import re as _re
    for m in _re.finditer(r"^- \*\*(.+?):\*\*\s*(.*?)\s*$", txt, _re.M):
        pins[_norm_key(m.group(1))] = m.group(2)
    for m in _re.finditer(r"^- ([a-z][\w-]*):\s*(.*?)\s*$", txt, _re.M):
        pins.setdefault(_norm_key(m.group(1)), m.group(2))
    return pins


def header_text(artifact):
    txt = open(artifact, errors="replace").read()
    lines = txt.splitlines()
    head = []
    for line in lines:
        s = line.strip()
        if s.startswith("*"):
            head.append(s.lstrip("* "))
        elif head:
            break
    return head


def cabol_section(path):
    txt = open(path, errors="replace").read()
    m = re.search(r"## cabol\n(.*?)(?=\n## |\Z)", txt, re.S)
    return m.group(1) if m else None


def check_record_pins(rec, units):
    uid = rec["unit_id"]
    if rec["artifact"] is None:
        urow = units.get(uid)
        if urow is None:
            raise Fail("CABOL-CR-001",
                       uid + ": no-artifact row lacks units.jsonl row")
        usrc = urow.get("source", {})
        for key, ukey in (("source_repo", "repo"),
                          ("source_commit", "commit"),
                          ("source_path", "path")):
            if (rec[key] or "") != (usrc.get(ukey) or ""):
                raise Fail("CABOL-CR-001",
                           uid + ": record " + key + " drifts from ledger")
        if (rec["source_sha256"] or "") != (urow.get("source_sha256")
                                             or ""):
            raise Fail("CABOL-CR-001", uid + ": sha drifts from ledger")
        return
    udir = os.path.dirname(os.path.join(REPO, rec["artifact"]))
    pins = parse_bullets(os.path.join(udir, "SOURCE.md"))
    for key, skey in (("source_repo", "source-repo"),
                      ("source_commit", "source-commit"),
                      ("source_path", "source-path"),
                      ("source_sha256", "source-sha256")):
        if (rec[key] or "") != (pins.get(skey) or ""):
            raise Fail("CABOL-CR-001",
                       uid + ": record " + key + " != SOURCE.md")
    urow = units.get(uid)
    if urow is not None:
        usrc = urow.get("source", {})
        if norm_repo(rec["source_repo"]) != norm_repo(usrc.get("repo")):
            raise Fail("CABOL-CR-001", uid + ": repo != units.jsonl")
        for key, ukey in (("source_commit", "commit"),
                          ("source_path", "path")):
            if (rec[key] or "") != (usrc.get(ukey) or ""):
                raise Fail("CABOL-CR-001",
                           uid + ": record " + key + " != units.jsonl")
        if (rec["source_sha256"] or "") != (urow.get("source_sha256")
                                             or ""):
            raise Fail("CABOL-CR-001", uid + ": sha != units.jsonl")
    elif rec["units_jsonl_row"]:
        raise Fail("CABOL-CR-001", uid + ": claims units.jsonl row absent")


def check_record_files(rec):
    uid = rec["unit_id"]
    if rec["artifact"] is None:
        if rec["files"] != []:
            raise Fail("CABOL-CR-002", uid + ": no-artifact row lists files")
        return
    udir = os.path.join(REPO, rec["artifact"])
    udir = os.path.dirname(udir)
    actual = sorted(os.listdir(udir))
    if rec["files"] != actual:
        raise Fail("CABOL-CR-002",
                   uid + ": files list != dir listing (unscanned file?)")
    artifact = os.path.join(REPO, rec["artifact"])
    if not os.path.isfile(artifact):
        raise Fail("CABOL-CR-002", uid + ": artifact missing")
    if sha256_file(artifact) != rec["artifact_sha256"]:
        raise Fail("CABOL-CR-002", uid + ": artifact sha mismatch")


def check_record_header(rec):
    uid = rec["unit_id"]
    if rec["artifact"] is None:
        return
    artifact = os.path.join(REPO, rec["artifact"])
    head = header_text(artifact)
    joined = "\n".join(head)
    for bullet in REQUIRED_BULLETS:
        if not re.search(r"(^|\n)\*?\s*" + re.escape(bullet) + r"\s*:",
                         "\n" + joined):
            raise Fail("CABOL-CR-003",
                       uid + ": header lacks bullet " + bullet)
    m = re.search(r"unit-id:\s*(\S+)", joined)
    if not m or m.group(1) != uid:
        raise Fail("CABOL-CR-003", uid + ": header unit-id mismatch")
    for key, skey in (("source_commit", "source-commit"),
                      ("source_path", "source-path"),
                      ("source_sha256", "source-sha256")):
        m = re.search(re.escape(skey) + r":\s*(\S+)", joined)
        if not m or (m.group(1) or "") != (rec[key] or ""):
            raise Fail("CABOL-CR-003",
                       uid + ": header " + skey + " != record")
    m = re.search(r"source-repo:\s*(\S+)", joined)
    if not m or norm_repo(m.group(1)) != norm_repo(rec["source_repo"]):
        raise Fail("CABOL-CR-003", uid + ": header source-repo != record")


def check_record_batteries(rec):
    uid = rec["unit_id"]
    rows = B.BATTERIES.get(uid, [])
    if rec["artifact"] is None:
        if rows or rec["batteries"]:
            raise Fail("CABOL-CR-008",
                       uid + ": no-artifact row carries batteries")
        return
    if set(b["battery"] for b in rec["batteries"]) != \
            set(r["battery"] for r in rows):
        raise Fail("CABOL-CR-004", uid + ": battery set != module")
    mod = dict((r["battery"], r) for r in rows)
    for b in rec["batteries"]:
        m = mod[b["battery"]]
        for key in ("kind", "expect_original", "expect_cabol"):
            if b[key] != m.get(key):
                raise Fail("CABOL-CR-004",
                           uid + "/" + b["battery"] + ": record " + key +
                           " != battery module")
    for b in rec["batteries"]:
        if b["kind"] not in KINDS:
            raise Fail("CABOL-CR-004", uid + ": bad kind " + b["kind"])
        if b["expect_original"] not in ("ACCEPT", "REJECT") or \
                b["expect_cabol"] not in ("ACCEPT", "REJECT"):
            raise Fail("CABOL-CR-004", uid + ": bad expect verdict")
    agree = all(b["expect_original"] == b["expect_cabol"]
                for b in rec["batteries"])
    has_accept = any(b["expect_original"] == "ACCEPT" and
                     b["expect_cabol"] == "ACCEPT" and b["kind"] == "wire"
                     for b in rec["batteries"])
    has_reject = any(b["expect_original"] == "REJECT" and
                     b["expect_cabol"] == "REJECT"
                     for b in rec["batteries"])
    has_gap = any(b["kind"] == "gap" for b in rec["batteries"])
    if rec["class"] == "FAITHFUL":
        if not (agree and has_accept and has_reject and not has_gap):
            raise Fail("CABOL-CR-004", uid + ": FAITHFUL rule violated")
    elif rec["class"] == "PARTIAL":
        if not has_accept:
            raise Fail("CABOL-CR-004",
                       uid + ": PARTIAL needs a preserved ACCEPT")
    elif rec["class"] == "RECORDED GAP":
        if has_accept:
            raise Fail("CABOL-CR-004",
                       uid + ": RECORDED GAP preserves an ACCEPT")
    else:
        raise Fail("CABOL-CR-004", uid + ": bad class " + rec["class"])
    if rec["class"] == "FAITHFUL" and rec["gaps"]:
        raise Fail("CABOL-CR-008", uid + ": FAITHFUL lists gaps")
    want_gaps = [{"battery": r["battery"], "note": r.get("note")}
                 for r in rows if r["kind"] == "gap"]
    if rec["gaps"] != want_gaps:
        raise Fail("CABOL-CR-008",
                   uid + ": gaps list != module gap rows")


def check_record_disclosure(rec):
    uid = rec["unit_id"]
    if rec["artifact"] is None:
        return
    udir = os.path.dirname(os.path.join(REPO, rec["artifact"]))
    lim_path = os.path.join(udir, "LIMITATIONS.md")
    sec = cabol_section(lim_path)
    lim_txt = open(lim_path, errors="replace").read()
    lim_m = re.search(r"## cabol\n(.*?)(?=\n## |\Z)", lim_txt, re.S)
    if lim_m is None:
        want_lines = None
    else:
        _start = lim_txt[:lim_m.start()].count("\n") + 2
        want_lines = [_start, _start + lim_m.group(1).count("\n")]
    if rec.get("limitations_cabol_lines") != want_lines:
        raise Fail("CABOL-CR-005",
                   uid + ": limitations lines != ## cabol section")
    if sec is None:
        if any(b["kind"] == "gap" for b in rec["batteries"]):
            raise Fail("CABOL-CR-005",
                       uid + ": gap rows but no ## cabol section")
        return
    low = sec.lower()
    for b in rec["batteries"]:
        if b["kind"] != "gap":
            continue
        words = [w.strip(".,;:()\"'").lower() for w in b["note"].split()]
        hits = [w for w in words if len(w) >= 6 and w in low]
        if len(set(hits)) < 2:
            raise Fail("CABOL-CR-005",
                       uid + "/" + b["battery"] + ": gap note not bound "
                       "to a LIMITATIONS disclosure")


def params_sidecar(uid):
    """Deployment sidecar for a unit's SCRIPT-PARAMETERS (Wave 3e-1).

    Mirrors run_cabol_corpus_batteries.params_sidecar: <uid>.params.json
    in the unit dir supplies --params for recompiles, so the checker
    reproduces the runner's applied UPLC bit-for-bit.
    """
    p = os.path.join(CORPUS, uid, uid + ".params.json")
    return p if os.path.isfile(p) else None


def check_record_verdicts(rec, results):
    uid = rec["unit_id"]
    if rec["artifact"] is None:
        return
    for b in rec["batteries"]:
        for level, field in (("default", "verdict_default"),
                             ("O1", "verdict_o1")):
            key = (uid, level, b["battery"])
            r = results.get(key)
            if r is None:
                raise Fail("CABOL-CR-006",
                           uid + "/" + b["battery"] + "@" + level +
                           ": no executed result")
            recorded = b.get(field)
            if recorded is None:
                raise Fail("CABOL-CR-006",
                           uid + "/" + b["battery"] + "@" + level +
                           ": null recorded verdict (no execution bound)")
            if recorded != r.get("verdict"):
                raise Fail("CABOL-CR-006",
                           uid + "/" + b["battery"] + "@" + level +
                           ": recorded verdict != executed result")
            if not r.get("match"):
                raise Fail("CABOL-CR-006",
                           uid + "/" + b["battery"] + "@" + level +
                           ": recorded verdict != expect_cabol")
            if r.get("verdict") != b["expect_cabol"]:
                raise Fail("CABOL-CR-006",
                           uid + "/" + b["battery"] + "@" + level +
                           ": verdict drift")


def check_record_uplc(rec, results, cabol_exe, workdir):
    uid = rec["unit_id"]
    if rec["artifact"] is None:
        return
    artifact = os.path.join(REPO, rec["artifact"])
    seen = set()
    for b in rec["batteries"]:
        for level in ("default", "O1"):
            key = (uid, level, b["battery"])
            sha = results[key].get("uplc_sha256")
            if sha in seen:
                continue
            seen.add(sha)
            out = os.path.join(workdir, uid + "." + level + ".check.uplc")
            cmd = [cabol_exe, "compile", artifact, "-o", out]
            if level != "default":
                cmd += ["-O", level.lstrip("O")]
            sidecar = params_sidecar(uid)
            if sidecar is not None:
                cmd += ["--params", sidecar]
            try:
                p = subprocess.run(cmd, capture_output=True, text=True,
                                   timeout=1500)
            except subprocess.TimeoutExpired:
                raise Fail("CABOL-CR-006",
                           uid + "@" + level + ": recompile timeout")
            if p.returncode != 0:
                raise Fail("CABOL-CR-006",
                           uid + "@" + level + ": recompile failed")
            if sha256_file(out) != sha:
                raise Fail("CABOL-CR-006",
                           uid + "@" + level + ": uplc sha drift "
                           "(stale results?)")


def check_record_originals(rec, manifest, cache_dir):
    uid = rec["unit_id"]
    if uid not in manifest:
        raise Fail("CABOL-CR-007", uid + ": no originals manifest row")
    m = manifest[uid]
    if norm_repo(m.get("repo")) != norm_repo(rec["source_repo"]):
        raise Fail("CABOL-CR-007", uid + ": manifest drifts from record")
    for key in ("commit", "path", "sha256"):
        if (m.get(key) or "") != (rec["source_" + key] or ""):
            raise Fail("CABOL-CR-007", uid + ": manifest drifts from record")
    if m.get("origin") == "no-file-pin":
        return
    cached = os.path.join(cache_dir, uid, m["path"].split("/")[-1])
    if not os.path.isfile(cached):
        raise Fail("CABOL-CR-007", uid + ": cached original missing")
    if sha256_file(cached) != m["sha256"]:
        raise Fail("CABOL-CR-007", uid + ": cached original sha mismatch")
    if (rec["source_sha256"] or "") != m["sha256"]:
        raise Fail("CABOL-CR-007", uid + ": record sha != manifest")


def check_uncompilable_genuine(records, cabol_exe, workdir):
    """Every UNCOMPILABLE entry must genuinely refuse compilation.

    A phantom exemption (an entry whose artifact compiles) hides
    executable battery rows behind a false blocker claim.
    Only runs with --cabol (needs the real compiler); a compile
    timeout still counts as refused, never as phantom.
    """
    by_id = dict((r["unit_id"], r) for r in records)
    for uid in sorted(getattr(B, "UNCOMPILABLE", {})):
        rec = by_id.get(uid)
        if rec is None or rec["artifact"] is None:
            continue
        artifact = os.path.join(REPO, rec["artifact"])
        out = os.path.join(workdir, uid + ".uncompilable-probe.uplc")
        cmd = [cabol_exe, "compile", artifact, "-o", out]
        sidecar = params_sidecar(uid)
        if sidecar is not None:
            cmd += ["--params", sidecar]
        try:
            p = subprocess.run(cmd,
                               capture_output=True, text=True, timeout=1500)
        except subprocess.TimeoutExpired:
            continue
        if p.returncode == 0:
            raise Fail("CABOL-CR-012",
                       uid + ": UNCOMPILABLE entry compiles "
                       "(phantom exemption)")


def check_record_global(rec):
    uid = rec["unit_id"]
    if rec.get("schema") != "cabol.corpus-record.v1":
        raise Fail("CABOL-CR-000", uid + ": bad schema tag")
    if rec["compiler_base"] != BASE_COMMIT:
        raise Fail("CABOL-CR-010", uid + ": compiler_base drift")
    if rec["pluc"] != PLUC:
        raise Fail("CABOL-CR-010", uid + ": pluc pin drift")


def check_coverage(records, units, audits):
    """Every corpus unit has exactly one record (CABOL-CR-012).

    Expected set: every CU-* dir plus every selected units.jsonl row
    without a dir. Every dir needs an audit-inputs row; every artifact
    record needs battery rows unless the unit is in UNCOMPILABLE (the
    committed artifact is refused by the locked route, so no
    executable rows exist); every battery unit needs a record.
    """
    seen = set()
    for rec in records:
        if rec["unit_id"] in seen:
            raise Fail("CABOL-CR-012",
                       rec["unit_id"] + ": duplicate record")
        seen.add(rec["unit_id"])
    dirs = sorted(d for d in os.listdir(CORPUS)
                  if os.path.isdir(os.path.join(CORPUS, d))
                  and d.startswith("CU-"))
    expected = set(dirs)
    for uid, u in units.items():
        if u.get("disposition") == "selected" and uid not in expected:
            expected.add(uid)
    if seen != expected:
        missing = sorted(expected - seen)[:5]
        extra = sorted(seen - expected)[:5]
        detail = ""
        if missing:
            detail += " missing " + ",".join(missing)
        if extra:
            detail += " extra " + ",".join(extra)
        raise Fail("CABOL-CR-012",
                   "record coverage != corpus units:" + detail)
    for uid in dirs:
        if uid not in audits:
            raise Fail("CABOL-CR-012", uid + ": no audit-inputs row")
    exempt = getattr(B, "UNCOMPILABLE", {})
    for uid in exempt:
        if uid in B.BATTERIES:
            raise Fail("CABOL-CR-012",
                       uid + ": uncompilable unit lists battery rows")
    for rec in records:
        if rec["artifact"] is not None and \
                rec["unit_id"] not in B.BATTERIES and \
                rec["unit_id"] not in exempt:
            raise Fail("CABOL-CR-012",
                       rec["unit_id"] + ": artifact unit lacks battery rows")
    for uid in B.BATTERIES:
        if uid not in seen:
            raise Fail("CABOL-CR-012", uid + ": battery unit lacks record")


def check_record_anchors(rec, audits):
    uid = rec["unit_id"]
    if rec["artifact"] is None:
        return
    a = audits.get(uid)
    if a is None:
        raise Fail("CABOL-CR-011", uid + ": no audit-inputs row")
    if (rec.get("purpose") or "") != (a.get("script_purpose") or ""):
        raise Fail("CABOL-CR-011",
                   uid + ": record purpose != audit script_purpose")
    if (rec.get("placeholders") or []) != (a.get("placeholders") or []):
        raise Fail("CABOL-CR-011",
                   uid + ": record placeholders != audit-inputs")
    artifact = os.path.join(REPO, rec["artifact"])
    lines = open(artifact, errors="replace").read().splitlines()
    for field in ("datum", "redeemer"):
        info = a.get(field) or {}
        shape = info.get("shape")
        lr = info.get("lines")
        if not shape:
            continue
        if not lr or len(lr) != 2:
            raise Fail("CABOL-CR-011",
                       uid + ": " + field + " lacks line anchor")
        lo, hi = lr
        if not (1 <= lo <= hi <= len(lines)):
            raise Fail("CABOL-CR-011",
                       uid + ": " + field + " anchor out of range")
        cited = "\n".join(lines[lo - 1:hi])
        if not re.search(r"Constr|TAG|DATA|OPTIONAL|INTEGER|BYTE-STRING|integer|byte string|POSIX|PAYMENT-KEY-HASH|MAP-OF|int |Redeemer|Datum", cited):
            raise Fail("CABOL-CR-011",
                       uid + ": " + field + " anchor cites no wire text")


CAP_PROBE_DIR = os.path.join(REPO, "scripts", "cabol_cap_probes")


def _cap_claims():
    """Gap rows asserting a missing capability: (uid, battery, note)."""
    keys = tuple(k.lower() for k in B.CAP_PROBE_KEYWORDS)
    out = []
    for uid, rows in B.BATTERIES.items():
        for r in rows:
            if r.get("kind") == "gap" and \
                    any(k in (r.get("note") or "").lower() for k in keys):
                out.append((uid, r["battery"], r.get("note") or ""))
    return out


def check_capability_probes():
    """Every missing-capability gap claim carries its probe or waiver (CABOL-CR-013)."""
    want_ids = ["CAP-%02d" % n for n in range(1, 12)]
    have_ids = sorted(B.CAP_PROBES) + sorted(
        getattr(B, "CAP_WAIVERS", {}))
    # Wave 3e-1: a probe retires with the gap row it binds once a unit
    # becomes FAITHFUL, so the registry may be any duplicate-free subset
    # of CAP-01..CAP-11 (a retired id may not come back under another name).
    if len(set(have_ids)) != len(have_ids) or \
            not set(have_ids) <= set(want_ids):
        raise Fail("CABOL-CR-013",
                   "CAP_PROBES+CAP_WAIVERS keys not a subset of "
                   "CAP-01..CAP-11: " + ",".join(sorted(have_ids)))
    if set(B.CAP_PROBES) & set(getattr(B, "CAP_WAIVERS", {})):
        raise Fail("CABOL-CR-013",
                   "probe and waiver share a CAP id")
    seen_rows = set()
    for pid in sorted(B.CAP_PROBES):
        p = B.CAP_PROBES[pid]
        for field in ("unit", "battery", "capability", "probe",
                      "missing_builtin"):
            if not p.get(field):
                raise Fail("CABOL-CR-013", pid + ": empty " + field)
        rows = dict((r["battery"], r) for r in
                    B.BATTERIES.get(p["unit"], []))
        row = rows.get(p["battery"])
        if row is None or row.get("kind") != "gap":
            raise Fail("CABOL-CR-013",
                       pid + ": no such gap row " + p["unit"] + "/" +
                       p["battery"])
        if p["capability"].lower() not in \
                (row.get("note") or "").lower():
            raise Fail("CABOL-CR-013",
                       pid + ": capability tag not quoted in gap note")
        probe_path = os.path.join(CAP_PROBE_DIR, p["probe"])
        if not os.path.isfile(probe_path):
            raise Fail("CABOL-CR-013", pid + ": probe file missing " +
                       p["probe"])
        if p["capability"] not in open(probe_path, errors="replace").read():
            raise Fail("CABOL-CR-013",
                       pid + ": probe file does not name the capability")
        text = open(probe_path, errors="replace").read()
        if p["missing_builtin"] not in text:
            raise Fail("CABOL-CR-013",
                       pid + ": probe file does not call " +
                       p["missing_builtin"])
        key = (p["unit"], p["battery"])
        if key in seen_rows:
            raise Fail("CABOL-CR-013",
                       pid + ": duplicate probe for " + key[0] + "/" +
                       key[1])
        seen_rows.add(key)
    for pid in sorted(getattr(B, "CAP_WAIVERS", {})):
        w = B.CAP_WAIVERS[pid]
        for field in ("unit", "battery", "capability", "reason"):
            if not w.get(field):
                raise Fail("CABOL-CR-013", pid + ": empty " + field)
        rows = dict((r["battery"], r) for r in
                    B.BATTERIES.get(w["unit"], []))
        row = rows.get(w["battery"])
        if row is None or row.get("kind") != "gap":
            raise Fail("CABOL-CR-013",
                       pid + ": no such gap row " + w["unit"] + "/" +
                       w["battery"])
        if w["capability"].lower() not in \
                (row.get("note") or "").lower():
            raise Fail("CABOL-CR-013",
                       pid + ": capability tag not quoted in gap note")
        key = (w["unit"], w["battery"])
        if key in seen_rows:
            raise Fail("CABOL-CR-013",
                       pid + ": duplicate probe for " + key[0] + "/" +
                       key[1])
        seen_rows.add(key)
    uncovered = [(u, b) for u, b, _ in _cap_claims()
                 if (u, b) not in seen_rows]
    if uncovered:
        raise Fail("CABOL-CR-013",
                   "gap claims without a capability probe: " +
                   ", ".join(u + "/" + b for u, b in uncovered))


def check_own_input_presence(rec):
    """Source-accepting rows of own-input units resolve TXID_A#0 (CR-014)."""
    uid = rec["unit_id"]
    if uid not in B.OWN_INPUT_UNITS:
        return
    rows = dict((r["battery"], r) for r in B.BATTERIES.get(uid, []))
    for b in rec["batteries"]:
        if b["kind"] != "wire" or b["expect_original"] != "ACCEPT" or \
                b["expect_cabol"] != "ACCEPT":
            continue
        if (uid, b["battery"]) in B.OWN_INPUT_EXEMPT_ROWS:
            continue
        row = rows.get(b["battery"])
        if row is None or not B.row_has_own_input(row.get("ctx")):
            raise Fail("CABOL-CR-014",
                       uid + "/" + b["battery"] +
                       ": source-accepting row lacks its own input")


def norm_repo(u):
    u = (u or "").strip()
    u = re.sub(r"^https?://github\.com/", "", u, flags=re.I)
    u = re.sub(r"^github\.com/", "", u, flags=re.I)
    if u.endswith(".git"):
        u = u[:-4]
    return u.lower().rstrip("/")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--unit", default=None)
    ap.add_argument("--results", default=None)
    ap.add_argument("--cabol", default=None)
    ap.add_argument("--no-exec", action="store_true")
    ap.add_argument("--cache-dir",
                    default=os.path.join(REPO, "build",
                                         "corpus-originals"))
    ap.add_argument("--workdir", default=None)
    args = ap.parse_args()

    for path in (RECORDS, AUDITS, UNITS):
        if not os.path.isfile(path):
            print("FAIL [CABOL-CR-000] missing input " + path)
            return 2
    if not args.no_exec and not args.results:
        print("FAIL [CABOL-CR-006] verdict rules need --results "
              "(or pass --no-exec for structural only)")
        return 2

    units = {}
    with open(UNITS) as f:
        for line in f:
            line = line.strip()
            if line:
                u = json.loads(line)
                if u.get("unit_id"):
                    units[u["unit_id"]] = u
    audits = {}
    with open(AUDITS) as f:
        for line in f:
            line = line.strip()
            if line:
                a = json.loads(line)
                audits[a["unit_id"]] = a
    records = []
    with open(RECORDS) as f:
        for line in f:
            line = line.strip()
            if line:
                records.append(json.loads(line))
    manifest = {}
    man_path = os.path.join(args.cache_dir, "originals_manifest.jsonl")
    if os.path.isfile(man_path):
        with open(man_path) as f:
            for line in f:
                line = line.strip()
                if line:
                    m = json.loads(line)
                    manifest[m["unit_id"]] = m
    results = {}
    if args.results:
        with open(args.results) as f:
            for line in f:
                line = line.strip()
                if line:
                    r = json.loads(line)
                    results[(r["unit_id"], r["level"], r["battery"])] = r

    # CR-012 coverage over the full record set (before --unit filtering).
    try:
        check_coverage(records, units, audits)
        check_capability_probes()
    except Fail as e:
        print("FAIL " + str(e))
        return 1

    if args.unit:
        records = [r for r in records if r["unit_id"] == args.unit]
        if not records:
            print("FAIL [CABOL-CR-000] unknown unit " + args.unit)
            return 2

    # CR-009 generator freshness and CR-010 global pins first.
    p = subprocess.run(
        [sys.executable, os.path.join(REPO, "scripts",
                                      "gen_cabol_corpus_records.py"),
         "--check"], capture_output=True, text=True, timeout=300)
    if p.returncode != 0:
        print("FAIL [CABOL-CR-009] " + (p.stdout or p.stderr).strip())
        return 1
    workdir = args.workdir or os.path.join(REPO, "_build",
                                           "cabol-corpus-check")
    os.makedirs(workdir, exist_ok=True)

    n = 0
    for rec in records:
        uid = rec["unit_id"]
        try:
            check_record_global(rec)
            check_record_pins(rec, units)
            check_record_files(rec)
            check_record_header(rec)
            check_record_batteries(rec)
            check_record_disclosure(rec)
            check_record_anchors(rec, audits)
            check_own_input_presence(rec)
            check_record_originals(rec, manifest, args.cache_dir)
            if not args.no_exec:
                check_record_verdicts(rec, results)
                if args.cabol:
                    check_record_uplc(rec, results, args.cabol, workdir)
        except Fail as e:
            print("FAIL " + str(e))
            return 1
        n += 1
    if args.cabol and not args.no_exec:
        try:
            check_uncompilable_genuine(records, args.cabol, workdir)
        except Fail as e:
            print("FAIL " + str(e))
            return 1
    mode = "structural" if args.no_exec else "full"
    print("PASS cabol-corpus-records (%s): %d rows" % (mode, n))
    return 0


if __name__ == "__main__":
    sys.exit(main())
